package su.harbour.hDroidGUI

import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.AbsListView
import android.widget.BaseAdapter
import android.widget.CheckBox
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.TextView

internal fun CreateUI.browse(tag: String, config: Map<String, String>): View {
    val columns = Harbour.json(config["col"].orEmpty())?.let(::arrays).orEmpty().map { column ->
        buildMap {
            for (i in 0 until column.length()) {
                val entry = column.optString(i)
                put(entry.substringBefore(':'), entry.substringAfter(':', ""))
            }
        }
    }
    val rowSettings = Harbour.json(config["row"].orEmpty())?.let {
        buildMap {
            for (i in 0 until it.length()) {
                val entry = it.optString(i)
                put(entry.substringBefore(':'), entry.substringAfter(':', ""))
            }
        }
    }.orEmpty()
    val list = ListView(screen).apply {
        this.tag = tag
        choiceMode = ListView.CHOICE_MODE_SINGLE
    }
    val section = LinearLayout(screen).apply { orientation = LinearLayout.VERTICAL }
    fun spacing(column: Map<String, String>): LinearLayout.LayoutParams {
        val width = column["w"]?.toIntOrNull()?.coerceAtLeast(0) ?: 0
        return LinearLayout.LayoutParams(size(width), LinearLayout.LayoutParams.MATCH_PARENT,
            if (width == 0) 1f else 0f)
    }
    fun labels(key: String) {
        if (columns.none { key in it }) return
        val row = LinearLayout(screen)
        for (column in columns) {
            val cell = TextView(screen).apply {
                text = column[key].orEmpty()
                gravity = column["hali"]?.toIntOrNull()?.let(::gravity) ?: Gravity.CENTER_VERTICAL
                color(config[key + "cb"].orEmpty())?.let(::setBackgroundColor)
                color(config[key + "ct"].orEmpty())?.let(::setTextColor)
                font(this, config["hdf"])
                minimumHeight = size(config[key + "h"]?.toIntOrNull() ?: 32)
                setPadding(size(4), 0, size(4), 0)
            }
            row.addView(cell, spacing(column))
        }
        section.addView(row, LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
    }
    labels("hd")
    section.addView(list, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f))
    labels("ft")
    list.adapter = object : BaseAdapter() {
        override fun getCount() = Harbour.call("CB_BROWSE", "cou:$tag:").toIntOrNull()?.coerceAtLeast(0) ?: 0
        override fun getItem(position: Int) = Harbour.json(Harbour.call("CB_BROWSE", "row:$tag:$position"))
        override fun getItemId(position: Int) = position.toLong()
        override fun getView(position: Int, recycled: View?, parent: ViewGroup): View {
            val row = recycled as? LinearLayout ?: LinearLayout(screen).apply {
                rowSettings["stl"]?.let { applyStyle(this, it) }
                layoutParams = AbsListView.LayoutParams(AbsListView.LayoutParams.MATCH_PARENT,
                    rowSettings["h"]?.toIntOrNull()?.let(::size) ?: AbsListView.LayoutParams.WRAP_CONTENT)
                columns.forEach { column ->
                    val cell = if ("bool" in column) CheckBox(screen).apply { isFocusable = false }
                    else TextView(screen)
                    cell.minimumHeight = size(36)
                    cell.gravity = column["ali"]?.toIntOrNull()?.let(::gravity) ?: Gravity.CENTER_VERTICAL
                    cell.setPadding(size(4), 0, size(4), 0)
                    font(cell, config["f"])
                    color(rowSettings["ct"].orEmpty())?.let(cell::setTextColor)
                    addView(cell, spacing(column))
                }
            }
            val item = getItem(position)
            columns.indices.forEach { index ->
                val value = item?.optString(index).orEmpty()
                val cell = row.getChildAt(index)
                if (cell is CheckBox) {
                    cell.isChecked = value == "1"
                    cell.setOnClickListener {
                        val checked = if (cell.isChecked) 1 else 0
                        Harbour.call("CB_BROWSE", "che:$tag:$position:$checked")
                    }
                } else if (cell is TextView) cell.text = value
            }
            return row
        }
    }
    if ("bcli" in config) list.setOnItemClickListener { _, _, position, _ ->
        Harbour.call("CB_BROWSE", "cli:$tag:$position")
    }
    if ("blong" in config) list.setOnItemLongClickListener { _, _, position, _ ->
        Harbour.call("CB_BROWSE", "lng:$tag:$position")
        true
    }
    val result: View = if ("hscroll" in config) HorizontalScrollView(screen).apply {
        isFillViewport = true
        val width = columns.sumOf { it["w"]?.toIntOrNull()?.takeIf { width -> width > 0 } ?: 96 }
        addView(section, android.widget.FrameLayout.LayoutParams(size(width), ViewGroup.LayoutParams.MATCH_PARENT))
    } else section
    result.minimumHeight = size(200)
    result.layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, size(240))
    return result
}
