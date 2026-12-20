package su.harbour.hDroidGUI.demo

import android.Manifest
import android.annotation.SuppressLint
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.widget.Button
import android.widget.FrameLayout
import android.view.Gravity
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.barcode.BarcodeScannerOptions
import com.google.mlkit.vision.common.InputImage
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

class ScanActivity : ComponentActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val finished = AtomicBoolean(false)
    private val busy = AtomicBoolean(false)
    private var scanner: com.google.mlkit.vision.barcode.BarcodeScanner? = null
    private var provider: ProcessCameraProvider? = null
    private lateinit var preview: PreviewView
    private val permission = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) startCamera() else fail("Permissão de câmera recusada.")
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        preview = PreviewView(this)
        val root = FrameLayout(this).apply {
            addView(preview, FrameLayout.LayoutParams(-1, -1))
            addView(Button(this@ScanActivity).apply {
                text = "Cancelar"
                setOnClickListener { finish() }
            }, FrameLayout.LayoutParams(-2, -2, Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL))
        }
        setContentView(root)
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            startCamera()
        } else permission.launch(Manifest.permission.CAMERA)
    }

    @SuppressLint("UnsafeOptInUsageError")
    private fun startCamera() {
        val qr = intent.getBooleanExtra("qr", false)
        val formats = if (qr) intArrayOf(Barcode.FORMAT_QR_CODE) else intArrayOf(
            Barcode.FORMAT_EAN_13, Barcode.FORMAT_EAN_8, Barcode.FORMAT_UPC_A,
            Barcode.FORMAT_UPC_E, Barcode.FORMAT_ITF
        )
        val detector = BarcodeScanning.getClient(BarcodeScannerOptions.Builder()
            .setBarcodeFormats(formats.first(), *formats.drop(1).toIntArray()).build())
        scanner = detector
        val future = ProcessCameraProvider.getInstance(this)
        future.addListener({
            if (isFinishing || isDestroyed) return@addListener
            try {
                val camera = future.get()
                provider = camera
                val selector = when {
                    camera.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA) -> CameraSelector.DEFAULT_BACK_CAMERA
                    camera.hasCamera(CameraSelector.DEFAULT_FRONT_CAMERA) -> CameraSelector.DEFAULT_FRONT_CAMERA
                    else -> { fail("Câmera indisponível."); return@addListener }
                }
                val view = Preview.Builder().build().also { it.setSurfaceProvider(preview.surfaceProvider) }
                val analysis = ImageAnalysis.Builder()
                    .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST).build()
                analysis.setAnalyzer(worker) { frame ->
                    val image = frame.image
                    if (image == null || finished.get() || !busy.compareAndSet(false, true)) {
                        frame.close()
                    } else {
                        val input = InputImage.fromMediaImage(image, frame.imageInfo.rotationDegrees)
                        detector.process(input).addOnSuccessListener { codes ->
                            val code = codes.firstNotNullOfOrNull { it.rawValue?.takeIf(String::isNotEmpty) }
                            if (code != null && finished.compareAndSet(false, true)) runOnUiThread {
                                setResult(RESULT_OK, Intent().putExtra("code", code))
                                finish()
                            }
                        }.addOnCompleteListener {
                            busy.set(false)
                            frame.close()
                        }
                    }
                }
                camera.bindToLifecycle(this, selector, view, analysis)
            } catch (error: Exception) {
                fail("Falha ao abrir a câmera: ${error.localizedMessage ?: error.javaClass.simpleName}")
            }
        }, ContextCompat.getMainExecutor(this))
    }

    private fun fail(message: String) {
        setResult(RESULT_CANCELED, Intent().putExtra("error", message))
        finish()
    }

    override fun onDestroy() {
        finished.set(true)
        provider?.unbindAll()
        scanner?.close()
        worker.shutdown()
        super.onDestroy()
    }
}
