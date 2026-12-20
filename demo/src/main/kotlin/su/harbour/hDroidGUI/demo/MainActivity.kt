package su.harbour.hDroidGUI.demo

import android.os.Bundle
import android.content.pm.PackageManager
import android.content.Intent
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
    private var scanning = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (!isFinishing && Harbour.hbobj?.hrbCall("DEMORESTENABLED", "") == "1") {
            Harbour.hbobj?.hrbCall("DEMORESTURL",
                preferences.getString("url", "https://dummyjson.com/products?limit=10"))
        }
    }

    override fun onHarbourCommand(command: String, argument: String) {
        when (command) {
            "scan-gtin" -> scanCode(qr = false)
            "scan-qr" -> scanCode(qr = true)
            "rest" -> loadProducts(argument.trim())
            "lan" -> requestLocalNetwork { granted ->
                showStatus(if (granted) "Rede local disponível. Toque em Consultar." else "Permissão de rede local recusada.")
            }
        }
    }

    private fun scanStatus(message: String) {
        Harbour.hbobj?.hrbCall("DEMOSCANSTATUS", message)
    }

    @Suppress("DEPRECATION")
    private fun scanCode(qr: Boolean) {
        if (scanning) return
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)) {
            scanStatus("Câmera indisponível.")
            return
        }
        scanning = true
        startActivityForResult(Intent(this, ScanActivity::class.java).putExtra("qr", qr), if (qr) 902 else 901)
    }

    @Deprecated("Android activity result callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 901 && requestCode != 902) return
        scanning = false
        val code = data?.getStringExtra("code")
        when {
            resultCode != RESULT_OK || code.isNullOrEmpty() -> scanStatus(data?.getStringExtra("error") ?: "Leitura cancelada.")
            requestCode == 901 && !code.matches(Regex("(?:[0-9]{8}|[0-9]{12}|[0-9]{13}|[0-9]{14})")) ->
                scanStatus("O código lido não tem um comprimento de GTIN válido.")
            else -> {
                Harbour.hbobj?.hrbCall("DEMOSCANRESULT", code)
                scanStatus(if (requestCode == 902) "QR Code lido." else "GTIN lido.")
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
