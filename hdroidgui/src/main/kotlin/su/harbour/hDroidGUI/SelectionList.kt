package su.harbour.hDroidGUI

import android.content.Context
import android.widget.ArrayAdapter
import android.widget.ListView
import org.json.JSONArray

internal class SelectionList(
    context: Context,
    private val multiple: Boolean,
    private val translate: (String) -> String
) : ListView(context) {
    fun setEntries(entries: JSONArray) {
        val labels = mutableListOf<String>()
        val checked = mutableListOf<Int>()
        for (i in 0 until entries.length()) {
            val entry = entries.optJSONArray(i)
            labels += translate(entry?.optString(0).orEmpty())
            if (entry?.optBoolean(1) == true) checked += i
        }
        choiceMode = if (multiple) CHOICE_MODE_MULTIPLE else CHOICE_MODE_SINGLE
        clearChoices()
        adapter = ArrayAdapter(context, if (multiple) android.R.layout.simple_list_item_multiple_choice
            else android.R.layout.simple_list_item_single_choice, labels)
        checked.forEach { setItemChecked(it, true) }
    }

    fun selection(): String = (0 until count).filter { isItemChecked(it) }
        .joinToString(",") { (it + 1).toString() }

    fun select(indices: String) {
        clearChoices()
        indices.split(",").mapNotNull { it.toIntOrNull() }.filter { it in 1..count }
            .let { if (multiple) it else it.take(1) }
            .forEach { setItemChecked(it - 1, true) }
        invalidateViews()
    }
}
