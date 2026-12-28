package su.harbour.hDroidGUI

import android.content.Context
import android.content.res.ColorStateList
import android.widget.ProgressBar

internal class LevelBar(context: Context, val minimum: Int, val warning: Int, val critical: Int, val colors: IntArray) :
    ProgressBar(context, null, android.R.attr.progressBarStyleHorizontal) {
    fun setLevel(value: Int) {
        progress = (value.toLong() - minimum).coerceIn(0L, max.toLong()).toInt()
        val level = progress.toLong() + minimum
        val color = when {
            level >= critical -> colors[2]
            level >= warning -> colors[1]
            else -> colors[0]
        }
        progressTintList = ColorStateList.valueOf(color)
    }
}
