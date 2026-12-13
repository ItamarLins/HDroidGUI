package su.harbour.hDroidGUI.demo

import android.os.Bundle
import org.json.JSONArray
import su.harbour.hDroidGUI.HDActivity
import su.harbour.hDroidGUI.Harbour
import java.net.URI
import java.util.concurrent.Executors

class MainActivity : HDActivity() {
    override var bMain = true

    private val worker = Executors.newSingleThreadExecutor()
    private val preferences by lazy { getSharedPreferences("demo_api", MODE_PRIVATE) }
    private var loading = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (!isFinishing && Harbour.hbobj?.hrbCall("DEMORESTENABLED", "") == "1") {
            Harbour.hbobj?.hrbCall("DEMORESTURL",
                preferences.getString("url", "https://dummyjson.com/products?limit=10"))
        }
    }

    override fun onHarbourCommand(command: String, argument: String) {
        when (command) {
            "rest" -> loadProducts(argument.trim())
            "lan" -> requestLocalNetwork { granted ->
                showStatus(if (granted) "Rede local disponível. Toque em Consultar." else "Permissão de rede local recusada.")
            }
        }
    }

    private fun loadProducts(address: String) {
        if (loading) return
        val url = runCatching { URI(address) }.getOrNull()
        if (url == null || !url.scheme.equals("https", ignoreCase = true) || url.host == null || url.userInfo != null) {
            showStatus("Informe uma URL HTTPS válida.")
            return
        }

        preferences.edit().putString("url", address).apply()
        loading = true
        showStatus("Consultando a API…")
        worker.execute {
            val result = runCatching { RestProducts.fetch(url) }
            runOnUiThread {
                if (isFinishing || isDestroyed) return@runOnUiThread
                loading = false
                result.onSuccess { rows: JSONArray ->
                    Harbour.hbobj?.hrbCall("DEMORESTROWS", rows.toString())
                }.onFailure { error ->
                    showStatus(error.message ?: "Falha na consulta.")
                }
            }
        }
    }

    private fun showStatus(message: String) {
        Harbour.hbobj?.hrbCall("DEMORESTSTATUS", message)
    }

    override fun onDestroy() {
        worker.shutdownNow()
        super.onDestroy()
    }
}
