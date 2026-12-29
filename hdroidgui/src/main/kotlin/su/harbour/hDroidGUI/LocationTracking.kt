package su.harbour.hDroidGUI

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Looper
import org.json.JSONObject

/** One user-initiated tracking session per application process. */
internal object LocationTracking {
    private const val REQUEST = 9137
    private var pendingInterval: Long? = null
    private var requested = false
    private var last: JSONObject? = null
    private var state = "stopped"

    fun start(screen: HDActivity?, interval: String): String {
        if (screen == null) return "Atividade Android indisponível"
        if (requested) return "Localização já iniciada"
        val millis = interval.toLongOrNull()?.coerceIn(1000L, 3600000L) ?: 10000L
        requested = true
        state = "starting"
        last = null
        if (!hasLocation(screen)) {
            pendingInterval = millis
            state = "permission"
            return try {
                screen.requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION,
                    Manifest.permission.ACCESS_FINE_LOCATION), REQUEST)
                ""
            } catch (e: Exception) {
                pendingInterval = null
                requested = false
                state = "error"
                e.message ?: "Falha ao solicitar permissão"
            }
        }
        return launch(screen, millis)
    }

    private fun hasLocation(context: Context) =
        context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            context.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    private fun launch(screen: HDActivity, millis: Long): String {
        state = "starting"
        return try {
            val intent = Intent(screen, LocationService::class.java).putExtra("interval", millis)
            if (Build.VERSION.SDK_INT >= 26) screen.startForegroundService(intent) else screen.startService(intent)
            ""
        } catch (e: Exception) {
            requested = false
            state = "error"
            e.message ?: "Falha ao iniciar localização"
        }
    }

    fun permissionResult(screen: HDActivity, code: Int): Boolean {
        if (code != REQUEST) return false
        val interval = pendingInterval
        pendingInterval = null
        if (interval != null && requested) {
            val error = if (hasLocation(screen)) launch(screen, interval) else "Permissão de localização negada"
            if (error.isNotEmpty()) {
                requested = true
                fail(error)
            }
        }
        return true
    }

    fun stop(screen: HDActivity?) {
        requested = false
        state = "stopped"
        pendingInterval = null
        screen?.stopService(Intent(screen, LocationService::class.java))
    }

    fun close(screen: HDActivity) {
        if (!requested) return
        stop(screen)
        Harbour.call("CB_LOCATION", JSONObject().put("event", "stopped").toString())
    }

    fun position(): String = last?.toString().orEmpty()
    fun status(): String = state

    fun serviceReady() {
        if (requested) setState("acquiring")
    }

    private fun setState(value: String) {
        if (state == value) return
        state = value
        emit(JSONObject().put("event", "status").put("status", value))
    }

    fun update(location: Location) {
        if (!requested) return
        val point = JSONObject()
            .put("latitude", location.latitude)
            .put("longitude", location.longitude)
            .put("accuracy", if (location.hasAccuracy()) location.accuracy.toDouble() else JSONObject.NULL)
            .put("speed_mps", if (location.hasSpeed()) location.speed.toDouble() else JSONObject.NULL)
            .put("bearing", if (location.hasBearing()) location.bearing.toDouble() else JSONObject.NULL)
            .put("time_ms", location.time)
            .put("provider", location.provider ?: "")
        last = point
        setState("active")
        emit(JSONObject().put("event", "change").put("position", point))
    }

    fun fail(message: String) {
        if (!requested) return
        requested = false
        state = "error"
        pendingInterval = null
        emit(JSONObject().put("event", "error").put("message", message))
    }

    private fun emit(event: JSONObject) {
        if (Harbour.activity != null) Harbour.call("CB_LOCATION", event.toString())
    }
}

/** Runs only for an explicitly started session. Never restarts after process death. */
class LocationService : Service(), LocationListener {
    private lateinit var manager: LocationManager

    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            val interval = (intent?.getLongExtra("interval", 10000L) ?: 10000L).coerceIn(1000L, 3600000L)
            val notifications = getSystemService(NotificationManager::class.java)
            val channel = "hdroidgui.location"
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                notifications.createNotificationChannel(NotificationChannel(channel, "Localização", NotificationManager.IMPORTANCE_LOW))
                Notification.Builder(this, channel)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
            }
            builder.setSmallIcon(android.R.drawable.ic_menu_mylocation)
                .setContentTitle("Localização em andamento")
                .setContentText("O aplicativo está compartilhando a localização.")
                .setOngoing(true)
            packageManager.getLaunchIntentForPackage(packageName)?.let {
                builder.setContentIntent(PendingIntent.getActivity(this, 0, it,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
            }
            if (Build.VERSION.SDK_INT >= 29)
                startForeground(4107, builder.build(), ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
            else startForeground(4107, builder.build())

            manager = getSystemService(LocationManager::class.java)
            manager.removeUpdates(this)
            val fine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
            val provider = when {
                fine && manager.isProviderEnabled(LocationManager.GPS_PROVIDER) -> LocationManager.GPS_PROVIDER
                manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
                else -> throw IllegalStateException("GPS/localização indisponível. Verifique a permissão e os serviços de localização.")
            }
            manager.requestLocationUpdates(provider, interval, 0f, this, Looper.getMainLooper())
            LocationTracking.serviceReady()
        } catch (e: Exception) {
            LocationTracking.fail(e.message ?: "Falha ao iniciar GPS")
            stopSelf()
        }
        return START_NOT_STICKY
    }

    override fun onLocationChanged(location: Location) { LocationTracking.update(location) }
    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {
        LocationTracking.fail("Provedor de localização desativado: $provider")
        stopSelf()
    }
    @Suppress("DEPRECATION")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}

    override fun onDestroy() {
        LocationTracking.fail("Serviço de localização encerrado")
        if (::manager.isInitialized) runCatching { manager.removeUpdates(this) }
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }
}
