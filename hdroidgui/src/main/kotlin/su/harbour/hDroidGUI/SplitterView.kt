package su.harbour.hDroidGUI

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.view.MotionEvent
import android.view.View
import android.widget.LinearLayout
import kotlin.math.roundToInt

/** Resizes the two adjacent children of a LinearLayout along its main axis. */
internal class SplitterView(
    context: Context,
    private val verticalBar: Boolean,
    private val minimum: Int,
    private val onEnd: () -> Unit
) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var start = 0f
    private var firstSize = 0
    private var secondSize = 0
    private var dragging = false

    override fun onDraw(canvas: Canvas) {
        paint.color = 0x66808080
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val layout = parent as? LinearLayout ?: return false
        val index = layout.indexOfChild(this)
        if (index <= 0 || index >= layout.childCount - 1) return false
        val horizontal = layout.orientation == LinearLayout.HORIZONTAL
        if (horizontal != verticalBar) return false
        val first = layout.getChildAt(index - 1)
        val second = layout.getChildAt(index + 1)
        fun extent(view: View) = if (horizontal) view.width else view.height
        fun position() = if (horizontal) event.rawX else event.rawY
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                start = position()
                firstSize = extent(first)
                secondSize = extent(second)
                dragging = true
                parent.requestDisallowInterceptTouchEvent(true)
                return true
            }
            MotionEvent.ACTION_MOVE -> if (dragging) {
                val total = firstSize + secondSize
                val minSize = minimum.coerceIn(0, total / 2)
                val next = (firstSize + position() - start).roundToInt().coerceIn(minSize, total - minSize)
                fun resize(view: View, amount: Int) {
                    val params = view.layoutParams as? LinearLayout.LayoutParams ?: return
                    params.weight = 0f
                    if (horizontal) params.width = amount else params.height = amount
                    view.layoutParams = params
                }
                resize(first, next)
                resize(second, total - next)
                return true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (dragging) {
                dragging = false
                parent.requestDisallowInterceptTouchEvent(false)
                if (event.actionMasked == MotionEvent.ACTION_UP) { performClick(); onEnd() }
                return true
            }
        }
        return dragging
    }

    override fun performClick(): Boolean { super.performClick(); return true }
}
