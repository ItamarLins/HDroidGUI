package su.harbour.hDroidGUI

import android.annotation.SuppressLint
import android.content.Context
import android.webkit.WebView
import android.webkit.WebViewClient

/** Local Leaflet map. Only map tiles are fetched over the network. */
@SuppressLint("SetJavaScriptEnabled")
internal class LocationMapView(context: Context) : WebView(context) {
    private var mapRequested = false
    private var mapReady = false
    private var position: Pair<Double, Double>? = null

    init {
        settings.allowFileAccess = false
        settings.allowContentAccess = false
        webViewClient = object : WebViewClient() {
            override fun onPageStarted(view: WebView, url: String?, favicon: android.graphics.Bitmap?) {
                mapReady = false
                if (url != MAP_BASE) mapRequested = false
            }

            override fun onPageFinished(view: WebView, url: String?) {
                if (mapRequested && url == MAP_BASE) {
                    mapReady = true
                    updateMarker()
                }
            }
        }
    }

    fun showPosition(value: String) {
        val parts = value.split(',')
        if (parts.size != 2) return
        val latitude = parts[0].toDoubleOrNull() ?: return
        val longitude = parts[1].toDoubleOrNull() ?: return
        if (!latitude.isFinite() || !longitude.isFinite() ||
            latitude !in -90.0..90.0 || longitude !in -180.0..180.0) return
        position = latitude to longitude
        if (!mapRequested) {
            val assets = context.assets
            val css = assets.open("location-map/leaflet.css").bufferedReader().use { it.readText() }
            val js = assets.open("location-map/leaflet.js").bufferedReader().use { it.readText() }
            val html = """
                <!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
                <style>$css
                html,body,#map { height:100%; width:100%; margin:0; }
                </style></head><body><div id="map"></div><script>$js</script><script>
                let map, marker;
                function setPosition(lat, lon) {
                  const point = [lat, lon];
                  if (!map) {
                    map = L.map('map').setView(point, 16);
                    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
                      maxZoom: 19, attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap contributors</a>'
                    }).addTo(map);
                    marker = L.circleMarker(point, {radius:9, color:'#fff', weight:3,
                      fillColor:'#1976d2', fillOpacity:1}).addTo(map);
                  } else {
                    marker.setLatLng(point);
                    if (!map.getBounds().contains(point)) map.panTo(point);
                  }
                  map.invalidateSize();
                }
                </script></body></html>
            """.trimIndent()
            settings.userAgentString = settings.userAgentString + " HDroidGUI/1.0"
            settings.javaScriptEnabled = true
            mapRequested = true
            loadDataWithBaseURL(MAP_BASE, html, "text/html", "UTF-8", null)
        } else if (mapReady) updateMarker()
    }

    private fun updateMarker() {
        val (latitude, longitude) = position ?: return
        evaluateJavascript("setPosition($latitude, $longitude);", null)
    }

    private companion object {
        const val MAP_BASE = "https://hdroidgui.invalid/location-map/"
    }
}
