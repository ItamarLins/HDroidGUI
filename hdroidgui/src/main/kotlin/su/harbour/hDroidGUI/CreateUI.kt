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
import android.text.method.PasswordTransformationMethod
import android.view.MotionEvent
import android.view.accessibility.AccessibilityNodeInfo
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
    private val drawers = mutableSetOf<DrawerHost>()
    private val gets = GetFocus()
    private val muted = mutableSetOf<View>()
    private val values = mutableMapOf<View, String>()
    private val minimums = mutableMapOf<View, Int>()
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
        dialog?.takeIf { it.isShowing }?.window?.decorView?.findViewWithTag<View>(tag)
            ?: drawers.firstNotNullOfOrNull { it.menuWidget(tag) }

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
            "lay" -> {
                val items = children?.let(::arrays).orEmpty()
                val drawer = items.firstOrNull { it.optString(0).startsWith("drw:") }
                if (drawer != null) LinearLayout(screen).apply {
                    orientation = LinearLayout.VERTICAL
                    addView(DrawerHost(drawer, items.filter { it !== drawer }),
                        LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.MATCH_PARENT))
                }
                else LinearLayout(screen).apply {
                    orientation = if (p["o"] == "h") LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
                    items.forEach { make(it)?.let(::addView) }
                }
            }
            "pnl" -> if ("side" in p) {
                SidePanel(tag, label, p, children)
            } else LinearLayout(screen).apply {
                orientation = LinearLayout.VERTICAL
                if (label.isNotEmpty()) addView(TextView(screen).apply {
                    text = label
                    val styleColor = p["stl"]?.let(::style)?.optString(3)?.let(::color)
                    (styleColor ?: p["ct"]?.let(::color))?.let(::setTextColor)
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
            "search" -> SearchView(screen).apply {
                setIconifiedByDefault(false)
                queryHint = text(p["t"].orEmpty())
                setQuery(p["v"].orEmpty(), false)
                setOnQueryTextListener(object : SearchView.OnQueryTextListener {
                    override fun onQueryTextChange(newText: String): Boolean {
                        if ("chg" in p && this@apply !in muted)
                            Harbour.call("EVENT_CHANGE", "$tag:$newText")
                        return true
                    }
                    override fun onQueryTextSubmit(query: String): Boolean {
                        if (commitGet()) Harbour.call("EVENT_BTNCLICK", tag)
                        clearFocus()
                        return true
                    }
                })
            }
            "edi", "get" -> (if (kind == "get") BoundGet(screen, tag, gets) else EditText(screen)).apply {
                hint = text(p["hint"].orEmpty())
                p["maxlen"]?.toIntOrNull()?.takeIf { it > 0 }?.let {
                    filters = arrayOf(android.text.InputFilter.LengthFilter(it))
                }
                inputType = InputType.TYPE_CLASS_TEXT or when {
                    "pass" in p -> InputType.TYPE_TEXT_VARIATION_PASSWORD
                    p["input"] == "email" -> InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS
                    p["input"] == "multi" -> InputType.TYPE_TEXT_FLAG_MULTI_LINE
                    else -> 0
                }
                if ("pass" in p && "reveal" in p) enablePasswordReveal()
                if ("pass" !in p) when (p["input"]) {
                    "number" -> inputType = InputType.TYPE_CLASS_NUMBER
                    "decimal" -> inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL or InputType.TYPE_NUMBER_FLAG_SIGNED
                    "phone" -> inputType = InputType.TYPE_CLASS_PHONE
                }
                    if ("chg" in p) addTextChangedListener(object : android.text.TextWatcher {
                        override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) = Unit
                        override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                            Harbour.call("EVENT_CHANGE", "$tag:" + s.toString())
                        }
                        override fun afterTextChanged(s: android.text.Editable?) = Unit
                    })
                if (this is BoundGet) {
                    setSingleLine(true)
                    if (p["input"] == "decimal" && "pass" !in p) {
                        keyListener = android.text.method.DigitsKeyListener.getInstance("0123456789.,+-")
                        setRawInputType(InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL or
                            InputType.TYPE_NUMBER_FLAG_SIGNED)
                    }
                    if (p["input"] == "date") enableDatePicker()
                    enableFormNavigation("bkey" in p)
                } else {
                    if ("bkey" in p) setOnKeyListener { _, code, event ->
                        event.action == KeyEvent.ACTION_DOWN && Harbour.call("EVENT_KEYDOWN", "$tag:$code") == "1"
                    }
                }
            }
            "elbl" -> EditableLabel(screen, tag, gets, label).apply {
            }
            "stp" -> BoundStep(screen, tag, gets, p)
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
                val minimum = p["min"]?.toIntOrNull() ?: 0
                minimums[this] = minimum
                max = ((p["max"]?.toIntOrNull() ?: 100) - minimum).coerceAtLeast(1)
                progress = ((p["v"]?.toIntOrNull() ?: minimum) - minimum).coerceIn(0, max)
                if ("chg" in p) setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                    override fun onProgressChanged(bar: SeekBar, value: Int, fromUser: Boolean) {
                        if (fromUser) changed(bar, tag)
                    }
                    override fun onStartTrackingTouch(bar: SeekBar) = Unit
                    override fun onStopTrackingTouch(bar: SeekBar) = Unit
                })
            }
            "lvl" -> {
                val minimum = p["min"]?.toIntOrNull() ?: 0
                val maximum = p["max"]?.toIntOrNull() ?: 100
                val range = (maximum.toLong() - minimum).coerceIn(1L, Int.MAX_VALUE.toLong()).toInt()
                val warning = p["warn"]?.toIntOrNull() ?: minimum
                val critical = p["crit"]?.toIntOrNull() ?: maximum
                fun levelColor(key: String, fallback: Int) =
                    runCatching { Color.parseColor(p[key]) }.getOrDefault(fallback)
                val colors = intArrayOf(levelColor("normalcolor", Color.rgb(46, 125, 50)),
                    levelColor("warncolor", Color.rgb(245, 158, 11)),
                    levelColor("critcolor", Color.rgb(198, 40, 40)))
                LevelBar(screen, minimum, warning, critical, colors).apply {
                    minimums[this] = minimum
                    max = range
                    setLevel(p["v"]?.toIntOrNull() ?: minimum)
                }
            }
            "prg" -> ProgressBar(screen, null, android.R.attr.progressBarStyleHorizontal).apply {
                val minimum = p["min"]?.toIntOrNull() ?: 0
                minimums[this] = minimum
                max = ((p["max"]?.toIntOrNull() ?: 100) - minimum).coerceAtLeast(1)
                progress = ((p["v"]?.toIntOrNull() ?: minimum) - minimum).coerceIn(0, max)
            }
            "dat", "tim" -> picker(kind, tag, label, p)
            "scr" -> ScrollView(screen).apply {
                isFillViewport = true
                children?.let(::arrays)?.firstOrNull()?.let(::make)?.let(::addView)
            }
            "scrh" -> HorizontalScrollView(screen).apply {
                isFillViewport = true
                children?.let(::arrays)?.firstOrNull()?.let(::make)?.let(::addView)
            }
            "scr2" -> HorizontalScrollView(screen).apply {
                isFillViewport = true
                addView(ScrollView(screen).apply {
                    isFillViewport = true
                    children?.let(::arrays)?.firstOrNull()?.let(::make)?.let(::addView)
                }, android.widget.FrameLayout.LayoutParams(android.view.ViewGroup.LayoutParams.WRAP_CONTENT, MATCH_PARENT))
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
            "media" -> MediaView(screen, tag, p["controls"] != "0", "done" in p, "err" in p).apply {
                setSource(p["uri"].orEmpty())
            }
            "img" -> ImageView(screen).apply { image(this, p["uri"].orEmpty()) }
            "lst", "ckl" -> SelectionList(screen, kind == "ckl", ::text).apply {
                setEntries(try { JSONArray(p["entries"] ?: "[]") } catch (_: Exception) { JSONArray() })
                if (kind == "lst") select(p["v"].orEmpty())
                if ("chg" in p) setOnItemClickListener { _, _, _, _ -> changed(this, tag) }
            }
            "grd" -> SelectionGrid(screen, p["cols"]?.toIntOrNull() ?: 0,
                p["tilew"]?.toIntOrNull() ?: 120, p["tileh"]?.toIntOrNull() ?: 80, ::text).apply {
                setEntries(try { JSONArray(p["entries"] ?: "[]") } catch (_: Exception) { JSONArray() })
                select(p["v"]?.toIntOrNull() ?: 0)
                if ("chg" in p) setOnItemClickListener { _, _, _, _ -> changed(this, tag) }
            }
            "cht" -> ChartView(screen).apply {
                update(runCatching { org.json.JSONObject(p["chart"].orEmpty()) }.getOrDefault(org.json.JSONObject()))
            }
            "spt" -> SplitterView(screen, p["vertical"] != "0", size(p["min"]?.toIntOrNull() ?: 48)) {
                Harbour.call("EVENT_SPLIT", tag)
            }
            "tre" -> treeView(tag, p)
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
            kind == "tre" && "h" !in p -> p + ("h" to "240")
            (kind == "brw" || kind == "grd") && "h" !in p -> p + ("h" to "240")
            kind == "stp" && "w" !in p -> p + ("w" to "200")
            kind == "own" && "w" !in p -> p + ("w" to "-2")
            else -> p
        }
        decorate(container, if (widget is SidePanel) dimensions + ("w" to widget.initialWidth().toString()) else dimensions)
        if (widget is SidePanel) widget.captureExpandedAppearance()
        if (kind == "pnl" && widget !is SidePanel) {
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

    internal inner class DrawerHost(definition: JSONArray, items: List<JSONArray>) : LinearLayout(screen) {
        private val tagName = definition.optString(0).substringAfter(':')
        private val props = properties(definition)
        private var popup: android.app.Dialog? = null
        private val menu = LinearLayout(screen).apply { orientation = VERTICAL }
        private val toggle = Button(screen).apply {
            text = "☰"
            isAllCaps = false
            contentDescription = "Abrir menu de navegação"
            setOnClickListener { if (commitGet()) Harbour.call("EVENT_DRAWERTOGGLE", tagName) }
        }

        init {
            orientation = VERTICAL
            tag = tagName
            addView(toggle, LayoutParams(size(52), size(48)))
            val body = LinearLayout(screen).apply { orientation = VERTICAL }
            items.forEach { make(it)?.let(body::addView) }
            addView(body, LayoutParams(LayoutParams.MATCH_PARENT, 0, 1f))
            val title = text(props["t"].orEmpty()).ifEmpty { "Navegação" }
            val heading = LinearLayout(screen).apply { orientation = HORIZONTAL }
            heading.addView(TextView(screen).apply {
                text = title
                textSize = 18f
                gravity = Gravity.CENTER_VERTICAL
            }, LayoutParams(0, size(52), 1f))
            heading.addView(Button(screen).apply {
                text = "×"
                contentDescription = "Fechar menu"
                setOnClickListener { Harbour.call("EVENT_DRAWERTOGGLE", tagName) }
            }, LayoutParams(size(48), size(48)))
            menu.setPadding(size(10), size(12), size(10), size(12))
            menu.addView(heading)
            val list = LinearLayout(screen).apply { orientation = VERTICAL }
            definition.optJSONArray(definition.length() - 1)?.let(::arrays)?.forEach {
                make(it)?.let(list::addView)
            }
            menu.addView(ScrollView(screen).apply { addView(list) },
                LayoutParams(LayoutParams.MATCH_PARENT, 0, 1f))
        }

        fun menuWidget(tag: String): View? =
            if (popup?.isShowing == true) menu.findViewWithTag<View>(tag) else null

        override fun onAttachedToWindow() {
            super.onAttachedToWindow()
            drawers.add(this)
        }

        override fun onDetachedFromWindow() {
            popup?.dismiss()
            drawers.remove(this)
            super.onDetachedFromWindow()
        }

        fun setOpen(open: Boolean) {
            if (!open) { popup?.dismiss(); return }
            if (popup != null) return
            val dialog = android.app.Dialog(screen)
            dialog.setContentView(menu)
            dialog.setCanceledOnTouchOutside(true)
            dialog.window?.apply {
                setBackgroundDrawableResource(android.R.color.transparent)
                val attrs = android.util.TypedValue()
                if (screen.theme.resolveAttribute(android.R.attr.colorBackground, attrs, true))
                    menu.setBackgroundColor(if (attrs.resourceId != 0) screen.getColor(attrs.resourceId) else attrs.data)
                setGravity(Gravity.START or Gravity.TOP)
                addFlags(android.view.WindowManager.LayoutParams.FLAG_DIM_BEHIND)
                setDimAmount(0.5f)
            }
            dialog.setOnDismissListener {
                (menu.parent as? android.view.ViewGroup)?.removeView(menu)
                popup = null
                Harbour.call("EVENT_DRAWERCLOSED", tagName)
            }
            popup = dialog
            dialog.show()
            val width = size(props["w"]?.toIntOrNull()?.coerceAtLeast(120) ?: 248)
                .coerceAtMost(screen.resources.displayMetrics.widthPixels)
            dialog.window?.setLayout(width, android.view.ViewGroup.LayoutParams.MATCH_PARENT)
        }
    }

    internal inner class SidePanel(
        private val panelTag: String, label: String, p: Map<String, String>, children: JSONArray?
    ) : LinearLayout(screen) {
        private val expandedWidth = size(p["w"]?.toIntOrNull()?.coerceAtLeast(48) ?: 220)
        private val content = LinearLayout(screen).apply { orientation = VERTICAL }
        private val toggle = Button(screen).apply {
            isAllCaps = false
            contentDescription = "Recolher ou expandir painel"
            setBackgroundColor(Color.TRANSPARENT)
            textSize = 20f
        }
        private var collapsed = false
        private var expandedBackground: android.graphics.drawable.Drawable? = null
        private var autoCollapse = "auto" in p
        private val collapseLater = Runnable {
            if (autoCollapse && !collapsed) Harbour.call("EVENT_PANELTOGGLE", panelTag)
        }
        init {
            orientation = HORIZONTAL
            if (label.isNotEmpty()) content.addView(TextView(screen).apply { text = label })
            children?.let(::arrays)?.forEach { make(it)?.let(content::addView) }
            addView(content, LayoutParams(0, LayoutParams.MATCH_PARENT, 1f))
            addView(toggle, LayoutParams(size(40), size(40)))
            toggle.setOnClickListener {
                if (commitGet()) Harbour.call("EVENT_PANELTOGGLE", panelTag)
            }
            applyCollapsed("collapsed" in p)
        }

        fun setAutoCollapse(enabled: Boolean) {
            autoCollapse = enabled
            if (!enabled) removeCallbacks(collapseLater)
        }

        override fun dispatchHoverEvent(event: android.view.MotionEvent): Boolean {
            if (autoCollapse) {
                when (event.actionMasked) {
                    android.view.MotionEvent.ACTION_HOVER_ENTER -> {
                        removeCallbacks(collapseLater)
                        if (collapsed) Harbour.call("EVENT_PANELTOGGLE", panelTag)
                    }
                    android.view.MotionEvent.ACTION_HOVER_EXIT -> {
                        removeCallbacks(collapseLater)
                        postDelayed(collapseLater, 800)
                    }
                }
            }
            return super.dispatchHoverEvent(event)
        }

        override fun onDetachedFromWindow() {
            removeCallbacks(collapseLater)
            super.onDetachedFromWindow()
        }

        fun captureExpandedAppearance() {
            expandedBackground = background
            if (collapsed) background = null
        }

        fun applyCollapsed(collapsed: Boolean) {
            this.collapsed = collapsed
            background = if (collapsed) null else expandedBackground
            content.visibility = if (collapsed) GONE else VISIBLE
            toggle.text = if (collapsed) "»" else "«"
            layoutParams?.let {
                it.width = if (collapsed) size(40) else expandedWidth
                requestLayout()
            }
        }

        fun initialWidth(): Int = if (content.visibility == GONE) 40 else
            (expandedWidth / density).roundToInt()
    }

    private fun treeView(tag: String, p: Map<String, String>): TreeList =
        TreeList(screen, ::size, ::text, { id ->
            if (commitGet()) Harbour.call("EVENT_BTNCLICK", "$tag:$id")
        }, { id, open -> Harbour.call("EVENT_TREEEXPAND", "$tag:$id:${if (open) 1 else 0}") }).apply {
            setNodes(Harbour.json(p["nodes"].orEmpty()) ?: JSONArray())
            select(p["v"]?.toIntOrNull() ?: 0)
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

    private fun spinner(tag: String, p: Map<String, String>): Spinner =
        (if (p["dialog"] == "1") Spinner(screen, Spinner.MODE_DIALOG) else Spinner(screen)).apply {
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

    fun setSpinnerOptions(view: Spinner, entries: org.json.JSONArray) {
        val labels = (0 until entries.length()).map { text(entries.optString(it)) }
        val selection = view.selectedItemPosition.coerceIn(0, (labels.size - 1).coerceAtLeast(0))
        values[view] = if (labels.isEmpty()) "0" else (selection + 1).toString()
        view.adapter = ArrayAdapter(screen, android.R.layout.simple_spinner_item, labels).apply {
            setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
        }
        if (labels.isNotEmpty()) view.setSelection(selection)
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
        val result = Tabs(screen, p["h"] == "-1", "drag" in p, p["tabhide"] != "1").apply { canChange = ::commitGet }
        val pages = children?.let(::arrays).orEmpty()
        val titles = options(p)
        pages.forEachIndexed { index, page ->
            val view = make(page) ?: return@forEachIndexed
            result.add(titles.getOrNull(index) ?: (index + 1).toString(), view)
        }
        result.select(p["v"]?.toIntOrNull() ?: 1)
        if ("chg" in p) result.onChange = { changed(result, tag) }
        result.onReorder = { from, to ->
            if (result !in muted) Harbour.call("EVENT_REORDER", "$tag:$from:$to")
        }
        return result
    }

    fun value(view: View): String = when (view) {
        is SearchView -> view.query.toString()
        is TreeList -> view.selected.toString()
        is SelectionList -> view.selection()
        is SelectionGrid -> view.selection()
        is CompoundButton -> if (view.isChecked) "1" else "0"
        is RadioGroup -> (view.indexOfChild(view.findViewById<RadioButton>(view.checkedRadioButtonId)) + 1).toString()
        is Spinner -> (view.selectedItemPosition + 1).toString()
        is ProgressBar -> (view.progress + (minimums[view] ?: 0)).toString()
        is Tabs -> view.selected.toString()
        else -> values[view].orEmpty()
    }

    fun setValue(view: View, value: String) {
        val index = value.toIntOrNull()
        when (view) {
            is TreeList -> view.select(index ?: 0)
            is SelectionList -> view.select(value)
            is SelectionGrid -> view.select(index ?: 0)
            is RadioGroup -> {
                val child = if (index != null && index in 1..view.childCount) view.getChildAt(index - 1) else null
                if (child == null) view.clearCheck() else view.check(child.id)
            }
            is Spinner -> if (index != null && index in 1..view.count) {
                values[view] = value
                view.setSelection(index - 1)
            }
            is LevelBar -> if (index != null) view.setLevel(index)
            is ProgressBar -> if (index != null) view.progress = (index - (minimums[view] ?: 0)).coerceIn(0, view.max)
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

    private fun EditText.enablePasswordReveal() {
        val field = this
        val iconSize = size(24)
        var visible = false
        fun updateIcon() {
            val icon = screen.getDrawable(if (visible) R.drawable.hd_password_visible else R.drawable.hd_password_hidden)!!
            icon.setTint(0xffa9b8c8.toInt())
            icon.setBounds(0, 0, iconSize, iconSize)
            field.setCompoundDrawables(null, null, icon, null)
            field.compoundDrawablePadding = size(8)
        }
        fun toggle() {
            val start = field.selectionStart
            val end = field.selectionEnd
            visible = !visible
            field.transformationMethod = if (visible) null else PasswordTransformationMethod.getInstance()
            if (start >= 0 && end >= 0) field.setSelection(start.coerceAtMost(field.length()), end.coerceAtMost(field.length()))
            updateIcon()
            field.sendAccessibilityEvent(android.view.accessibility.AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED)
        }
        updateIcon()
        setOnTouchListener { _, event ->
            val onIcon = event.x >= field.width - field.paddingRight - iconSize - size(8)
            if (onIcon) {
                if (event.action == MotionEvent.ACTION_UP) toggle()
                true
            } else false
        }
        accessibilityDelegate = object : View.AccessibilityDelegate() {
            override fun onInitializeAccessibilityNodeInfo(host: View, info: AccessibilityNodeInfo) {
                super.onInitializeAccessibilityNodeInfo(host, info)
                info.addAction(AccessibilityNodeInfo.AccessibilityAction(
                    R.id.hd_toggle_password, if (visible) "Ocultar senha" else "Mostrar senha"))
            }
            override fun performAccessibilityAction(host: View, action: Int, args: android.os.Bundle?): Boolean {
                if (action == R.id.hd_toggle_password) { toggle(); return true }
                return super.performAccessibilityAction(host, action, args)
            }
        }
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
        val ordered = listOf(definitions.getOrNull(1), definitions.getOrNull(2), normal)
        val backgrounds = StateListDrawable()
        ordered.forEachIndexed { index, definition ->
            definition?.let { drawable(it) }?.let { backgrounds.addState(states[index], it) }
        }
        if (ordered.any { it != null }) {
            view.backgroundTintList = null
            view.background = backgrounds
        }
        if (view is TextView && definitions.any { color(it?.optString(3).orEmpty()) != null }) {
            val base = color(normal?.optString(3).orEmpty()) ?: view.currentTextColor
            view.setTextColor(ColorStateList(states, ordered.map { color(it?.optString(3).orEmpty()) ?: base }.toIntArray()))
            view.compoundDrawableTintList = view.textColors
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
        val isSvg = local.path?.substringAfterLast('.')?.equals("svg", ignoreCase = true) == true ||
            (local.scheme == "content" && screen.contentResolver.getType(local) == "image/svg+xml")
        if (isSvg) {
            runCatching {
                val bytes = screen.contentResolver.openInputStream(local)?.use { input ->
                    val output = java.io.ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        require(output.size() + count <= 2 * 1024 * 1024) { "SVG exceeds 2 MiB" }
                        output.write(buffer, 0, count)
                    }
                    output.toByteArray()
                } ?: error("Cannot open SVG")
                val xml = bytes.toString(Charsets.UTF_8)
                require(!xml.contains("<!DOCTYPE", ignoreCase = true) &&
                    !xml.contains("<!ENTITY", ignoreCase = true)) { "SVG DTD is not supported" }
                val svg = com.caverock.androidsvg.SVG.getFromString(xml)
                val ratio = svg.documentAspectRatio.takeIf { it.isFinite() && it > 0f } ?: 1f
                val width = (1024 * minOf(1f, ratio)).roundToInt().coerceIn(1, 1024)
                val height = (1024 / ratio.coerceAtLeast(1f)).roundToInt().coerceIn(1, 1024)
                val picture = svg.renderToPicture(width, height)
                val bitmap = android.graphics.Bitmap.createBitmap(width, height, android.graphics.Bitmap.Config.ARGB_8888)
                android.graphics.Canvas(bitmap).apply {
                    drawPicture(picture, android.graphics.Rect(0, 0, width, height))
                }
                bitmap
            }.onSuccess(view::setImageBitmap).onFailure { error ->
                Harbour.hlog(error.toString())
                view.setImageDrawable(null)
            }
            return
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
