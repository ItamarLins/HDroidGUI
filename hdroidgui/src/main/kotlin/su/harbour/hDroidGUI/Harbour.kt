package su.harbour.hDroidGUI

import android.Manifest
import android.app.AlertDialog
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.View
import android.widget.BaseAdapter
import android.widget.CompoundButton
import android.widget.EditText
import android.widget.ImageView
import android.widget.ListView
import android.widget.ProgressBar
import android.widget.TextView
import android.widget.Toast
import org.json.JSONArray
import java.io.File
import java.util.Locale

class Harbour(context: Context) {
    external fun vmInit()
    external fun vmQuit()
    external fun setHomePath(path: String)
    external fun setHrb(path: String)
    external fun hrbOpen(name: String): String
    external fun hrbCall(symbol: String, argument: String?): String

    init {
        hbobj = this
        cHomePath = context.filesDir.path + "/"
        setHomePath(cHomePath)
    }

    fun Init(loadHrb: Boolean) {
        if (!initialized) {
            vmInit()
            hrbCall("HD_SETLOCALE", Locale.getDefault().toLanguageTag())
            initialized = true
        }
        useHrb = loadHrb
    }

    internal fun loadMain(context: Context): String {
        if (useHrb && !loaded) {
            context.assets.open("main.hrb").use { input ->
                File(context.filesDir, "main.hrb").outputStream().use { input.copyTo(it) }
            }
            setHrb("main.hrb")
            check(hrbOpen("main.hrb") == "0") { "Falha ao carregar main.hrb" }
            loaded = true
        }
        mainSpec = ""
        hrbCall("HD_MAIN", if (useHrb) "1" else "2")
        return mainSpec
    }

    companion object {
        init {
            System.loadLibrary("harbour")
            System.loadLibrary("h4droid")
        }

        private var initialized = false
        private var loaded = false
        private var useHrb = true
        private var mainSpec = ""
        private val handler = Handler(Looper.getMainLooper())
        private val timers = mutableMapOf<String, Runnable>()
        private var progress: AlertDialog? = null
        private val active = mutableListOf<HDActivity>()
        internal val activity: HDActivity? get() = active.lastOrNull()
        internal var activityClass: Class<out HDActivity> = HDActivity::class.java
        @JvmField var hbobj: Harbour? = null
        @JvmField var cHomePath: String = ""
        @JvmStatic fun setDopClass(type: Class<out HDActivity>) { activityClass = type }

        internal fun attach(screen: HDActivity) {
            active.remove(screen)
            active.add(screen)
        }

        internal fun detach(screen: HDActivity) {
            active.remove(screen)
            if (active.isEmpty() && screen.isFinishing) LocationTracking.close(screen)
        }

        internal fun call(symbol: String, argument: String = ""): String =
            hbobj?.hrbCall(symbol, argument).orEmpty()

        @JvmStatic fun locationStart(interval: String): String = LocationTracking.start(activity, interval)
        @JvmStatic fun locationStop(@Suppress("UNUSED_PARAMETER") unused: String): String {
            LocationTracking.stop(activity)
            return ""
        }
        @JvmStatic fun locationPosition(@Suppress("UNUSED_PARAMETER") unused: String): String = LocationTracking.position()
        @JvmStatic fun locationStatus(@Suppress("UNUSED_PARAMETER") unused: String): String = LocationTracking.status()

        @JvmStatic fun hlog(message: String) {
            Log.i("HDroidGUI", message)
        }

        @JvmStatic fun toast(message: String) {
            activity?.let { Toast.makeText(it, message, Toast.LENGTH_SHORT).show() }
        }

        @JvmStatic fun activ(spec: String) {
            val id = json(spec)?.optString(0)?.substringAfter(':') ?: return
            if (id == "0") {
                mainSpec = spec
            } else {
                val screen = activity ?: return
                screen.startActivity(Intent(screen, activityClass).putExtra("sact", spec).putExtra("sid", id))
            }
        }

        @JvmStatic fun adlg(spec: String) {
            activity?.renderer?.showDialog(spec)
        }

        @JvmStatic fun timer(spec: String) {
            val parts = spec.split(':', limit = 3)
            val id = parts.getOrNull(1) ?: return
            timers.remove(id)?.let(handler::removeCallbacks)
            val delay = parts.getOrNull(2)?.toLongOrNull()?.takeIf { it > 0 } ?: return
            if (parts[0] != "set") return
            val tick = object : Runnable {
                override fun run() {
                    if (timers[id] !== this) return
                    call("EVENT_TIMER", id)
                    if (timers[id] === this) handler.postDelayed(this, delay)
                }
            }
            timers[id] = tick
            handler.postDelayed(tick, delay)
        }

        @JvmStatic fun notify(spec: String) {
            val screen = activity ?: return
            val parts = spec.split(",,", limit = 5)
            val id = parts.firstOrNull()?.toIntOrNull() ?: return
            val title = parts.getOrNull(2) ?: return
            if (Build.VERSION.SDK_INT >= 33 &&
                screen.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                screen.requestNotification(spec)
                return
            }
            val manager = screen.getSystemService(NotificationManager::class.java)
            val flags = parts[1]
            val channel = "hdroidgui.$flags"
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(NotificationChannel(channel, "HDroidGUI", NotificationManager.IMPORTANCE_DEFAULT)
                    .apply { enableLights(flags.getOrNull(0) == 'y'); enableVibration(flags.getOrNull(2) == 'y') })
                Notification.Builder(screen, channel)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(screen).setDefaults(
                    (if (flags.getOrNull(0) == 'y') Notification.DEFAULT_LIGHTS else 0) or
                    (if (flags.getOrNull(1) == 'y') Notification.DEFAULT_SOUND else 0) or
                    (if (flags.getOrNull(2) == 'y') Notification.DEFAULT_VIBRATE else 0))
            }
            manager.notify(id, builder.setSmallIcon(android.R.drawable.ic_dialog_info).setContentTitle(title)
                .setContentText(parts.getOrNull(3)).setSubText(parts.getOrNull(4)).build())
        }

