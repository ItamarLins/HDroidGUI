package su.harbour.hDroidGUI

import android.content.Context
import android.view.DragEvent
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
internal class Tabs(context: Context, fill: Boolean = false, private var draggable: Boolean = false,
    tabsVisible: Boolean = true) : LinearLayout(context) {
    private class Page(val label: String, val view: View, var disabled: Boolean = false)
    private val host = TabHost(context)
    private val pages = mutableListOf<Page>()
    private val strip = HorizontalScrollView(context).apply { isHorizontalScrollBarEnabled = false }
    private var changing = false
    var selected = 0
        private set
    var onChange: (() -> Unit)? = null
    var canChange: (() -> Boolean)? = null
    var onReorder: ((Int, Int) -> Unit)? = null

    init {
        orientation = VERTICAL
        val content = LinearLayout(context).apply { orientation = VERTICAL }
        val tabs = TabWidget(context).apply { id = android.R.id.tabs }
        strip.addView(tabs)
        strip.visibility = if (tabsVisible) View.VISIBLE else View.GONE
        content.addView(strip, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT))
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
        val item = Page(label, page)
        pages.add(item)
        changing = true
        try { addTab(item) } finally { changing = false }
    }

    private fun addTab(page: Page) {
        val tab = indicator(page.label).apply { isEnabled = !page.disabled }
        if (draggable) {
            tab.setOnLongClickListener {
                if (pages.size < 2) false
                else it.startDragAndDrop(null, View.DragShadowBuilder(it), page, 0)
            }
            tab.setOnDragListener { view, event ->
                val source = event.localState as? Page ?: return@setOnDragListener false
                if (source !in pages) return@setOnDragListener false
                when (event.action) {
                    DragEvent.ACTION_DRAG_LOCATION -> {
                        val tabPosition = IntArray(2)
                        val stripPosition = IntArray(2)
                        view.getLocationOnScreen(tabPosition)
                        strip.getLocationOnScreen(stripPosition)
                        val x = tabPosition[0] + event.x - stripPosition[0]
                        val edge = 36 * resources.displayMetrics.density
                        val step = (24 * resources.displayMetrics.density).toInt()
                        if (x < edge) strip.scrollBy(-step, 0)
                        else if (x > strip.width - edge) strip.scrollBy(step, 0)
                        true
                    }
                    DragEvent.ACTION_DROP -> {
                        movePage(source, page)
                        true
                    }
                    else -> true
                }
            }
        }
        host.addTab(host.newTabSpec(pages.indexOf(page).toString()).setIndicator(tab)
            .setContent(TabHost.TabContentFactory { page.view }))
    }

    private fun movePage(source: Page, target: Page, notify: Boolean = true) {
        val from = pages.indexOf(source)
        val to = pages.indexOf(target)
        if (from < 0 || to < 0 || from == to || (notify && canChange?.invoke() == false)) return
        val previous = selected
        val newSelection = TabOrder.move(pages, from, to, selected)
        changing = true
        try {
            host.clearAllTabs()
            pages.forEach(::addTab)
            selected = newSelection
            host.currentTab = selected - 1
        } finally {
            changing = false
        }
        if (notify) onReorder?.invoke(from + 1, to + 1)
        if (notify && selected != previous) onChange?.invoke()
    }

    private fun rebuild() {
        changing = true
        try {
            host.clearAllTabs()
            pages.forEach(::addTab)
            if (selected in 1..pages.size) host.currentTab = selected - 1
        } finally { changing = false }
    }

    fun setTabsVisible(visible: Boolean) {
        strip.visibility = if (visible) View.VISIBLE else View.GONE
    }

    fun setDraggable(value: Boolean) {
        if (draggable != value) {
            draggable = value
            rebuild()
        }
    }

    fun move(from: Int, to: Int) {
        if (from in 1..pages.size && to in 1..pages.size)
            movePage(pages[from - 1], pages[to - 1], false)
    }

    fun disable(position: Int, disabled: Boolean) {
        if (position !in 1..pages.size) return
        pages[position - 1].disabled = disabled
        if (disabled && selected == position) {
            val next = pages.indexOfFirst { !it.disabled } + 1
            if (next > 0) selected = next
        }
        rebuild()
    }

    fun delete(position: Int) {
        if (position !in 1..pages.size) return
        pages.removeAt(position - 1)
        selected = when {
            pages.isEmpty() -> 0
            selected > position -> selected - 1
            selected == position -> position.coerceAtMost(pages.size)
            else -> selected
        }
        if (selected > 0 && pages[selected - 1].disabled) {
            val next = pages.indexOfFirst { !it.disabled } + 1
            if (next > 0) selected = next
        }
        rebuild()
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
        if (pages.isEmpty()) return
        val target = if (position in 1..pages.size) position else 1
        if (target == selected || pages[target - 1].disabled) return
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
        if (target == selected || pages[target - 1].disabled) return
        if (canChange?.invoke() == false) {
            changing = true
            try { host.currentTab = selected - 1 } finally { changing = false }
            return
        }
        selected = target
        onChange?.invoke()
    }
}
