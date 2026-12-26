package su.harbour.hDroidGUI

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.LayerDrawable
import android.graphics.drawable.StateListDrawable
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.TextView
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.TabHost
import android.widget.TabWidget

/** Native Android tabs with the 1-based selection used by HDroidGUI. */
internal class Tabs(context: Context, fill: Boolean = false) : LinearLayout(context) {
    private val host = TabHost(context)
    private var count = 0
    private var changing = false
    var selected = 0
        private set
    var onChange: (() -> Unit)? = null
    var canChange: (() -> Boolean)? = null

    init {
        orientation = VERTICAL
        val content = LinearLayout(context).apply { orientation = VERTICAL }
        val tabs = TabWidget(context).apply { id = android.R.id.tabs }
        content.addView(HorizontalScrollView(context).apply {
            isHorizontalScrollBarEnabled = false
            addView(tabs)
        }, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT))
        content.addView(FrameLayout(context).apply { id = android.R.id.tabcontent },
            LayoutParams(LayoutParams.MATCH_PARENT,
                if (fill) 0 else LayoutParams.WRAP_CONTENT, if (fill) 1f else 0f))
        host.addView(content, FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            if (fill) FrameLayout.LayoutParams.MATCH_PARENT else FrameLayout.LayoutParams.WRAP_CONTENT))
        host.setup()
        addView(host, LayoutParams(LayoutParams.MATCH_PARENT,
            if (fill) LayoutParams.MATCH_PARENT else LayoutParams.WRAP_CONTENT))
        host.setOnTabChangedListener {
            if (!changing && selected > 0) changeTo(host.currentTab + 1)
        }
    }

    fun add(label: String, page: View) {
        val tag = (++count).toString()
        changing = true
        try {
            host.addTab(host.newTabSpec(tag).setIndicator(indicator(label))
                .setContent(TabHost.TabContentFactory { page }))
        } finally {
            changing = false
        }
    }

    private fun indicator(label: String): View {
        val density = resources.displayMetrics.density
        fun dp(value: Int) = (value * density + 0.5f).toInt()
        val accent = TypedValue()
        val color = if (context.theme.resolveAttribute(android.R.attr.colorAccent, accent, true))
            accent.data else Color.rgb(33, 150, 243)
        val selected = LayerDrawable(arrayOf(ColorDrawable(Color.TRANSPARENT), ColorDrawable(color))).apply {
            setLayerHeight(1, dp(3))
            setLayerGravity(1, Gravity.BOTTOM or Gravity.FILL_HORIZONTAL)
        }
        return TextView(context).apply {
            text = label
            gravity = Gravity.CENTER
            setPadding(dp(16), dp(10), dp(16), dp(10))
            minHeight = dp(48)
            isFocusable = true
            background = StateListDrawable().apply {
                addState(intArrayOf(android.R.attr.state_selected), selected)
                addState(intArrayOf(), ColorDrawable(Color.TRANSPARENT))
            }
            val textColor = currentTextColor
            setTextColor(ColorStateList(arrayOf(
                intArrayOf(android.R.attr.state_selected), intArrayOf()
            ), intArrayOf(color, textColor)))
        }
    }

    fun select(position: Int) {
        if (count == 0) return
        val target = if (position in 1..count) position else 1
        if (target == selected) return
        if (selected > 0 && canChange?.invoke() == false) return
        changing = true
        try {
            host.currentTab = target - 1
            val notify = selected > 0
            selected = target
            if (notify) onChange?.invoke()
        } finally {
            changing = false
        }
    }

    private fun changeTo(target: Int) {
        if (target == selected) return
        if (canChange?.invoke() == false) {
            changing = true
            try { host.currentTab = selected - 1 } finally { changing = false }
            return
        }
        selected = target
        onChange?.invoke()
    }
}
