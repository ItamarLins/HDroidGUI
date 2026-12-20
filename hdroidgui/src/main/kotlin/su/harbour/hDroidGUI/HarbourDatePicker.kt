package su.harbour.hDroidGUI

import android.app.DatePickerDialog
import android.content.Context
import android.text.Editable
import android.text.TextWatcher
import android.widget.EditText
import java.util.Calendar
import java.util.Locale

internal fun showHarbourDatePicker(context: Context, stamp: String, onDate: (String) -> Unit) {
    val today = Calendar.getInstance()
    val year = stamp.takeIf { it.length == 8 }?.substring(0, 4)?.toIntOrNull() ?: today.get(Calendar.YEAR)
    val month = stamp.takeIf { it.length == 8 }?.substring(4, 6)?.toIntOrNull()?.takeIf { it in 1..12 }
        ?: (today.get(Calendar.MONTH) + 1)
    val day = stamp.takeIf { it.length == 8 }?.substring(6, 8)?.toIntOrNull()?.takeIf { it in 1..31 }
        ?: today.get(Calendar.DAY_OF_MONTH)
    DatePickerDialog(context, { _, y, m, d ->
        onDate(String.format(Locale.ROOT, "%02d%02d%04d", d, m + 1, y))
    }, year, month - 1, day).show()
}

/** Keep the date editable as dd/MM/yy or dd/MM/yyyy. */
internal fun EditText.enableHarbourDateMask() {
    addTextChangedListener(object : TextWatcher {
        private var changing = false
        override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) = Unit
        override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) = Unit
        override fun afterTextChanged(s: Editable?) {
            if (changing || s == null) return
            val original = s.toString()
            if (original.any { !it.isDigit() && it != '/' }) return
            val digits = original.filter(Char::isDigit)
            if (digits.length > 8) return
            val before = original.take(selectionStart.coerceIn(0, original.length)).count(Char::isDigit)
            val formatted = buildString {
                digits.forEachIndexed { index, char ->
                    if (index == 2 || index == 4) append('/')
                    append(char)
                }
            }
            if (original == formatted) return
            changing = true
            try {
                s.replace(0, s.length, formatted)
                val cursor = if (before <= 2) before else if (before <= 4) before + 1 else before + 2
                setSelection(cursor.coerceIn(0, length()))
            } finally {
                changing = false
            }
        }
    })
}
