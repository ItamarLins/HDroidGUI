package su.harbour.hDroidGUI.demo

import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import org.json.JSONTokener
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.SocketTimeoutException
import java.net.URI
import java.text.NumberFormat
import java.util.Locale
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLException

internal object RestProducts {
    fun fetch(uri: URI): JSONArray {
        val connection = uri.toURL().openConnection() as HttpsURLConnection
        connection.connectTimeout = 8_000
        connection.readTimeout = 8_000
        connection.instanceFollowRedirects = false
        connection.setRequestProperty("Accept", "application/json")
        try {
            val status = connection.responseCode
            if (status !in 200..299) throw IllegalStateException("A API respondeu HTTP $status.")
            val bytes = ByteArrayOutputStream()
            connection.inputStream.use { input ->
                val buffer = ByteArray(8192)
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    if (bytes.size() + count > 2 * 1024 * 1024) {
                        throw IllegalStateException("Resposta muito grande. Use uma URL com paginação.")
                    }
                    bytes.write(buffer, 0, count)
                }
            }
            return decode(bytes.toString("UTF-8"))
        } catch (_: SSLException) {
            throw IllegalStateException("Falha no HTTPS. Verifique o certificado da API.")
        } catch (_: SocketTimeoutException) {
            throw IllegalStateException("A API não respondeu a tempo.")
        } catch (_: IOException) {
            throw IllegalStateException("Falha de conexão. Para uma API na LAN, confira a permissão de rede local.")
        } catch (_: JSONException) {
            throw IllegalStateException("A API retornou JSON inválido.")
        } finally {
            connection.disconnect()
        }
    }

    internal fun decode(body: String): JSONArray {
        val payload = JSONTokener(body).nextValue()
        val products = when (payload) {
            is JSONArray -> payload
            is JSONObject -> payload.optJSONArray("items") ?: payload.optJSONArray("products")
            else -> null
        } ?: throw IllegalStateException("Esperava uma lista JSON, items ou products.")
        val number = NumberFormat.getNumberInstance(Locale.forLanguageTag("pt-BR")).apply {
            minimumFractionDigits = 2
            maximumFractionDigits = 2
        }
        return JSONArray().apply {
            for (index in 0 until products.length()) {
                val product = products.optJSONObject(index)
                    ?: throw IllegalStateException("A lista da API deve conter objetos de produto.")
                val code = product.optString("codigo", product.optString("id"))
                val description = product.optString("descricao", product.optString("title", product.optString("description")))
                val price = product.opt("preco") ?: product.opt("price")
                put(JSONArray().put(code).put(description).put(
                    if (price is Number) number.format(price) else price?.takeUnless { it == JSONObject.NULL }?.toString().orEmpty()
                ))
            }
        }
    }
}