        @JvmStatic fun requestLocalNetwork(@Suppress("UNUSED_PARAMETER") message: String) {
            val screen = activity
            if (screen == null) {
                call("CB_LOCALNETWORK", "0")
            } else {
                screen.requestLocalNetwork { granted -> call("CB_LOCALNETWORK", if (granted) "1" else "0") }
            }
        }

        @JvmStatic fun getDeviceInfo(@Suppress("UNUSED_PARAMETER") unused: String): String =
            "Android: ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})\n" +
                "Dispositivo: ${Build.MANUFACTURER} ${Build.MODEL}\n" +
                "ABIs suportadas: ${Build.SUPPORTED_ABIS.joinToString(", ")}"

        @JvmStatic fun getSysDir(type: String): String {
            val screen = activity ?: return cHomePath
            val directory = when (type) {
                "doc" -> Environment.DIRECTORY_DOCUMENTS
                "pic" -> Environment.DIRECTORY_PICTURES
                "mus" -> Environment.DIRECTORY_MUSIC
                "mov" -> Environment.DIRECTORY_MOVIES
                "down" -> Environment.DIRECTORY_DOWNLOADS
                "ring" -> Environment.DIRECTORY_RINGTONES
                "ext" -> null
                else -> return ""
            }
            return (screen.getExternalFilesDir(directory) ?: screen.filesDir).path + "/"
        }

