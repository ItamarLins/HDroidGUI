package su.harbour.hDroidGUI

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.util.TypedValue
import android.view.View
import org.json.JSONArray
import java.util.Locale
import kotlin.math.max
import kotlin.math.min

internal class ChartView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val density = resources.displayMetrics.density
    private val textColor = TypedValue().let {
        if (context.theme.resolveAttribute(android.R.attr.textColorPrimary, it, true)) {
            if (it.resourceId != 0) context.getColor(it.resourceId) else it.data
        } else Color.GRAY
    }
    private var config = org.json.JSONObject()
    private val palette = intArrayOf(0x4A90D9, 0xE67E22, 0x27AE60, 0xC0392B,
        0x8E44AD, 0x16A085, 0xF39C12, 0x7F8C8D)

    fun update(value: org.json.JSONObject) {
        config = value
        invalidate()
    }

    private fun color(index: Int): Int {
        val colors = config.optJSONArray("colors")
        val rgb = if (colors != null && colors.length() > 0)
            colors.optInt(index % colors.length(), palette[index % palette.size])
        else palette[index % palette.size]
        return rgb or (0xff shl 24)
    }

    private fun dp(value: Float) = value * density
    private fun label(canvas: Canvas, value: String, x: Float, y: Float, align: Paint.Align = Paint.Align.LEFT) {
        paint.color = textColor
        paint.style = Paint.Style.FILL
        paint.textAlign = align
        paint.textSize = dp(12f)
        canvas.drawText(value, x, y, paint)
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val data = config.optJSONArray("data") ?: JSONArray()
        val title = config.optString("title")
        var top = dp(12f)
        if (title.isNotEmpty()) {
            label(canvas, title, width / 2f, dp(20f), Paint.Align.CENTER)
            top = dp(32f)
        }
        if (data.length() == 0 || width < dp(50f) || height < dp(50f)) return
        val rows = (0 until data.length()).mapNotNull { data.optJSONArray(it) }
        if (rows.isEmpty()) return
        if (config.optInt("type", 1) == 3) {
            drawPie(canvas, rows, top)
            return
        }
        val line = config.optInt("type", 1) == 2
        val series = if (line) (rows.maxOfOrNull { it.length() - 1 } ?: 1).coerceAtLeast(1) else 1
        val values = rows.flatMap { row -> (1..series).mapNotNull { i ->
            row.optDouble(i, Double.NaN).takeIf { it.isFinite() }?.toFloat()
        } }
        val low = min(0f, values.minOrNull() ?: 0f)
        val high = max(0f, values.maxOrNull() ?: 0f).let { if (it == low) it + 1f else it }
        val left = dp(56f)
        val right = width - dp(12f)
        val bottom = height - dp(28f)
        if (right <= left || bottom <= top) return
        fun y(v: Float) = bottom - (v - low) / (high - low) * (bottom - top)
        fun x(i: Int) = left + (i + 0.5f) * (right - left) / rows.size
        paint.strokeWidth = dp(1f)
        for (i in 0..4) {
            val v = low + (high - low) * i / 4f
            val pos = y(v)
            if (config.optBoolean("grid", true)) {
                paint.color = (textColor and 0x00ffffff) or (55 shl 24)
                canvas.drawLine(left, pos, right, pos, paint)
            }
            label(canvas, format(v), left - dp(5f), pos + dp(4f), Paint.Align.RIGHT)
        }
        val step = ((rows.size * dp(50f)) / (right - left)).toInt().coerceAtLeast(1)
        rows.forEachIndexed { i, row ->
            if (i % step == 0) label(canvas, row.optString(0), x(i), bottom + dp(16f), Paint.Align.CENTER)
            if (!line) {
                val v = row.optDouble(1, Double.NaN).toFloat()
                if (v.isFinite()) {
                    val half = (right - left) / rows.size * 0.32f
                    paint.color = color(i)
                    canvas.drawRect(x(i) - half, min(y(v), y(0f)), x(i) + half, max(y(v), y(0f)), paint)
                    if (config.optBoolean("values", true)) label(canvas, format(v), x(i), y(v) - dp(3f), Paint.Align.CENTER)
                }
            }
        }
        if (line) for (seriesIndex in 1..series) {
            var previous: Pair<Float, Float>? = null
            rows.forEachIndexed { i, row ->
                val v = row.optDouble(seriesIndex, Double.NaN).toFloat()
                if (v.isFinite()) {
                    val point = x(i) to y(v)
                    paint.color = color(seriesIndex - 1)
                    paint.strokeWidth = dp(2f)
                    previous?.let { canvas.drawLine(it.first, it.second, point.first, point.second, paint) }
                    canvas.drawCircle(point.first, point.second, dp(3f), paint)
                    if (config.optBoolean("values", true))
                        label(canvas, format(v), point.first, point.second - dp(5f), Paint.Align.CENTER)
                    previous = point
                } else previous = null
            }
        }
    }

    private fun format(value: Float): String =
        if (value % 1f == 0f && kotlin.math.abs(value) < 1e9f) value.toInt().toString()
        else String.format(Locale.getDefault(), "%.1f", value)

    private fun drawPie(canvas: Canvas, rows: List<JSONArray>, top: Float) {
        val values = rows.map { it.optDouble(1, 0.0).coerceAtLeast(0.0) }
        val total = values.sum()
        if (total <= 0 || !total.isFinite()) return
        val diameter = min(width.toFloat(), height - top - dp(24f)).coerceAtLeast(0f)
        val left = (width - diameter) / 2f
        val rect = RectF(left, top, left + diameter, top + diameter)
        var angle = -90f
        values.forEachIndexed { i, value ->
            val sweep = (360 * value / total).toFloat()
            paint.color = color(i)
            canvas.drawArc(rect, angle, sweep, true, paint)
            if (config.optBoolean("values", true) && sweep > 18f) {
                val mid = Math.toRadians((angle + sweep / 2).toDouble())
                val radius = diameter * 0.32f
                label(canvas, "${(100 * value / total).toInt()}%", width / 2f + kotlin.math.cos(mid).toFloat() * radius,
                    top + diameter / 2f + kotlin.math.sin(mid).toFloat() * radius, Paint.Align.CENTER)
            }
            angle += sweep
        }
    }
}
