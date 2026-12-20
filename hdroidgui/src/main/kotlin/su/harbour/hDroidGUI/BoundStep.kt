package su.harbour.hDroidGUI

import android.content.Context
import android.text.InputType
import android.text.method.DigitsKeyListener
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import java.math.BigDecimal

internal class BoundStep(
    context: Context, name: String, focus: GetFocus, config: Map<String, String>
) : LinearLayout(context) {
    val field = BoundGet(context, name, focus)
    private val step = config["step"]?.toBigDecimalOrNull()?.abs()?.takeIf { it.signum() > 0 } ?: BigDecimal.ONE
    private val minimum = config["min"]?.toBigDecimalOrNull()
    private val maximum = config["max"]?.toBigDecimalOrNull()

    init {
        orientation = HORIZONTAL
        field.setSingleLine(true)
        field.keyListener = DigitsKeyListener.getInstance("0123456789.,+-")
        field.setRawInputType(InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL or InputType.TYPE_NUMBER_FLAG_SIGNED)
        field.enableFormNavigation()
        addView(field, LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f))
        for ((label, direction) in listOf("−" to -1, "+" to 1)) {
            addView(Button(context).apply {
                text = label
                contentDescription = if (direction < 0) "Diminuir" else "Aumentar"
                isFocusable = false
                setOnClickListener { change(direction) }
            }, LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT))
        }
    }

    private fun change(direction: Int) {
        if (!field.hasFocus()) field.requestFocus()
        if (!field.isEditing() || !field.commit()) return
        val old = field.text.toString()
        val value = old.replace(',', '.').toBigDecimalOrNull() ?: return
        val next = value + step * direction.toBigDecimal()
        if ((minimum != null && next < minimum) || (maximum != null && next > maximum)) return
        val separator = if (',' in old) ',' else '.'
        field.setText(next.stripTrailingZeros().toPlainString().replace('.', separator))
        field.setSelection(field.length())
        if (!field.commit()) {
            field.setText(old)
            field.setSelection(field.length())
        }
    }
}
