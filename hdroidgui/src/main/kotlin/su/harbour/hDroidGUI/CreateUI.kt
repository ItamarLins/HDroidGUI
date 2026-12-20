package su.harbour.hDroidGUI

import android.app.AlertDialog
import android.app.DatePickerDialog
import android.app.TimePickerDialog
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.ImageDecoder
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.StateListDrawable
import android.net.Uri
import android.os.Build
import android.text.InputType
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.*
import org.json.JSONArray
import java.io.File
import java.util.Calendar
import java.util.Locale
import kotlin.math.roundToInt

internal class CreateUI(internal val screen: HDActivity) {
    private val styles = mutableMapOf<String, JSONArray>()
    private var dialog: AlertDialog? = null
    private val gets = GetFocus()
    private val muted = mutableSetOf<View>()
    private val values = mutableMapOf<View, String>()
    private val density = screen.resources.displayMetrics.density
    var rootPadding = IntArray(4)
        private set

    fun size(value: Int): Int = if (value <= 0) value else (value * density).roundToInt()

    fun createActivity(spec: String, menu: (List<String>) -> Unit): View? {
        val json = Harbour.json(spec) ?: return null
        val props = properties(json)
        if ("t" in props) screen.title = text(props.getValue("t"))
        if ("notitle" in props) screen.actionBar?.hide()
        props["stlh"]?.let { style(it)?.let { definition -> screen.actionBar?.setBackgroundDrawable(drawable(definition)) } }
        val root = LinearLayout(screen).apply { orientation = LinearLayout.VERTICAL }
        arrays(json).forEach {
            if (it.optString(0) == "menu") menu((1 until it.length()).map { index -> text(it.optString(index)) })
            else make(it)?.let(root::addView)
        }
        rootPadding = intArrayOf(root.paddingLeft, root.paddingTop, root.paddingRight, root.paddingBottom)
        return root
    }

    fun dialogWidget(tag: String): View? =
        dialog?.takeIf { it.isShowing }?.window?.decorView?.findViewWithTag(tag)

    fun commitGet(): Boolean = gets.commitActive()

