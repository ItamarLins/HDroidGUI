package su.harbour.hDroidGUI

import android.content.Context
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import android.widget.TextView
import org.json.JSONArray

internal class EditableLabel(
    context: Context, name: String, focus: GetFocus, initial: String
) : FrameLayout(context) {
    private val label = TextView(context).apply { text = initial }
    private val field = BoundGet(context, name, focus)

    init {
        addView(label, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT))
        addView(field, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT))
        field.visibility = View.GONE
        field.setSingleLine(true)
        field.imeOptions = EditorInfo.IME_ACTION_DONE
        field.refresh(JSONArray().put(initial).put(initial).toString())
        field.onEditingChanged = { editing ->
            if (!editing) {
                label.text = field.displayText
                field.post {
                    val keyboard = context.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
                    keyboard.hideSoftInputFromWindow(field.windowToken, 0)
                    field.visibility = View.GONE
                    label.visibility = View.VISIBLE
                }
            }
        }
        label.setOnClickListener {
            field.visibility = View.VISIBLE
            label.visibility = View.GONE
            if (field.requestFocus()) {
                field.selectAll()
                val keyboard = context.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
                keyboard.showSoftInput(field, InputMethodManager.SHOW_IMPLICIT)
            }
        }
        field.setOnEditorActionListener { _, action, _ ->
            if (action == EditorInfo.IME_ACTION_DONE) {
                if (field.commit()) field.clearFocus()
                true
            } else false
        }
        field.setOnKeyListener { _, code, event ->
            when (code) {
                KeyEvent.KEYCODE_ESCAPE -> {
                    if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) field.cancelEdit()
                    true
                }
                KeyEvent.KEYCODE_ENTER, KeyEvent.KEYCODE_NUMPAD_ENTER -> {
                    if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0 && field.commit())
                        field.clearFocus()
                    true
                }
                else -> false
            }
        }
    }

    fun refresh(payload: String) {
        val data = Harbour.json(payload) ?: return
        label.text = data.optString(0)
        field.refresh(payload)
    }
}
