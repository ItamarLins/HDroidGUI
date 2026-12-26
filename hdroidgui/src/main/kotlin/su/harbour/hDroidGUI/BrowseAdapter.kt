package su.harbour.hDroidGUI

import android.app.AlertDialog
import android.graphics.Canvas
import android.widget.ImageView
import android.graphics.Paint
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.content.Context
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.text.Editable
import android.text.TextWatcher
import android.widget.EditText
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

private class BrowseGridRow(screen: Context, private val separator: Int?) : LinearLayout(screen) {
    private val pen = Paint()
    override fun dispatchDraw(canvas: Canvas) {
        super.dispatchDraw(canvas)
        val lineColor = separator ?: return
        pen.color = lineColor
        val stroke = resources.displayMetrics.density.coerceAtLeast(1f)
        for (i in 0 until childCount - 1) {
            val edge = getChildAt(i).right.toFloat()
            canvas.drawRect(edge - stroke, 0f, edge, height.toFloat(), pen)
        }
        canvas.drawRect(0f, height - stroke, width.toFloat(), height.toFloat(), pen)
    }
}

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
    val actionTint = TextView(screen).textColors
    val grid = "nosep" !in config
    val bodySeparator = if (grid) color(config["sepc"].orEmpty()) ?: 0x407F8995 else null
    val headSeparator = if (grid) color(config["seph"].orEmpty()) ?: bodySeparator else null
    list.divider = null
    val section = LinearLayout(screen).apply { orientation = LinearLayout.VERTICAL }
    val gridView = LinearLayout(screen).apply {
        orientation = LinearLayout.VERTICAL
        if ("noborder" !in config) {
            foreground = GradientDrawable().apply {
                setColor(Color.TRANSPARENT)
                setStroke(size(1).coerceAtLeast(1), color(config["sepc"].orEmpty()) ?: 0x407F8995)
            }
        }
    }
    fun browseAlign(value: String?): Int {
        val flags = value?.toIntOrNull() ?: 0
        return gravity(flags or (if (flags and 12 == 0) 4 else 0))
    }
    fun spacing(column: Map<String, String>): LinearLayout.LayoutParams {
        val width = column["w"]?.toIntOrNull()?.coerceAtLeast(0) ?: 0
        return LinearLayout.LayoutParams(size(width), LinearLayout.LayoutParams.MATCH_PARENT,
            if (width == 0) 1f else 0f)
    }
    fun labels(key: String) {
        if (columns.none { key in it }) return
        val row = BrowseGridRow(screen, if (key == "hd") headSeparator else bodySeparator)
        for ((index, column) in columns.withIndex()) {
            val cell = TextView(screen).apply {
                text = column[key].orEmpty()
                if (key == "hd" && "hclick" in column) {
                    setOnClickListener { Harbour.call("CB_BROWSE", "hdr:$tag:0:${index + 1}") }
                }
                gravity = browseAlign(column["hali"])
                color(config[key + "cb"].orEmpty())?.let(::setBackgroundColor)
                color(config[key + "ct"].orEmpty())?.let(::setTextColor)
                font(this, config["hdf"])
                minimumHeight = size(config[key + "h"]?.toIntOrNull() ?: 32)
                setPadding(size(4), 0, size(4), 0)
            }
            row.addView(cell, spacing(column))
        }
        gridView.addView(row, LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
    }
    var selectedSearchRow = -1
    if ("srch" in config) {
        val search = EditText(screen).apply {
            hint = this@browse.text(config["srch"].orEmpty())
            isSingleLine = true
            imeOptions = EditorInfo.IME_ACTION_SEARCH
        }
        val runSearch = object : Runnable {
            override fun run() {
                val query = search.text.toString().trim()
                search.error = null
                if (query.isEmpty()) {
                    selectedSearchRow = -1
                    (list.adapter as? BaseAdapter)?.notifyDataSetChanged()
                    return
                }
                if (!search.isShown || !commitGet()) return
                val row = Harbour.call("CB_BROWSE", "src:$tag:$query").toIntOrNull() ?: 0
                selectedSearchRow = if (row in 1..(list.adapter?.count ?: 0)) row - 1 else -1
                (list.adapter as? BaseAdapter)?.notifyDataSetChanged()
                if (selectedSearchRow < 0) search.error = "Nenhum resultado"
                if (selectedSearchRow >= 0) {
                    list.setItemChecked(row - 1, true)
                    if ("pos" in config) Harbour.call("CB_BROWSE", "pos:$tag:${row - 1}")
                    list.setSelection(row - 1)
                }
            }
        }
        search.setOnEditorActionListener { _, actionId, event ->
            val submitted = actionId == EditorInfo.IME_ACTION_SEARCH ||
                (event?.keyCode == android.view.KeyEvent.KEYCODE_ENTER &&
                    event.action == android.view.KeyEvent.ACTION_DOWN)
            if (submitted) {
                search.removeCallbacks(runSearch)
                runSearch.run()
                if (selectedSearchRow >= 0) {
                    val keyboard = screen.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
                    keyboard.hideSoftInputFromWindow(search.windowToken, 0)
                    if ("bcli" in config)
                        Harbour.call("CB_BROWSE", "cli:$tag:$selectedSearchRow")
                }
            }
            submitted
        }
        search.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) = Unit
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                search.removeCallbacks(runSearch)
                search.postDelayed(runSearch, 250)
            }
            override fun afterTextChanged(s: Editable?) = Unit
        })
        section.addView(search, LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
    }
    section.addView(gridView, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f))
    labels("hd")
    gridView.addView(list, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f))
    labels("ft")
    list.adapter = object : BaseAdapter() {
        private var count = readCount()
        private fun readCount() = Harbour.call("CB_BROWSE", "cou:$tag:").toIntOrNull()?.coerceAtLeast(0) ?: 0
        override fun getCount() = count
        override fun notifyDataSetChanged() {
            count = readCount()
            super.notifyDataSetChanged()
        }
        override fun getItem(position: Int) = Harbour.json(Harbour.call("CB_BROWSE", "row:$tag:$position"))
        override fun getItemId(position: Int) = position.toLong()
        override fun getView(position: Int, recycled: View?, parent: ViewGroup): View {
            val row = recycled as? BrowseGridRow ?: BrowseGridRow(screen, bodySeparator).apply {
                rowSettings["stl"]?.let { applyStyle(this, it) }
                layoutParams = AbsListView.LayoutParams(AbsListView.LayoutParams.MATCH_PARENT,
                    rowSettings["h"]?.toIntOrNull()?.let(::size) ?: AbsListView.LayoutParams.WRAP_CONTENT)
                columns.forEach { column ->
                    val cell: View = when {
                        "bmp" in column -> ImageView(screen).apply { scaleType = ImageView.ScaleType.FIT_CENTER }
                        "bool" in column -> CheckBox(screen).apply { isFocusable = false }
                        else -> TextView(screen)
                    }
                    if (cell is TextView) {
                        cell.minimumHeight = size(36)
                        cell.gravity = browseAlign(column["ali"])
                        font(cell, config["f"])
                        color(rowSettings["ct"].orEmpty())?.let(cell::setTextColor)
                    }
                    cell.setPadding(size(4), 0, size(4), 0)
                    addView(cell, spacing(column))
                }
            }
            if ("srch" in config) {
                if (position == selectedSearchRow) row.setBackgroundColor(0xFF285780.toInt())
                else {
                    row.setBackgroundColor(android.graphics.Color.TRANSPARENT)
                    rowSettings["stl"]?.let { applyStyle(row, it) }
                }
            }
            val item = getItem(position)
            val styles = if (columns.any { "color" in it || "bmp" in it })
                Harbour.json(Harbour.call("CB_BROWSE", "sty:$tag:$position:${if (position == selectedSearchRow) 1 else 0}"))
                else null
            columns.indices.forEach { index ->
                val value = item?.optString(index).orEmpty()
                val cell = row.getChildAt(index)
                val style = styles?.optJSONArray(index)
                if ("color" in columns[index]) {
                    cell.setBackgroundColor(color(style?.optString(1).orEmpty()) ?: android.graphics.Color.TRANSPARENT)
                    if (cell is TextView) {
                        val foreground = color(style?.optString(0).orEmpty())
                        if (foreground != null) cell.setTextColor(foreground)
                        else {
                            val default = color(rowSettings["ct"].orEmpty())
                            if (default != null) cell.setTextColor(default)
                            else cell.setTextColor(android.util.TypedValue().let { value ->
                                screen.theme.resolveAttribute(android.R.attr.textColorPrimary, value, true)
                                if (value.resourceId != 0) screen.getColor(value.resourceId) else value.data
                            })
                        }
                    }
                }
                if (cell is ImageView) {
                    val uri = style?.optString(2).orEmpty()
                    if (cell.tag != uri) {
                        cell.imageTintList = if (uri.startsWith("\$\$hd_action_")) actionTint else null
                        image(cell, uri)
                        cell.tag = uri
                    }
                } else if (cell is CheckBox) {
                    val wasChecked = value == "1" || value.equals("T", ignoreCase = true)
                    cell.isChecked = wasChecked
                    cell.isEnabled = "edit" in columns[index]
                    cell.setOnClickListener {
                        val checked = cell.isChecked
                        val payload = org.json.JSONArray().put(position + 1).put(index + 1)
                            .put(if (checked) "T" else "F")
                        if (Harbour.call("CB_BROWSE", "put:$tag:$payload") == "1") {
                            (list.adapter as? BaseAdapter)?.notifyDataSetChanged()
                        } else {
                            cell.isChecked = wasChecked
                        }
                    }
                } else if (cell is TextView) cell.text = value
            }
            return row
        }
    }
    fun editCell(position: Int, col: Int): Boolean {
        val info = Harbour.json(Harbour.call("CB_BROWSE", "edi:$tag:${position + 1}:${col + 1}")) ?: return false
        if (info.length() < 2) return false
        val input = EditText(screen).apply {
            textSize = 24f
            minHeight = size(56)
            if (info.optString(1) == "N") {
                keyListener = android.text.method.DigitsKeyListener.getInstance("0123456789.,+-")
                setRawInputType(android.text.InputType.TYPE_CLASS_NUMBER or
                    android.text.InputType.TYPE_NUMBER_FLAG_DECIMAL or android.text.InputType.TYPE_NUMBER_FLAG_SIGNED)
            }
            setText(info.optString(0))
            if (info.optString(1) == "D") {
                setSingleLine(true)
                enableHarbourDateMask()
            }
            selectAll()
        }
        val choices = Harbour.json(Harbour.call("CB_BROWSE", "opt:$tag:${position + 1}:${col + 1}"))
        val selector = if (choices != null && choices.length() > 0) android.widget.Spinner(screen).apply {
            val labels = (0 until choices.length()).map { choices.optString(it) }
            adapter = android.widget.ArrayAdapter(screen, android.R.layout.simple_spinner_dropdown_item, labels)
            setSelection(labels.indexOf(info.optString(0)).coerceAtLeast(0))
        } else null
        val checked = if (info.optString(1) == "L") CheckBox(screen).apply {
            isChecked = info.optString(0) == "T"
        } else null
        val saveLabel = screen.resources.getIdentifier("save", "string", "android")
            .takeIf { it != 0 } ?: R.string.hd_save
        val dialog = AlertDialog.Builder(screen)
            .setTitle(columns[col]["hd"].orEmpty())
            .setView(selector ?: checked ?: input)
            .setNegativeButton(android.R.string.cancel, null)
            .setPositiveButton(screen.getString(saveLabel), null).create()
        if (info.optString(1) == "D") {
            dialog.setButton(AlertDialog.BUTTON_NEUTRAL, screen.getString(su.harbour.hDroidGUI.R.string.hd_calendar)) { _, _ -> }
        }
        if (info.optString(1) == "D") {
            input.setOnKeyListener { _, code, event ->
                if (code in setOf(android.view.KeyEvent.KEYCODE_ENTER, android.view.KeyEvent.KEYCODE_NUMPAD_ENTER,
                        android.view.KeyEvent.KEYCODE_TAB)) {
                    if (event.action == android.view.KeyEvent.ACTION_DOWN && event.repeatCount == 0)
                        dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
                    true
                } else false
            }
            input.setOnEditorActionListener { _, action, event ->
                if (action == EditorInfo.IME_ACTION_DONE || action == EditorInfo.IME_ACTION_NEXT ||
                    (event?.action == android.view.KeyEvent.ACTION_DOWN &&
                        event.keyCode in setOf(android.view.KeyEvent.KEYCODE_ENTER, android.view.KeyEvent.KEYCODE_TAB))) {
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
                    true
                } else false
            }
        }
        val keyTarget: View = selector ?: checked ?: input
        val dateKeyListener = if (info.optString(1) == "D") true else false
        keyTarget.setOnKeyListener { _, code, event ->
            val handled = "key" in columns[col] && event.action == android.view.KeyEvent.ACTION_DOWN &&
                Harbour.call("CB_BROWSE", "key:$tag:${position + 1}:${col + 1}:$code") == "1"
            if (!handled && dateKeyListener && code in setOf(android.view.KeyEvent.KEYCODE_ENTER,
                    android.view.KeyEvent.KEYCODE_NUMPAD_ENTER, android.view.KeyEvent.KEYCODE_TAB)) {
                if (event.action == android.view.KeyEvent.ACTION_DOWN && event.repeatCount == 0)
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
                true
            } else handled
        }
        dialog.setOnShowListener {
            for ((button, icon) in listOf(
                AlertDialog.BUTTON_NEGATIVE to android.R.drawable.ic_menu_close_clear_cancel,
                AlertDialog.BUTTON_POSITIVE to android.R.drawable.ic_menu_save
            )) {
                dialog.getButton(button).apply {
                    setCompoundDrawablesWithIntrinsicBounds(icon, 0, 0, 0)
                    compoundDrawablePadding = size(4)
                    compoundDrawableTintList = textColors
                }
            }
            if (info.optString(1) == "D") {
                dialog.getButton(AlertDialog.BUTTON_NEUTRAL).setOnClickListener {
                    showHarbourDatePicker(screen, info.optString(2)) { value ->
                        input.setText(value)
                        input.setSelection(input.length())
                    }
                }
            }
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener {
                val value = if (selector != null) {
                    selector.selectedItem.toString()
                } else if (checked != null) {
                    if (checked.isChecked) "T" else "F"
                } else input.text.toString()
                val payload = org.json.JSONArray().put(position + 1).put(col + 1).put(value)
                if (Harbour.call("CB_BROWSE", "put:$tag:$payload") == "1") {
                    (list.adapter as? BaseAdapter)?.notifyDataSetChanged()
                    dialog.dismiss()
                } else input.error = screen.getString(su.harbour.hDroidGUI.R.string.hd_invalid_value)
            }
        }
        dialog.show()
        // Place the enlarged editor close to the cell that opened it.
        val row = list.getChildAt(position - list.firstVisiblePosition) as? ViewGroup
        val cell = row?.getChildAt(col)
        val window = dialog.window
        if (cell != null && window != null) {
            val visible = android.graphics.Rect()
            list.getWindowVisibleDisplayFrame(visible)
            val location = IntArray(2)
            cell.getLocationOnScreen(location)
            val width = maxOf(size(280), (cell.width * 1.5f).toInt())
                .coerceAtMost(visible.width() - size(16)).coerceAtLeast(1)
            window.setLayout(width, ViewGroup.LayoutParams.WRAP_CONTENT)
            window.setGravity(Gravity.TOP or Gravity.START)
            window.setSoftInputMode(android.view.WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE)
            val decor = window.decorView
            val reposition = android.view.ViewTreeObserver.OnGlobalLayoutListener {
                val frame = android.graphics.Rect()
                decor.getWindowVisibleDisplayFrame(frame)
                val height = decor.height
                if (height > 0 && frame.height() > 0) {
                    val x = (location[0] - frame.left).coerceIn(0, (frame.width() - width).coerceAtLeast(0))
                    val y = (location[1] - frame.top).coerceIn(0, (frame.height() - height).coerceAtLeast(0))
                    val attributes = window.attributes
                    if (attributes.x != x || attributes.y != y) {
                        attributes.x = x
                        attributes.y = y
                        window.attributes = attributes
                    }
                }
            }
            decor.viewTreeObserver.addOnGlobalLayoutListener(reposition)
            dialog.setOnDismissListener {
                if (decor.viewTreeObserver.isAlive) decor.viewTreeObserver.removeOnGlobalLayoutListener(reposition)
            }
            decor.requestLayout()
        }
        return true
    }
    var navigationPosition = -1
    var currentColumn = 0
    list.isFocusable = true
    list.setOnKeyListener { _, key, event ->
        if (key == android.view.KeyEvent.KEYCODE_DPAD_LEFT || key == android.view.KeyEvent.KEYCODE_DPAD_RIGHT) {
            if (event.action == android.view.KeyEvent.ACTION_DOWN && columns.isNotEmpty()) {
                val delta = if (key == android.view.KeyEvent.KEYCODE_DPAD_LEFT) -1 else 1
                currentColumn = (currentColumn + delta).coerceIn(0, columns.lastIndex)
                Harbour.call("CB_BROWSE", "col:$tag:${currentColumn + 1}")
            }
            return@setOnKeyListener true
        }
        if (key == android.view.KeyEvent.KEYCODE_DPAD_CENTER || key == android.view.KeyEvent.KEYCODE_ENTER) {
            if (event.action == android.view.KeyEvent.ACTION_DOWN && event.repeatCount == 0) {
                val row = if (navigationPosition in list.firstVisiblePosition..list.lastVisiblePosition)
                    navigationPosition else list.firstVisiblePosition
                if (row >= 0 && currentColumn in columns.indices && "edit" in columns[currentColumn]) {
                    editCell(row, currentColumn)
                    return@setOnKeyListener true
                }
            }
        }
        val action = when (key) {
            android.view.KeyEvent.KEYCODE_DPAD_DOWN -> "down"
            android.view.KeyEvent.KEYCODE_DPAD_UP -> "up"
            android.view.KeyEvent.KEYCODE_PAGE_DOWN -> "pageDown"
            android.view.KeyEvent.KEYCODE_PAGE_UP -> "pageUp"
            android.view.KeyEvent.KEYCODE_MOVE_HOME -> "top"
            android.view.KeyEvent.KEYCODE_MOVE_END -> "bottom"
            else -> null
        }
        if (action == null) false
        else {
            if (event.action == android.view.KeyEvent.ACTION_DOWN) {
                val visible = (list.lastVisiblePosition - list.firstVisiblePosition + 1).coerceAtLeast(1)
                val from = when {
                    !list.isInTouchMode && list.selectedItemPosition >= 0 -> list.selectedItemPosition
                    navigationPosition in list.firstVisiblePosition..list.lastVisiblePosition -> navigationPosition
                    else -> list.firstVisiblePosition.coerceAtLeast(0)
                } + 1
                val target = Harbour.call("CB_BROWSE", "nav:$tag:$action:$visible:$from").toIntOrNull() ?: 0
                if (target > 0) {
                    val position = target - 1
                    val child = list.getChildAt(position - list.firstVisiblePosition)
                    val bottom = list.height - list.paddingBottom
                    val offset = when {
                        child != null && child.bottom <= bottom -> child.top - list.paddingTop
                        position >= list.lastVisiblePosition -> {
                            val height = child?.height ?: list.getChildAt(list.childCount - 1)?.height ?: 0
                            (bottom - list.paddingTop - height).coerceAtLeast(0)
                        }
                        else -> 0
                    }
                    navigationPosition = position
                    list.setSelectionFromTop(position, offset)
                }
            }
            true
        }
    }
    var lastTouchX = 0f
    list.setOnTouchListener { _, event ->
        lastTouchX = event.x
        if (event.actionMasked == android.view.MotionEvent.ACTION_DOWN) {
            navigationPosition = list.pointToPosition(event.x.toInt(), event.y.toInt())
        }
        false
    }
    if ("bcli" in config || "srch" in config || "pos" in config || columns.any { "color" in it || "edit" in it }) list.setOnItemClickListener { _, row, position, _ ->
        if (row is ViewGroup) {
            val col = (0 until row.childCount).firstOrNull {
                lastTouchX >= row.left + row.getChildAt(it).left && lastTouchX < row.left + row.getChildAt(it).right
            }
            if (col != null) {
                currentColumn = col
                Harbour.call("CB_BROWSE", "col:$tag:${col + 1}")
                if ("edit" in columns[col] && editCell(position, col)) return@setOnItemClickListener
            }
        }
        selectedSearchRow = position
        if ("srch" in config) {
            list.setItemChecked(position, true)
            (list.adapter as? BaseAdapter)?.notifyDataSetChanged()
        }
        if ("pos" in config) Harbour.call("CB_BROWSE", "pos:$tag:$position")
        val command = if ("bcli" in config) "cli" else "sel"
        Harbour.call("CB_BROWSE", "$command:$tag:$position")
    }
    if ("blong" in config || "rclk" in config) list.setOnItemLongClickListener { _, row, position, _ ->
        if ("rclk" in config && row is ViewGroup) {
            val col = (0 until row.childCount).firstOrNull {
                lastTouchX >= row.left + row.getChildAt(it).left && lastTouchX < row.left + row.getChildAt(it).right
            }
            if (col != null) Harbour.call("CB_BROWSE", "rck:$tag:$position:$col")
        } else Harbour.call("CB_BROWSE", "lng:$tag:$position")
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
