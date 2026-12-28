package su.harbour.hDroidGUI

import android.content.Context
import android.view.Gravity
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import org.json.JSONArray

internal class TreeList(
    context: Context,
    private val size: (Int) -> Int,
    private val translate: (String) -> String,
    private val onSelect: (Int) -> Unit,
    private val onExpand: (Int, Boolean) -> Unit
) : ScrollView(context) {
    private val rows = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
    private var nodes = JSONArray()
    private val expanded = mutableSetOf<Int>()
    var selected = 0
        private set

    init { addView(rows) }

    fun setNodes(value: JSONArray) {
        nodes = value
        expanded.clear()
        for (i in 0 until nodes.length()) {
            if (nodes.optJSONArray(i)?.optBoolean(2) == true) expanded.add(i + 1)
        }
        if (selected > nodes.length()) selected = 0
        render()
    }

    fun select(index: Int) {
        selected = if (index in 1..nodes.length()) index else 0
        render()
    }

    private fun render() {
        rows.removeAllViews()
        fun append(parent: Int, depth: Int) {
            for (i in 0 until nodes.length()) {
                val node = nodes.optJSONArray(i) ?: continue
                if (node.optInt(1) != parent) continue
                val id = i + 1
                val hasChildren = (0 until nodes.length()).any { nodes.optJSONArray(it)?.optInt(1) == id }
                val row = LinearLayout(context).apply {
                    orientation = LinearLayout.HORIZONTAL
                    gravity = Gravity.CENTER_VERTICAL
                    setPadding(size(depth * 20), 0, 0, 0)
                    if (selected == id) setBackgroundColor(0x553399ff)
                }
                row.addView(TextView(context).apply {
                    text = if (!hasChildren) "" else if (id in expanded) "▾" else "▸"
                    gravity = Gravity.CENTER
                    if (hasChildren) setOnClickListener {
                        val open = if (expanded.remove(id)) false else { expanded.add(id); true }
                        onExpand(id, open)
                        render()
                    }
                }, LinearLayout.LayoutParams(size(32), size(44)))
                row.addView(TextView(context).apply {
                    text = translate(node.optString(0))
                    gravity = Gravity.CENTER_VERTICAL
                    minHeight = size(44)
                    setOnClickListener { onSelect(id) }
                }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
                rows.addView(row)
                if (id in expanded) append(id, depth + 1)
            }
        }
        append(0, 0)
    }
}
