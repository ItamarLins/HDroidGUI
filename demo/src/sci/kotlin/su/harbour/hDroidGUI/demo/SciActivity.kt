package su.harbour.hDroidGUI.demo

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import com.google.zxing.integration.android.IntentIntegrator
import android.view.inputmethod.InputMethodManager
import org.json.JSONArray
import org.json.JSONException
import su.harbour.hDroidGUI.HDActivity
import su.harbour.hDroidGUI.Harbour
import java.util.concurrent.Executors

class SciActivity : HDActivity() {
    override var bMain = true

    private val worker = Executors.newSingleThreadExecutor()
    private val preferences by lazy { getSharedPreferences("sci_server", MODE_PRIVATE) }
    private var session: SciWeb? = null
    private var search = SciWeb.Search()
    private var more = false
    private var busy = false
    private var scanning = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (!isFinishing) call("SCIINITURL", preferences.getString("url", "").orEmpty())
    }

    override fun onHarbourCommand(command: String, argument: String) {
        if (busy || scanning) return
        when (command) {
            "sci-lan" -> requestLocalNetwork { granted ->
                call("SCILOGINSTATUS", if (granted) "Rede local disponível." else "Acesso à rede local recusado.")
            }
            "sci-login" -> login(JSONArray(argument))
            "sci-scan" -> openBarcodeScanner()
            "sci-search" -> {
                val filter = JSONArray(argument)
                val query = filter.getString(1)
                val barcode = filter.getInt(0) == 2
                if (barcode && query.isEmpty()) {
                    openBarcodeScanner()
                } else if (barcode && !isBarcode(query)) {
                    call("SCISTOCKSTATUS", "Informe um código de barras de até 14 dígitos.")
                } else {
                    loadStock(SciWeb.Search(query, barcode))
                }
            }
            "sci-page" -> when {
                argument == "-1" && search.page > 1 -> loadStock(search.copy(page = search.page - 1))
                argument == "1" && more -> loadStock(search.copy(page = search.page + 1))
                else -> Unit
            }
            "sci-logout" -> session?.let { client ->
                perform("SCISTOCKSTATUS", "Encerrando a sessão…", client::logout, { clearSession("Sessão encerrada.") }, {
                    clearSession("Sessão encerrada no tablet. O servidor não confirmou a saída.")
                })
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun openBarcodeScanner() {
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)) {
            call("SCISTOCKSTATUS", "Câmera indisponível. Digite o código de barras.")
            return
        }
        try {
            scanning = true
            IntentIntegrator(this)
                .setDesiredBarcodeFormats(IntentIntegrator.ONE_D_CODE_TYPES)
                .setPrompt("Enquadre o código de barras do produto")
                .setOrientationLocked(false)
                .setBeepEnabled(false)
                .initiateScan()
        } catch (_: ActivityNotFoundException) {
            scanning = false
            call("SCISTOCKSTATUS", "Não foi possível abrir o leitor. Digite o código de barras.")
        }
    }

    @Deprecated("Resultado da atividade do leitor de código de barras")
    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val result = IntentIntegrator.parseActivityResult(requestCode, resultCode, data) ?: return
        scanning = false
        val code = result.contents?.trim() ?: return
        if (!isBarcode(code)) {
            call("SCISTOCKSTATUS", "O código lido deve ter de 1 a 14 dígitos.")
            return
        }
        call("SCISCANNEDCODE", code)
        loadStock(SciWeb.Search(code, barcode = true))
    }

    private fun isBarcode(code: String) = code.matches(Regex("[0-9]{1,14}"))

    private fun login(values: JSONArray) {
        if (session != null) {
            call("SCILOGINSTATUS", "Encerre a sessão na aba Estoque para trocar de servidor ou usuário.")
            return
        }
        val email = values.getString(1)
        val password = values.getString(2)
        if (email.isBlank() || password.isEmpty()) {
            call("SCILOGINSTATUS", "Informe o e-mail e a senha.")
            return
        }
        val client = try {
            SciWeb(values.getString(0))
        } catch (error: IllegalArgumentException) {
            call("SCILOGINSTATUS", error.message.orEmpty())
            return
        }
        preferences.edit().putString("url", client.base.toString()).apply()
        perform("SCILOGINSTATUS", "Entrando no SCIWEB…", { client.login(email, password) }, { name ->
            session = client
            search = SciWeb.Search()
            more = false
            call("SCILOGINSTATUS", "Conectado como $name.")
            call("SCISETSESSION", name)
            loadStock(search)
        }, { error ->
            call("SCILOGINSTATUS", errorMessage(error, signingIn = true))
        })
    }

    private fun loadStock(request: SciWeb.Search) {
        val client = session
        if (client == null) {
            clearSession("Entre no SCIWEB para consultar o estoque.")
            return
        }
        perform("SCISTOCKSTATUS", "Consultando estoque…", { client.stock(request) }, { result ->
            search = request
            more = result.more
            call("SCISTOCKROWS", result.rows.toString())
            val count = result.rows.length()
            call("SCISTOCKSTATUS", if (count == 0) "Nenhum produto encontrado."
                else "Página ${search.page} · $count produto(s)${if (more) " · Mais resultados" else ""}")
        }, { error ->
            if (error is SciWeb.HttpError && error.status == 401) {
                clearSession("Sessão expirada. Entre novamente.")
            } else {
                call("SCISTOCKSTATUS", errorMessage(error))
            }
        })
    }

    private fun clearSession(message: String) {
        session = null
        search = SciWeb.Search()
        more = false
        call("SCISETSESSION")
        call("SCILOGINSTATUS", message)
    }

    private fun <T> perform(status: String, message: String, work: () -> T,
                            success: (T) -> Unit, failure: (Exception) -> Unit) {
        busy = true
        currentFocus?.let { field ->
            getSystemService(InputMethodManager::class.java).hideSoftInputFromWindow(field.windowToken, 0)
            field.clearFocus()
        }
        call(status, message)
        worker.execute {
            val result = try {
                Result.success(work())
            } catch (error: Exception) {
                Result.failure(error)
            }
            runOnUiThread {
                if (isFinishing || isDestroyed) return@runOnUiThread
                busy = false
                result.fold(success) { failure(it as Exception) }
            }
        }
    }

    private fun errorMessage(error: Exception, signingIn: Boolean = false): String = when (error) {
        is SciWeb.HttpError -> when (error.status) {
            401 -> if (signingIn) "E-mail ou senha inválidos." else "Sessão expirada."
            403 -> if (signingIn) "O servidor recusou o login. Confira o endereço HTTPS do SCIWEB."
                   else "Seu usuário não tem acesso ao estoque."
            503 -> if (error.retryAfter != null) "Login temporariamente indisponível. Tente novamente mais tarde."
                   else "O SCIWEB está temporariamente indisponível."
            else -> "O SCIWEB respondeu HTTP ${error.status}."
        }
        is JSONException -> "O SCIWEB retornou dados em um formato inesperado."
        else -> error.message ?: "Falha ao acessar o SCIWEB."
    }

    private fun call(name: String, argument: String = "") {
        Harbour.hbobj?.hrbCall(name, argument)
    }

    override fun onDestroy() {
        worker.shutdownNow()
        super.onDestroy()
    }
}
