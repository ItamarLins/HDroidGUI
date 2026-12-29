package su.harbour.hDroidGUI

import android.net.Uri
import android.view.View
import android.widget.FrameLayout
import android.widget.MediaController
import android.widget.VideoView
import java.io.File

internal class MediaView(
    private val screen: HDActivity,
    private val tag: String,
    private val controls: Boolean,
    private val notifyEnd: Boolean,
    private val notifyError: Boolean
) : FrameLayout(screen) {
    private val video = VideoView(screen)
    private var source = ""
    private var detached = false

    init {
        addView(video, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        if (controls) {
            video.setMediaController(MediaController(screen).apply { setAnchorView(video) })
        }
        video.setOnCompletionListener {
            if (notifyEnd) Harbour.call("EVENT_MEDIADONE", tag)
        }
        video.setOnErrorListener { _, what, extra ->
            Harbour.hlog("Media $tag: $what/$extra")
            if (notifyError) Harbour.call("EVENT_MEDIAERROR", "$tag:$what:$extra")
            true
        }
    }

    fun setSource(value: String) {
        video.stopPlayback()
        source = value
        if (value.isEmpty()) return
        val uri = Uri.parse(value)
        val resolved = if (uri.scheme == null) {
            val file = File(value)
            Uri.fromFile(if (file.isAbsolute) file else File(screen.filesDir, value))
        } else uri
        video.setVideoURI(resolved)
    }

    fun action(value: String) {
        when (value) {
            "play" -> if (source.isNotEmpty()) video.start()
            "pause" -> video.pause()
            "stop" -> {
                video.stopPlayback()
                if (source.isNotEmpty()) setSource(source)
            }
            else -> value.toIntOrNull()?.let { video.seekTo(it.coerceAtLeast(0)) }
        }
    }

    fun time(duration: Boolean): Int =
        (if (duration) video.duration else video.currentPosition).coerceAtLeast(0)

    fun pauseForBackground() {
        if (video.isPlaying) video.pause()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        if (detached && source.isNotEmpty()) setSource(source)
        detached = false
    }

    override fun onDetachedFromWindow() {
        detached = true
        video.stopPlayback()
        super.onDetachedFromWindow()
    }
}
