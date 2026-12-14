package su.harbour.hDroidGUI.demo

import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.CookieManager
import java.net.CookiePolicy
import java.net.SocketTimeoutException
import java.net.URI
import java.net.URLEncoder
import java.text.NumberFormat
import java.util.Locale
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLException

internal class SciWeb(address: String) {
    val base = serverAddress(address)
    private val cookies = CookieManager(null, CookiePolicy.ACCEPT_ORIGINAL_SERVER)

    fun login(email: String, password: String): String {
        request("/api/login", form("email" to email, "senha" to password))
        val user = request("/api/me").json()
        return user.optString("nome").ifBlank { email }
    }

    fun logout() {
        try {
            request("/api/logout", "")
        } finally {
            cookies.cookieStore.removeAll()
        }
    }

    fun stock(search: Search): StockPage {
        val params = mutableListOf("pagina" to search.page.toString(), "limite" to "20")
        if (search.query.isNotEmpty()) {
            params += (if (search.barcode) "cod_fiscal" else "busca") to search.query
        }
        val response = request("/api/produtos?" + form(*params.toTypedArray())).json()
        val products = response.optJSONArray("produtos")
            ?: throw IllegalStateException("O SCIWEB retornou uma lista de estoque inválida.")
        val quantity = NumberFormat.getNumberInstance(Locale.forLanguageTag("pt-BR")).apply {
            maximumFractionDigits = 4
        }
        val price = NumberFormat.getCurrencyInstance(Locale.forLanguageTag("pt-BR"))
        val rows = JSONArray()
        for (index in 0 until products.length()) {
            val product = products.getJSONObject(index)
            rows.put(JSONArray()
                .put(product.optString("codigo"))
                .put(product.optString("descricao"))
                .put(formatNumber(product.opt("quantidade"), quantity))
                .put(formatNumber(product.opt("avista"), price)))
        }
        return StockPage(rows, response.optBoolean("mais"))
    }

    private fun request(path: String, data: String? = null): Response {
        val uri = base.resolve(path)
        val connection = uri.toURL().openConnection() as HttpsURLConnection
        connection.connectTimeout = 10_000
        connection.readTimeout = 12_000
        connection.instanceFollowRedirects = false
        connection.useCaches = false
        connection.setRequestProperty("Accept", "application/json")
        cookies.get(uri, emptyMap()).forEach { (name, values) ->
            connection.setRequestProperty(name, values.joinToString("; "))
        }
        try {
            if (data != null) {
                val bytes = data.toByteArray(Charsets.UTF_8)
                connection.requestMethod = "POST"
                connection.setRequestProperty("Origin", base.toString())
                connection.setRequestProperty("Content-Type", "application/x-www-form-urlencoded")
                connection.doOutput = true
                connection.setFixedLengthStreamingMode(bytes.size)
                connection.outputStream.use { it.write(bytes) }
            }
            val status = connection.responseCode
            if (status !in 200..299) {
                connection.errorStream?.close()
                throw HttpError(status, connection.getHeaderField("Retry-After"))
            }
            cookies.put(uri, connection.headerFields.filterKeys { it != null })
            val bytes = ByteArrayOutputStream()
            connection.inputStream.use { input ->
                val buffer = ByteArray(8192)
                while (true) {
                    val read = input.read(buffer)
                    if (read < 0) break
                    check(bytes.size() + read <= 1024 * 1024) { "Resposta do SCIWEB acima do tamanho esperado." }
                    bytes.write(buffer, 0, read)
                }
            }
            return Response(bytes.toString("UTF-8"))
        } catch (_: SSLException) {
            throw IllegalStateException("Certificado HTTPS inválido ou não confiável para esse endereço.")
        } catch (_: SocketTimeoutException) {
            throw IllegalStateException("O SCIWEB não respondeu a tempo.")
        } catch (_: IOException) {
            throw IllegalStateException("Não foi possível acessar o SCIWEB. Confira o endereço e a rede local.")
        } finally {
            connection.disconnect()
        }
    }

    private data class Response(val body: String) {
        fun json(): JSONObject = runCatching { JSONObject(body) }.getOrElse {
            throw IllegalStateException("O SCIWEB retornou uma resposta inválida.")
        }
    }

    internal class HttpError(val status: Int, val retryAfter: String?) : IllegalStateException()

    data class Search(val query: String = "", val barcode: Boolean = false, val page: Int = 1)
    data class StockPage(val rows: JSONArray, val more: Boolean)

    companion object {
        private fun form(vararg fields: Pair<String, String>): String =
            fields.joinToString("&") { (key, value) -> "$key=" + URLEncoder.encode(value, "UTF-8") }

        private fun formatNumber(value: Any?, format: NumberFormat): String =
            (value as? Number)?.let(format::format)
                ?: value?.toString()?.toBigDecimalOrNull()?.let(format::format).orEmpty()

        private fun serverAddress(address: String): URI {
            val uri = runCatching { URI(address.trim()) }.getOrNull()
            require(uri != null && uri.scheme.equals("https", ignoreCase = true) && uri.host != null &&
                uri.userInfo == null && uri.rawQuery == null && uri.rawFragment == null &&
                uri.rawPath in listOf("", "/") && (uri.port == -1 || uri.port in 1..65535)) {
                "Informe o endereço HTTPS do SCIWEB, sem o caminho da página."
            }
            return URI("https", null, uri.host.lowercase(Locale.ROOT),
                if (uri.port == 443) -1 else uri.port, null, null, null)
        }
    }
}
