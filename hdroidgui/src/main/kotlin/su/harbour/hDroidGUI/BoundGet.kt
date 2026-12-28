package su.harbour.hDroidGUI

import android.content.Context
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import org.json.JSONArray

internal class GetFocus {
    var current: BoundGet? = null
    var blocked: BoundGet? = null

    fun commitActive(): Boolean {
        val field = blocked ?: current
        return field == null || !field.isAttachedToWindow || field.commit()
    }
}

internal class BoundGet(
    context: Context, private val name: String, private val focus: GetFocus
) : EditText(context) {
    var onEditingChanged: ((Boolean) -> Unit)? = null
    val displayText: String get() = committedDisplay
    private var editing = false
    private var validating = false
    private var committedText: String? = null
    private var committedDisplay = ""
    private var dateStamp = ""

    init {
        onFocusChangeListener = OnFocusChangeListener { _, gained ->
            if (gained) enter() else leave()
        }
    }

    fun isEditing(): Boolean = editing

    fun enableDatePicker() {
        inputType = android.text.InputType.TYPE_CLASS_TEXT
        enableHarbourDateMask()
        setCompoundDrawablesWithIntrinsicBounds(0, 0, android.R.drawable.ic_menu_my_calendar, 0)
        setOnTouchListener { _, event ->
            val onCalendar = event.x >= width - paddingRight - (compoundDrawables[2]?.intrinsicWidth ?: 0)
            if (!onCalendar) false else {
                if (event.action == android.view.MotionEvent.ACTION_UP) {
                    requestFocus()
                    if (editing) showHarbourDatePicker(context, dateStamp) { value ->
                        show(value)
                        setSelection(length())
                    }
                }
                true
            }
        }
    }

    fun enableFormNavigation(customKey: Boolean = false) {
        imeOptions = EditorInfo.IME_ACTION_NEXT
        setOnEditorActionListener { _, action, event ->
            if (event == null && action in setOf(EditorInfo.IME_ACTION_NEXT, EditorInfo.IME_ACTION_DONE)) {
                advance(View.FOCUS_FORWARD)
                true
            } else false
        }
        setOnKeyListener { _, code, event ->
            if (customKey && event.action == KeyEvent.ACTION_DOWN &&
                Harbour.call("EVENT_KEYDOWN", "$name:$code") == "1") {
                return@setOnKeyListener true
            }
            if (code !in setOf(KeyEvent.KEYCODE_ENTER, KeyEvent.KEYCODE_NUMPAD_ENTER, KeyEvent.KEYCODE_TAB)) {
                false
            } else {
                if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) {
                    advance(if (event.isShiftPressed) View.FOCUS_BACKWARD else View.FOCUS_FORWARD)
                }
                true
            }
        }
    }

    fun refresh(payload: String) {
        val value = Harbour.json(payload) ?: return
        error = null
        if (focus.blocked === this) focus.blocked = null
        committedDisplay = value.optString(0)
        val content = if (editing && hasFocus()) value.optString(1) else committedDisplay
        show(content)
        committedText = if (editing && hasFocus()) content else null
    }

    fun commit(): Boolean {
        if (!editing || validating) return true
        val candidate = text.toString()
        if (candidate == committedText) return true
        validating = true
        val result = try {
            event("valid", candidate)
        } finally {
            validating = false
        }
        if (result == null || !result.optBoolean(0)) {
            error = "Confira o valor deste campo."
            restoreFocus()
            return false
        }
        committedText = candidate
        committedDisplay = result.optString(1)
        error = null
        if (focus.blocked === this) focus.blocked = null
        return true
    }

    fun cancelEdit() {
        if (!editing) return
        editing = false
        committedText = null
        error = null
        if (focus.blocked === this) focus.blocked = null
        if (focus.current === this) focus.current = null
        onEditingChanged?.invoke(false)
        clearFocus()
    }

    private fun enter() {
        val blocked = focus.blocked
        if (blocked != null && blocked !== this && blocked.isShown) {
            blocked.restoreFocus()
            return
        }
        focus.current = this
        if (editing) return
        val result = event("when", "")
        if (result == null || !result.optBoolean(0)) {
            onEditingChanged?.invoke(false)
            focus.current = null
            post { if (hasFocus()) moveFocus(View.FOCUS_FORWARD) }
            return
        }
        editing = true
        dateStamp = result.optString(2)
        committedText = null
        show(result.optString(1))
        onEditingChanged?.invoke(true)
    }

    private fun leave() {
        if (!editing || validating) return
        if (!commit()) return
        show(committedDisplay)
        editing = false
        committedText = null
        if (focus.current === this) focus.current = null
        onEditingChanged?.invoke(false)
    }

    private fun advance(direction: Int) {
        if (commit()) moveFocus(direction)
    }

    private fun moveFocus(direction: Int) {
        val next = focusSearch(direction)
        if (next == null || next === this || !next.requestFocus()) {
            rootView.isFocusableInTouchMode = true
            rootView.requestFocus()
        }
    }

    private fun restoreFocus() {
        focus.blocked = this
        if (!hasFocus()) {
            post { if (isShown && !hasFocus()) requestFocus() }
        }
    }

    private fun show(value: String) {
        if (text.toString() != value) {
            setText(value)
            setSelection(length())
        }
    }

    private fun event(action: String, value: String): JSONArray? {
        val message = JSONArray().put(name).put(action).put(value)
        return Harbour.json(Harbour.call("EVENT_GET", message.toString()))
    }
}
