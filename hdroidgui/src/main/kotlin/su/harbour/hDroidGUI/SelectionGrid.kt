package su.harbour.hDroidGUI

import android.content.Context
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.StateListDrawable
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.BaseAdapter
import android.widget.GridView
import android.widget.TextView
import org.json.JSONArray

internal class SelectionGrid(
    context: Context,
    columns: Int,
    tileWidth: Int,
    private val tileHeight: Int,
    private val translate: (String) -> String
) : GridView(context) {
    private var labels = emptyList<String>()
    private val density = resources.displayMetrics.density

    init {
        numColumns = if (columns > 0) columns else AUTO_FIT
        columnWidth = (tileWidth.coerceAtLeast(1) * density).toInt()
        stretchMode = STRETCH_COLUMN_WIDTH
        choiceMode = CHOICE_MODE_SINGLE
        val gap = (4 * density).toInt()
        horizontalSpacing = gap
        verticalSpacing = gap
    }

    fun setEntries(entries: JSONArray) {
        labels = (0 until entries.length()).map {
            translate(entries.optJSONArray(it)?.optString(0).orEmpty())
        }
        clearChoices()
        adapter = object : BaseAdapter() {
            override fun getCount() = labels.size
            override fun getItem(position: Int) = labels[position]
            override fun getItemId(position: Int) = position.toLong()
            override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
                val cell = convertView as? TextView ?: TextView(context).apply {
                    gravity = Gravity.CENTER
                    setPadding(8, 4, 8, 4)
                    minHeight = (tileHeight.coerceAtLeast(1) * density).toInt()
                    val highlight = android.util.TypedValue()
                    context.theme.resolveAttribute(android.R.attr.colorControlHighlight, highlight, true)
                    background = StateListDrawable().apply {
                        addState(intArrayOf(android.R.attr.state_activated), ColorDrawable(highlight.data))
                        addState(intArrayOf(), ColorDrawable(0x00000000))
                    }
                }
                cell.text = getItem(position)
                return cell
            }
        }
    }

    fun selection(): String = checkedItemPosition.takeIf { it >= 0 }
        ?.let { (it + 1).toString() }.orEmpty()

    fun select(index: Int) {
        clearChoices()
        if (index in 1..count) {
            setItemChecked(index - 1, true)
            setSelection(index - 1)
        }
        invalidateViews()
    }
}
