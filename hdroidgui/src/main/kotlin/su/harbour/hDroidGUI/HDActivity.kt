package su.harbour.hDroidGUI

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.view.Menu
import android.view.MenuItem
import android.view.View
import android.view.WindowInsets
import android.window.OnBackInvokedDispatcher
import android.widget.TextView
import java.io.File

open class HDActivity : Activity() {
    open var bMain = false
    internal var root: View? = null
    internal lateinit var renderer: CreateUI
    private var id = "0"
    private var menuItems = emptyList<String>()
    private var photo: File? = null
    private var cameraOutput: File? = null
    private var pendingNotification: String? = null
    private var pendingLocalNetwork: ((Boolean) -> Unit)? = null
    private var windowInitialized = false
    private var backCallback: android.window.OnBackInvokedCallback? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Harbour.attach(this)
        renderer = CreateUI(this)
        id = intent.getStringExtra("sid") ?: "0"
        val spec = runCatching {
            val bridge = Harbour.hbobj ?: Harbour(this).apply { Init(true) }
            val child = intent.getStringExtra("sact")
            if (child != null && HarbourActivityState.mainStarted) child else {
                if (child != null) {
                    finish()
                    return
                }
                bridge.loadMain(this).also { HarbourActivityState.mainStarted = true }
            }
        }.getOrElse { error ->
            Harbour.hlog(error.stackTraceToString())
            ""
        }
        root = renderer.createActivity(spec) { menuItems = it } ?: TextView(this).apply {
            text = "Falha ao iniciar a interface Harbour. Consulte o Logcat."
        }
        val content = root ?: return
        content.setOnApplyWindowInsetsListener { view, insets ->
            val base = renderer.rootPadding
            if (Build.VERSION.SDK_INT >= 30) {
                val edges = insets.getInsets(WindowInsets.Type.systemBars() or
                    WindowInsets.Type.displayCutout() or WindowInsets.Type.ime())
                view.setPadding(base[0] + edges.left, base[1] + edges.top, base[2] + edges.right, base[3] + edges.bottom)
            } else {
                @Suppress("DEPRECATION")
                view.setPadding(base[0] + insets.systemWindowInsetLeft, base[1] + insets.systemWindowInsetTop,
                    base[2] + insets.systemWindowInsetRight, base[3] + insets.systemWindowInsetBottom)
            }
            insets
        }
        setContentView(content)
        if (spec.isNotEmpty()) {
            Harbour.call("HD_INITWINDOW", id)
            windowInitialized = true
        }
        if (Build.VERSION.SDK_INT >= 33) {
            val callback = android.window.OnBackInvokedCallback { onBackPressed() }
            backCallback = callback
            onBackInvokedDispatcher.registerOnBackInvokedCallback(OnBackInvokedDispatcher.PRIORITY_DEFAULT, callback)
        }
    }

    override fun onResume() {
        super.onResume()
        Harbour.attach(this)
    }

    override fun onStop() {
        fun pauseMedia(view: View) {
            when (view) {
                is MediaView -> view.pauseForBackground()
                is android.view.ViewGroup -> for (index in 0 until view.childCount) pauseMedia(view.getChildAt(index))
            }
        }
        root?.let(::pauseMedia)
        super.onStop()
    }

    override fun onDestroy() {
        if (Build.VERSION.SDK_INT >= 33) backCallback?.let(onBackInvokedDispatcher::unregisterOnBackInvokedCallback)
        if (windowInitialized) Harbour.call("HD_CLOSEACT", id)
        Harbour.detach(this)
        super.onDestroy()
    }

    override fun onCreateOptionsMenu(menu: Menu): Boolean {
        menuItems.forEachIndexed { index, title -> menu.add(Menu.NONE, index + 1, Menu.NONE, title) }
        return menuItems.isNotEmpty()
    }

    override fun onOptionsItemSelected(item: MenuItem): Boolean {
        if (item.itemId !in 1..menuItems.size) return super.onOptionsItemSelected(item)
        Harbour.call("EVENT_MENU", "/${item.itemId}")
        return true
    }

    @Suppress("DEPRECATION")
    override fun onBackPressed() {
        if (!windowInitialized || Harbour.call("EVENT_BACK", "/") != "0") finish()
    }

    open fun onHarbourCommand(command: String, argument: String) = Unit

    internal fun launchIntent(intent: Intent) {
        try {
            startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            Harbour.toast("Nenhum aplicativo disponível para esta ação.")
        }
    }

    internal fun takePhoto(path: String, name: String) {
        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
        val directory = if (path.isEmpty()) File(Harbour.getSysDir("pic")) else File(path)
        photo = File(directory, if (name.isBlank()) "img_${System.currentTimeMillis()}.jpg" else File(name).name)
        var temporary: File? = null
        try {
            val cache = PhotoProvider.photoDirectory(this).apply { mkdirs() }
            temporary = File.createTempFile("capture", ".jpg", cache)
            cameraOutput = temporary
            val uri = PhotoProvider.uri(this, temporary)
            intent.putExtra(MediaStore.EXTRA_OUTPUT, uri)
            intent.clipData = ClipData.newRawUri("HDroidGUI", uri)
            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            @Suppress("DEPRECATION")
            startActivityForResult(intent, PHOTO)
        } catch (error: Exception) {
            temporary?.delete()
            cameraOutput = null
            photo = null
            Harbour.hlog(error.toString())
            Harbour.toast("Não foi possível abrir a câmera.")
        }
    }

    @Deprecated("Callback usado pela câmera do sistema")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PHOTO) return
        val destination = photo
        val temporary = cameraOutput
        photo = null
        cameraOutput = null
        if (temporary == null) return
        try {
            if (resultCode == RESULT_OK && destination != null && temporary.length() > 0) {
                destination.parentFile?.mkdirs()
                temporary.copyTo(destination, overwrite = true)
                Harbour.call("CB_PHOTO", destination.absolutePath)
            }
        } catch (error: java.io.IOException) {
            Harbour.hlog(error.toString())
        } finally {
            revokeUriPermission(PhotoProvider.uri(this, temporary),
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            temporary.delete()
        }
    }

    internal fun copyAsset(asset: String, destination: String) {
        val target = if (File(destination).isAbsolute) File(destination) else File(filesDir, destination)
        if (asset.isBlank() || destination.isBlank() || target.exists()) return
        runCatching {
            assets.open(asset).use { input ->
                target.parentFile?.mkdirs()
                target.outputStream().use { input.copyTo(it) }
            }
        }.onFailure { Harbour.hlog(it.toString()) }
    }

    fun requestLocalNetwork(onResult: (Boolean) -> Unit) {
        if (Build.VERSION.SDK_INT < 37 || applicationInfo.targetSdkVersion < 37 ||
            checkSelfPermission(LOCAL_NETWORK_PERMISSION) == android.content.pm.PackageManager.PERMISSION_GRANTED
        ) {
            onResult(true)
            return
        }
        if (pendingLocalNetwork == null) {
            pendingLocalNetwork = onResult
            requestPermissions(arrayOf(LOCAL_NETWORK_PERMISSION), LOCAL_NETWORK)
        } else {
            onResult(false)
        }
    }

    internal fun requestNotification(spec: String) {
        if (pendingNotification != null || Build.VERSION.SDK_INT < 33) return
        pendingNotification = spec
        requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), NOTIFICATION)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, results)
        if (LocationTracking.permissionResult(this, requestCode)) return
        if (requestCode == LOCAL_NETWORK) {
            val callback = pendingLocalNetwork
            pendingLocalNetwork = null
            callback?.invoke(results.firstOrNull() == android.content.pm.PackageManager.PERMISSION_GRANTED)
            return
        }
        if (requestCode != NOTIFICATION) return
        val spec = pendingNotification
        pendingNotification = null
        if (results.firstOrNull() == android.content.pm.PackageManager.PERMISSION_GRANTED && spec != null)
            Harbour.notify(spec)
    }

    private companion object {
        const val PHOTO = 1
        const val NOTIFICATION = 2
        const val LOCAL_NETWORK = 3
        const val LOCAL_NETWORK_PERMISSION = "android.permission.ACCESS_LOCAL_NETWORK"
    }
}

private object HarbourActivityState {
    var mainStarted = false
}