    fun showDialog(spec: String) {
        val data = Harbour.json(spec) ?: return
        val body = LinearLayout(screen).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(size(20), size(8), size(20), size(8))
        }
        val builder = AlertDialog.Builder(screen).setTitle(text(properties(data)["t"].orEmpty()))
        val edits = mutableListOf<EditText>()
        val buttons = mutableListOf<Pair<String, String>>()
        val widgets = arrays(data).flatMap(::arrays)
        widgets.forEach { definition ->
            val kind = definition.optString(0).substringBefore(':')
            if (kind == "btn") {
                buttons += definition.optString(0).substringAfter(':') to text(properties(definition)["t"].orEmpty())
            } else {
                make(definition)?.let { view ->
                    body.addView(view)
                    if (view is EditText) edits += view
                }
            }
        }
        fun submit(tag: String) {
            val result = if (edits.isEmpty()) "" else JSONArray(edits.map { it.text.toString() }).toString()
            Harbour.call("EVENT_BTNCLICK", tag + result)
        }
        if (buttons.size <= 3) {
            buttons.forEachIndexed { index, (_, title) ->
                when (index) {
                    0 -> builder.setNegativeButton(title, null)
                    1 -> builder.setNeutralButton(title, null)
                    2 -> builder.setPositiveButton(title, null)
                }
            }
        } else {
            buttons.forEach { (tag, title) ->
                body.addView(Button(screen).apply {
                    text = title
                    setOnClickListener { if (commitGet()) { dialog?.dismiss(); submit(tag) } }
                })
            }
        }
        val popup = builder.setView(ScrollView(screen).apply { addView(body) })
            .setCancelable(false).create()
        dialog = popup
        if (buttons.size <= 3) {
            popup.setOnShowListener {
                val roles = listOf(AlertDialog.BUTTON_NEGATIVE, AlertDialog.BUTTON_NEUTRAL, AlertDialog.BUTTON_POSITIVE)
                buttons.forEachIndexed { index, (tag, _) ->
                    popup.getButton(roles[index]).setOnClickListener {
                        if (commitGet()) {
                            popup.dismiss()
                            submit(tag)
                        }
                    }
                }
            }
        }
        popup.show()
    }

    private fun make(data: JSONArray): View? {
        val header = data.optString(0).split(':', limit = 2)
        if (header.size != 2) return null
        val (kind, tag) = header
        val p = properties(data)
        val children = arrays(data).firstOrNull()
        val label = text(p["t"].orEmpty())
        val widget: View = when (kind) {
            "lay" -> LinearLayout(screen).apply {
                orientation = if (p["o"] == "h") LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
                children?.let(::arrays)?.forEach { make(it)?.let(::addView) }
            }
            "pnl" -> LinearLayout(screen).apply {
                orientation = LinearLayout.VERTICAL
                if (label.isNotEmpty()) addView(TextView(screen).apply {
                    text = label
                    p["ct"]?.let(::color)?.let(::setTextColor)
                    font(this, p["f"])
                })
                val content = LinearLayout(screen).apply {
                    orientation = if (p["o"] == "h") LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
                }
                children?.let(::arrays)?.forEach { make(it)?.let(content::addView) }
                addView(content, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
            }
            "txt" -> TextView(screen)
            "own" -> ownerButton(tag, label, p)
            "bar" -> HorizontalScrollView(screen).apply {
                isHorizontalScrollBarEnabled = false
                val row = LinearLayout(screen).apply { orientation = LinearLayout.HORIZONTAL }
                children?.let(::arrays)?.forEach { make(it)?.let(row::addView) }
                addView(row)
            }
            "btn" -> Button(screen).apply {
                if ("bcli" in p) setOnClickListener { if (commitGet()) Harbour.call("EVENT_BTNCLICK", tag) }
            }
            "edi", "get" -> (if (kind == "get") BoundGet(screen, tag, gets) else EditText(screen)).apply {
                hint = text(p["hint"].orEmpty())
                inputType = InputType.TYPE_CLASS_TEXT or when {
                    "pass" in p -> InputType.TYPE_TEXT_VARIATION_PASSWORD
                    p["input"] == "email" -> InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS
                    p["input"] == "multi" -> InputType.TYPE_TEXT_FLAG_MULTI_LINE
                    else -> 0
                }
                if ("pass" !in p) when (p["input"]) {
                    "number" -> inputType = InputType.TYPE_CLASS_NUMBER
                    "decimal" -> inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL or InputType.TYPE_NUMBER_FLAG_SIGNED
                    "phone" -> inputType = InputType.TYPE_CLASS_PHONE
                }
                if (this is BoundGet) {
                    setSingleLine(true)
                    if (p["input"] == "decimal" && "pass" !in p) {
                        keyListener = android.text.method.DigitsKeyListener.getInstance("0123456789.,+-")
                        setRawInputType(InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL or
                            InputType.TYPE_NUMBER_FLAG_SIGNED)
                    }
                    enableFormNavigation()
                } else if ("bkey" in p) setOnKeyListener { _, code, event ->
                    event.action == KeyEvent.ACTION_DOWN && Harbour.call("EVENT_KEYDOWN", "$tag:$code") == "1"
                }
            }
            "che" -> CheckBox(screen).apply {
                isChecked = p["v"] == "1"
                if ("chg" in p) setOnCheckedChangeListener { view, _ -> changed(view, tag) }
            }
            "swi" -> Switch(screen).apply { isChecked = p["v"] == "1" }
            "cmb" -> spinner(tag, p)
            "rad" -> RadioGroup(screen).apply {
                orientation = if (p["o"] == "h") LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
                options(p).forEach { option -> addView(RadioButton(screen).apply { text = option; id = View.generateViewId() }) }
                setValue(this, p["v"].orEmpty())
                if ("chg" in p) setOnCheckedChangeListener { view, _ -> changed(view, tag) }
            }
            "sld" -> SeekBar(screen).apply {
                max = p["max"]?.toIntOrNull()?.coerceAtLeast(1) ?: 100
                progress = p["v"]?.toIntOrNull() ?: 0
                if ("chg" in p) setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                    override fun onProgressChanged(bar: SeekBar, value: Int, fromUser: Boolean) {
                        if (fromUser) changed(bar, tag)
                    }
                    override fun onStartTrackingTouch(bar: SeekBar) = Unit
                    override fun onStopTrackingTouch(bar: SeekBar) = Unit
                })
            }
            "prg" -> ProgressBar(screen, null, android.R.attr.progressBarStyleHorizontal).apply {
                max = p["max"]?.toIntOrNull()?.coerceAtLeast(1) ?: 100
                progress = p["v"]?.toIntOrNull() ?: 0
            }
            "dat", "tim" -> picker(kind, tag, label, p)
            "scr" -> ScrollView(screen).apply {
                isFillViewport = true
                children?.let(::arrays)?.firstOrNull()?.let(::make)?.let(::addView)
            }
            "tab" -> tabs(tag, p, children)
            "web" -> WebView(screen).apply {
                webViewClient = WebViewClient()
                settings.allowFileAccess = false
                settings.allowContentAccess = false
                settings.javaScriptEnabled = "js" in p
                settings.builtInZoomControls = "zoom" in p
                settings.displayZoomControls = false
                if (Uri.parse(label).scheme in setOf("https", "http")) loadUrl(label)
            }
            "img" -> ImageView(screen).apply { image(this, p["uri"].orEmpty()) }
            "brw" -> browse(tag, p)
            else -> return null
        }
        if (kind != "brw") widget.tag = tag
        if (widget is TextView) {
            if (kind != "dat" && kind != "tim") widget.text = label
            p["ct"]?.let(::color)?.let(widget::setTextColor)
            font(widget, p["f"])
        }
        if (kind == "swi" && "chg" in p) {
            (widget as Switch).setOnCheckedChangeListener { view, _ -> changed(view, tag) }
        }
        val container = if (kind == "txt" && "vscroll" in p) ScrollView(screen).apply { addView(widget) }
            else if (kind == "txt" && "hscroll" in p) HorizontalScrollView(screen).apply { addView(widget) }
            else widget
        val dimensions = when {
            kind == "brw" && "h" !in p -> p + ("h" to "240")
            kind == "own" && "w" !in p -> p + ("w" to "-2")
            else -> p
        }
        decorate(container, dimensions)
        if (kind == "pnl") {
            if (listOf("pl", "pt", "pr", "pb").none(p::containsKey))
                container.setPadding(size(10), size(8), size(10), size(8))
            if ("noborder" !in p) {
                container.foreground = GradientDrawable().apply {
                    setColor(Color.TRANSPARENT)
                    setStroke(size(1).coerceAtLeast(1), p["border"]?.let(::color) ?: 0xFF808080.toInt())
                    cornerRadius = size(4).toFloat()
                }
            }
        }
        return container
    }

    private fun ownerButton(tag: String, label: String, p: Map<String, String>): Button =
        Button(screen).apply {
            isAllCaps = false
            isEnabled = p["ena"] != "0"
            val icon = p["ico"].orEmpty()
            val name = if (icon.startsWith("$$")) icon.drop(2) else "hd_action_$icon"
            val id = if (icon.isEmpty()) 0 else resource(name, "drawable")
            if (id != 0) {
                val drawable = screen.getDrawable(id)?.mutate()
                drawable?.setBounds(0, 0, size(24), size(24))
                drawable?.setTintList(textColors)
                setCompoundDrawablesRelative(drawable, null, null, null)
                compoundDrawablePadding = size(6)
            }
            contentDescription = text(p["tip"].orEmpty()).ifEmpty { label.ifEmpty { icon } }
            if ("bcli" in p) setOnClickListener {
                if (isEnabled && commitGet()) Harbour.call("EVENT_BTNCLICK", tag)
            }
        }

    private fun options(p: Map<String, String>): List<String> =
        Harbour.json(p["items"].orEmpty())?.let { options ->
            (0 until options.length()).map { text(options.optString(it)) }
        }.orEmpty()

    private fun spinner(tag: String, p: Map<String, String>): Spinner = Spinner(screen).apply {
        val entries = options(p)
        adapter = ArrayAdapter(screen, android.R.layout.simple_spinner_item, entries).apply {
            setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
        }
        val initial = (p["v"]?.toIntOrNull() ?: 1).coerceIn(1, entries.size.coerceAtLeast(1))
        if (entries.isNotEmpty()) setSelection(initial - 1)
        if ("chg" in p) {
            values[this] = initial.toString()
            onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
                override fun onNothingSelected(parent: AdapterView<*>?) = Unit
                override fun onItemSelected(parent: AdapterView<*>?, view: View?, position: Int, id: Long) {
                    val current = (position + 1).toString()
                    if (values.put(this@apply, current) != current) changed(this@apply, tag)
                }
            }
        }
    }

    private fun picker(kind: String, tag: String, label: String, p: Map<String, String>): Button = Button(screen).apply {
        hint = label
        setValue(this, p["v"].orEmpty())
        setOnClickListener {
            val now = Calendar.getInstance()
            val parts = value(this).split('-', ':').mapNotNull(String::toIntOrNull)
            fun selected(result: String) {
                setValue(this, result)
                if ("chg" in p) changed(this, tag)
            }
            if (kind == "dat") {
                DatePickerDialog(screen, { _, year, month, day ->
                    selected(String.format(Locale.ROOT, "%04d-%02d-%02d", year, month + 1, day))
                }, parts.getOrElse(0) { now.get(Calendar.YEAR) },
                    parts.getOrNull(1)?.minus(1) ?: now.get(Calendar.MONTH),
                    parts.getOrElse(2) { now.get(Calendar.DAY_OF_MONTH) }).show()
            } else {
                TimePickerDialog(screen, { _, hour, minute ->
                    selected(String.format(Locale.ROOT, "%02d:%02d", hour, minute))
                }, parts.getOrElse(0) { now.get(Calendar.HOUR_OF_DAY) },
                    parts.getOrElse(1) { now.get(Calendar.MINUTE) },
                    android.text.format.DateFormat.is24HourFormat(screen)).show()
            }
        }
    }

    private fun tabs(tag: String, p: Map<String, String>, children: JSONArray?): Tabs {
        val result = Tabs(screen).apply { canChange = ::commitGet }
        val pages = children?.let(::arrays).orEmpty()
        val titles = options(p)
        pages.forEachIndexed { index, page ->
            val view = make(page) ?: return@forEachIndexed
            result.add(titles.getOrNull(index) ?: (index + 1).toString(), view)
        }
        result.select(p["v"]?.toIntOrNull() ?: 1)
        if ("chg" in p) result.onChange = { changed(result, tag) }
        return result
    }

    fun value(view: View): String = when (view) {
        is CompoundButton -> if (view.isChecked) "1" else "0"
        is RadioGroup -> (view.indexOfChild(view.findViewById<RadioButton>(view.checkedRadioButtonId)) + 1).toString()
        is Spinner -> (view.selectedItemPosition + 1).toString()
        is ProgressBar -> view.progress.toString()
        is Tabs -> view.selected.toString()
        else -> values[view].orEmpty()
    }

    fun setValue(view: View, value: String) {
        val index = value.toIntOrNull()
        when (view) {
            is RadioGroup -> {
                val child = if (index != null && index in 1..view.childCount) view.getChildAt(index - 1) else null
                if (child == null) view.clearCheck() else view.check(child.id)
            }
            is Spinner -> if (index != null && index in 1..view.count) {
                values[view] = value
                view.setSelection(index - 1)
            }
            is ProgressBar -> if (index != null) view.progress = index.coerceIn(0, view.max)
            is Tabs -> if (index != null) view.select(index)
            is Button -> {
                values[view] = value
                view.text = value.ifEmpty { view.hint }
            }
        }
    }

    fun withoutEvents(view: View, action: () -> Unit) {
        muted.add(view)
        try { action() } finally { muted.remove(view) }
    }

    private fun changed(view: View, tag: String) {
        if (view !in muted) Harbour.call("EVENT_CHANGE", "$tag:" + value(view))
    }

    internal fun decorate(view: View, p: Map<String, String>) {
        val bounds = LinearLayout.LayoutParams(size(p["w"]?.toIntOrNull() ?: MATCH_PARENT),
            size(p["h"]?.toIntOrNull() ?: WRAP_CONTENT))
        if (bounds.width == 0 || bounds.height == 0) bounds.weight = 1f
        fun edge(key: String) = size(p[key]?.toIntOrNull() ?: 0)
        bounds.setMargins(edge("ml"), edge("mt"), edge("mr"), edge("mb"))
        view.layoutParams = bounds
        p["ali"]?.toIntOrNull()?.let { align ->
            when (view) {
                is TextView -> view.gravity = gravity(align)
                is LinearLayout -> view.gravity = gravity(align)
                else -> bounds.gravity = gravity(align)
            }
        }
        p["cb"]?.let(::color)?.let(view::setBackgroundColor)
        p["stl"]?.let { applyStyle(view, it) }
        if (listOf("pl", "pt", "pr", "pb").any(p::containsKey)) {
            view.setPadding(edge("pl"), edge("pt"), edge("pr"), edge("pb"))
        }
    }

    internal fun applyStyle(view: View, spec: String) {
        val definitions = spec.split(',').take(3).map(::style)
        val states = arrayOf(intArrayOf(android.R.attr.state_pressed),
            intArrayOf(android.R.attr.state_focused), intArrayOf())
        val normal = definitions.getOrNull(0)
        val ordered = listOf(definitions.getOrNull(2), definitions.getOrNull(1), normal)
        val backgrounds = StateListDrawable()
        ordered.forEachIndexed { index, definition ->
            definition?.let { drawable(it) }?.let { backgrounds.addState(states[index], it) }
        }
        if (ordered.any { it != null }) view.background = backgrounds
        if (view is TextView && definitions.any { color(it?.optString(3).orEmpty()) != null }) {
            val base = color(normal?.optString(3).orEmpty()) ?: view.currentTextColor
            view.setTextColor(ColorStateList(states, ordered.map { color(it?.optString(3).orEmpty()) ?: base }.toIntArray()))
        }
    }

    private fun style(id: String): JSONArray? = if (id.isEmpty()) null else
        styles[id] ?: Harbour.json(Harbour.call("CB_STYLE", id))?.also { styles[id] = it }

    private fun drawable(definition: JSONArray): GradientDrawable? {
        val colors = definition.optJSONArray(1) ?: return null
        val palette = (0 until colors.length()).mapNotNull { color(colors.optString(it)) }.toIntArray()
        if (palette.isEmpty()) return null
        val orientations = arrayOf(GradientDrawable.Orientation.BL_TR, GradientDrawable.Orientation.BOTTOM_TOP,
            GradientDrawable.Orientation.BR_TL, GradientDrawable.Orientation.LEFT_RIGHT, GradientDrawable.Orientation.RIGHT_LEFT,
            GradientDrawable.Orientation.TL_BR, GradientDrawable.Orientation.TOP_BOTTOM, GradientDrawable.Orientation.TR_BL)
        val result = if (palette.size == 1) GradientDrawable().apply { setColor(palette[0]) }
            else GradientDrawable(orientations.getOrElse(definition.optInt(0)) { orientations[1] }, palette)
        definition.optJSONArray(2)?.let { corners ->
            if (corners.length() == 1) result.cornerRadius = corners.optDouble(0).toFloat() * density / 2
            else if (corners.length() > 1) result.cornerRadii = FloatArray(8) { corners.optDouble(it, 0.0).toFloat() * density / 2 }
        }
        return result
    }

    fun text(value: String): String = if (!value.startsWith("$$")) value else
        resource(value.drop(2), "string").takeIf { it != 0 }?.let(screen::getString).orEmpty()

    fun image(view: ImageView, uri: String) {
        if (uri.isBlank()) {
            view.setImageDrawable(null)
            return
        }
        if (uri.startsWith("$$")) {
            view.setImageResource(resource(uri.drop(2), "drawable"))
            return
        }
        val source = Uri.parse(uri)
        val local = when {
            source.scheme in setOf("file", "content") -> source
            source.scheme == null -> {
                val file = File(uri)
                Uri.fromFile(if (file.isAbsolute) file else File(screen.filesDir, uri))
            }
            else -> return
        }
        if (Build.VERSION.SDK_INT >= 28) {
            val decode = ImageDecoder.createSource(screen.contentResolver, local)
            runCatching {
                ImageDecoder.decodeDrawable(decode) { decoder, info, _ ->
                    val edge = maxOf(info.size.width, info.size.height)
                    if (edge > 2048) decoder.setTargetSampleSize((edge + 2047) / 2048)
                }
            }.onSuccess(view::setImageDrawable).onFailure { error ->
                Harbour.hlog(error.toString())
                view.setImageDrawable(null)
            }
        } else {
            view.setImageURI(local)
        }
    }

    private fun resource(name: String, type: String): Int =
        screen.resources.getIdentifier(name, type, screen.packageName)

    internal fun color(value: String): Int? = runCatching { Color.parseColor(value) }.getOrNull()

    internal fun font(view: TextView, definition: String?) {
        val parts = definition?.split('/') ?: return
        val face = when (parts.getOrNull(0)?.toIntOrNull()) {
            1 -> Typeface.SANS_SERIF
            2 -> Typeface.SERIF
            3 -> Typeface.MONOSPACE
            else -> Typeface.DEFAULT
        }
        view.setTypeface(face, parts.getOrNull(1)?.toIntOrNull() ?: Typeface.NORMAL)
        parts.getOrNull(2)?.toFloatOrNull()?.takeIf { it > 0 }?.let { view.textSize = it }
    }

    internal fun gravity(value: Int): Int =
        (if (value and 1 != 0) Gravity.CENTER_HORIZONTAL else if (value and 2 != 0) Gravity.END else Gravity.START) or
            (if (value and 4 != 0) Gravity.CENTER_VERTICAL else if (value and 8 != 0) Gravity.BOTTOM else Gravity.TOP)
}

internal fun arrays(array: JSONArray): List<JSONArray> =
    (0 until array.length()).mapNotNull(array::optJSONArray)

internal fun properties(array: JSONArray): Map<String, String> = buildMap {
    for (index in 1 until array.length()) {
        val entry = array.opt(index) as? String ?: continue
        val colon = entry.indexOf(':')
        if (colon >= 0) put(entry.substring(0, colon), entry.substring(colon + 1))
    }
}