        @JvmStatic fun jcb_sz_v(message: String) {
            val screen = activity ?: return
            val parts = message.split(':', limit = 3)
            val tag = parts.getOrElse(1) { "" }
            val value = parts.getOrElse(2) { "" }
            when (parts[0]) {
                "app" -> screen.onHarbourCommand(tag, value)
                "finish" -> screen.finish()
                "exit" -> { timers.keys.toList().forEach { timer("kill:$it") }; screen.finishAffinity() }
                "lock" -> screen.requestedOrientation =
                    if (screen.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE)
                        ActivityInfo.SCREEN_ORIENTATION_USER_LANDSCAPE else ActivityInfo.SCREEN_ORIENTATION_USER_PORTRAIT
                "unlock" -> screen.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
                "tel" -> screen.launchIntent(Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", tag, null)))
                "photo" -> screen.takePhoto(tag, value.trimEnd(':'))
                "cpasset" -> screen.copyAsset(tag, value.trimEnd(':'))
                "pdstart" -> {
                    progress?.dismiss()
                    progress = AlertDialog.Builder(screen).setTitle(tag).setMessage(value.trimEnd(':'))
                        .setView(ProgressBar(screen)).setCancelable(false).show()
                }
                "pdend" -> { progress?.dismiss(); progress = null }
                else -> {
                    val view = findWidget(tag) ?: return
                    when (parts[0]) {
                        "getrefresh" -> when (view) {
                            is BoundGet -> view.refresh(value)
                            is EditableLabel -> view.refresh(value)
                            is BoundStep -> view.field.refresh(value)
                        }
                        "setdrawer" -> (view as? CreateUI.DrawerHost)?.setOpen(value == "1")
                        "setauto" -> (view as? CreateUI.SidePanel)?.setAutoCollapse(value == "1")
                        "setcollapse" -> (view as? CreateUI.SidePanel)?.applyCollapsed(value == "1")
                        "tabvisible" -> (view as? Tabs)?.setTabsVisible(value == "1")
                        "tabdrag" -> (view as? Tabs)?.setDraggable(value == "1")
                        "tabmove" -> (view as? Tabs)?.let {
                            val parts = value.split(',')
                            if (parts.size == 2) it.move(parts[0].toIntOrNull() ?: 0, parts[1].toIntOrNull() ?: 0)
                        }
                        "tabdisable" -> (view as? Tabs)?.let {
                            val parts = value.split(',')
                            if (parts.size == 2) it.disable(parts[0].toIntOrNull() ?: 0, parts[1] == "1")
                        }
                        "tabdelete" -> (view as? Tabs)?.delete(value.toIntOrNull() ?: 0)
                        "setchart" -> (view as? ChartView)?.let {
                            runCatching { it.update(org.json.JSONObject(value)) }
                        }
                        "setnodes" -> (view as? TreeList)?.let {
                            runCatching { it.setNodes(org.json.JSONArray(value)) }
                        }
                        "setoptions" -> (view as? android.widget.Spinner)?.let {
                            screen.renderer.withoutEvents(it) {
                                runCatching { screen.renderer.setSpinnerOptions(it, org.json.JSONArray(value)) }
                            }
                        }
                        "setentries" -> screen.renderer.withoutEvents(view) {
                            runCatching {
                                val entries = org.json.JSONArray(value)
                                when (view) {
                                    is SelectionList -> view.setEntries(entries)
                                    is SelectionGrid -> view.setEntries(entries)
                                }
                            }
                        }
                        "setvisible" -> {
                            val args = value.split(',')
                            val visible = args.firstOrNull() == "1"
                            val duration = args.getOrNull(1)?.toLongOrNull()?.coerceAtLeast(0L) ?: 0L
                            view.animate().cancel()
                            if (duration == 0L) {
                                view.alpha = 1f
                                view.visibility = if (visible) android.view.View.VISIBLE else android.view.View.GONE
                            } else if (visible) {
                                if (view.visibility != android.view.View.VISIBLE) view.alpha = 0f
                                view.visibility = android.view.View.VISIBLE
                                view.animate().alpha(1f).setDuration(duration).withEndAction(null).start()
                            } else if (view.visibility == android.view.View.VISIBLE) {
                                view.animate().alpha(0f).setDuration(duration).withEndAction {
                                    view.visibility = android.view.View.GONE
                                    view.alpha = 1f
                                }.start()
                            }
                        }
                        "webpos" -> (view as? LocationMapView)?.showPosition(value)
                        "weburl" -> (view as? android.webkit.WebView)?.let {
                            val uri = android.net.Uri.parse(value)
                            if (uri.scheme in setOf("https", "http") && !uri.host.isNullOrBlank()) it.loadUrl(value)
                        }
                        "mediasrc" -> (view as? MediaView)?.setSource(value)
                        "mediaact" -> (view as? MediaView)?.action(value)
                        "searchtext" -> (view as? android.widget.SearchView)?.let {
                            screen.renderer.withoutEvents(it) { it.setQuery(value, false) }
                        }
                        "setena" -> view.isEnabled = value == "1"
                        "settxt" -> (view as? TextView)?.text = screen.renderer.text(value)
                        "setimg" -> (view as? ImageView)?.let { screen.renderer.image(it, value) }
                        "setval" -> if (view is CompoundButton) screen.renderer.withoutEvents(view) {
                            view.isChecked = value == "1"
                        }
                                    else screen.renderer.withoutEvents(view) { screen.renderer.setValue(view, value) }
                        "setsels" -> (view as? EditText)?.let {
                            value.toIntOrNull()?.let { position -> it.setSelection(position.coerceIn(0, it.length())) }
                        }
                        "setsiz" -> {
                            val params = view.layoutParams ?: return
                            value.substringBefore('/').toIntOrNull()?.let { params.width = screen.renderer.size(it) }
                            value.substringAfter('/', "").toIntOrNull()?.let { params.height = screen.renderer.size(it) }
                            view.layoutParams = params
                        }
                        "adachg" -> ((view as? ListView)?.adapter as? BaseAdapter)?.notifyDataSetChanged()
                        "listrefr" -> (view as? ListView)?.invalidateViews()
                    }
                }
            }
        }

        @JvmStatic fun jcb_sz_sz(message: String): String {
            val screen = activity ?: return ""
            val parts = message.split(':', limit = 3)
            if (parts[0] == "getscrsiz") {
                val m = screen.resources.displayMetrics
                return listOf(m.widthPixels, m.heightPixels, m.xdpi, m.ydpi, m.density,
                    m.densityDpi, m.scaledDensity).joinToString("/")
            }
            val view = findWidget(parts.getOrNull(1) ?: return "") ?: return ""
            return when (parts[0]) {
                "mediatime" -> (view as? MediaView)?.time(parts.getOrNull(2) == "duration")?.toString().orEmpty()
                "gettxt" -> (view as? TextView)?.text?.toString().orEmpty()
                "getval" -> screen.renderer.value(view)
                "getsels" -> (view as? EditText)?.selectionStart?.toString().orEmpty()
                "getsele" -> (view as? EditText)?.selectionEnd?.toString().orEmpty()
                "getsiz" -> "${view.width}/${view.height}"
                else -> ""
            }
        }

        private fun findWidget(tag: String): View? =
            active.asReversed().firstNotNullOfOrNull {
                it.renderer.dialogWidget(tag) ?: it.root?.findViewWithTag<View>(tag)
            }

        internal fun json(value: String): JSONArray? = runCatching { JSONArray(value) }.getOrNull()
    }
}
