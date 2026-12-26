package su.harbour.hDroidGUI

import android.content.Context
import android.view.View
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.RadioButton
import android.widget.RadioGroup

internal class Tabs(context: Context, fill: Boolean = false) : LinearLayout(context) {
    private val bar = RadioGroup(context).apply { orientation = HORIZONTAL }
    private val pages = FrameLayout(context)
    var selected = 0
        private set
    var onChange: (() -> Unit)? = null
    var canChange: (() -> Boolean)? = null

    init {
        orientation = VERTICAL
        addView(HorizontalScrollView(context).apply {
            isHorizontalScrollBarEnabled = false
            addView(bar)
        })
        addView(pages, if (fill) LayoutParams(LayoutParams.MATCH_PARENT, 0, 1f)
            else LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT))
        bar.setOnCheckedChangeListener { _, id ->
            val position = bar.indexOfChild(bar.findViewById<RadioButton>(id)) + 1
            if (position in 1..pages.childCount && position != selected) {
                if (selected > 0 && canChange?.invoke() == false) {
                    select(selected)
                    return@setOnCheckedChangeListener
                }
                for (index in 0 until pages.childCount) {
                    pages.getChildAt(index).visibility = if (index + 1 == position) View.VISIBLE else View.GONE
                }
                selected = position
                onChange?.invoke()
            }
        }
    }

    fun add(label: String, page: View) {
        pages.addView(page)
        page.visibility = View.GONE
        bar.addView(RadioButton(context).apply {
            id = View.generateViewId()
            text = label
            // Tab changes are activated by touch; keyboard traversal stays in the active page.
            isFocusable = false
            isFocusableInTouchMode = false
        })
    }

    fun select(position: Int) {
        val index = if (position in 1..bar.childCount) position else 1
        bar.getChildAt(index - 1)?.let { bar.check(it.id) }
    }
}
