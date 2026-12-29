# HDroidGUI API reference

## Credits

The original [HDroidGUI reference](https://www.kresin.ru/hdroiddoc.html) was written by Alexander Kresin. The original diagrams and illustrations remain on his site. This reference describes the current fork.

## Getting started

Include `hdroidgui.ch` in Harbour source. Build the [complete demo](../demo/src/main/harbour/main.prg) with `./gradlew :demo:assembleCompletaDebug`. See the [installation manual](manual.md) for SDK and NDK setup.

## Android examples

The following captures show the complete demo on an Android tablet.

![Controls in the complete demo](images/controls.png)

![Current About tab with Harbour and Android details](images/about.png)

![Editable DBF Browse](images/browse-dbf.png)

![Price cell editor](images/browse-edit.png)

## Common tasks

### Window and layout

```harbour
#include "hdroidgui.ch"

FUNCTION HDroidMain( lFirst )
   LOCAL oWin, oLayout, oText, oButton
   HB_SYMBOL_UNUSED( lFirst )
   INIT WINDOW oWin TITLE "Example"
   BEGIN LAYOUT oLayout
      TEXTVIEW oText TEXT "Ready"
      BUTTON oButton TEXT "Run" ON CLICK {|| oText:SetText( "Done" ) }
   END LAYOUT oLayout
   ACTIVATE WINDOW oWin
   RETURN oWin
```

### Bound input

```harbour
LOCAL cName := "", oName
GET oName VAR cName PICTURE "@!" ;
   VALID {|cValue| !Empty( cValue ) }
```

### Search and level

```harbour
SEARCHVIEW oSearch HINT "Search" ;
   ON CHANGE {|o, cText| oStatus:SetText( cText ) } ;
   ON SUBMIT {|o, cText| oStatus:SetText( cText ) }
LEVELBAR oLevel MIN 0 MAX 100 VALUE 25 WARNING 70 CRITICAL 90
oLevel:SetValue( 85 )
```

### Images and data

```harbour
IMAGEVIEW oImage URI "levels.svg" SIZE 240,120
oImage:SetImage( "other.svg" )
```

Relative image paths refer to private application storage. Use `hd_cpFromAsset()` to copy an asset first. SVG input is limited to 2 MiB and rendered at up to 1024 pixels per side. See [control examples](controles-hdroidgui.md) for browse, DBF, editing, tabs, navigation and styles.

## Media playback

The native player supports local files, content URIs and HTTPS sources.
Time values are in milliseconds. Playback pauses when the activity stops.

```harbour
MEDIAPLAYER oMedia SOURCE "clip.mp4" SIZE -1,240 CONTROLS .T. ;
   ON END {|o| oStatus:SetText( "Finished" ) } ;
   ON ERROR {|o, nWhat, nExtra| oStatus:SetText( "Playback error" ) }
oMedia:Play()
oMedia:Pause()
oMedia:Seek( 1500 )
oMedia:Stop()
```

See the [control reference](controles-hdroidgui.md) and the demo's Mídia tab.

## WEBVIEW

Creates an Android WebView as an `HDWebView` object.

```harbour
WEBVIEW oWeb TEXT "https://example.org" SIZE -1,360 ;
   BACKCOLOR "#FFFFFF" ZOOMTOOL
```

| Parameter | Meaning |
| --- | --- |
| `oWeb` | Receives the `HDWebView` object. |
| `TEXT` | Initial HTTP or HTTPS URL. Other values do not load a page. |
| `SIZE` | Width and height in dp. Layout sizing rules apply. |
| `BACKCOLOR` | Background color, as a Harbour color number or a color string. |
| `ZOOMTOOL` | Enables built-in zoom support. Android's on-screen zoom buttons are hidden. |
| `JSCRIPT` | Enables JavaScript. Disabled by default. Enable only for trusted pages. |

File and content access are disabled in the WebView. HTTP access is subject
to the application's Android network security policy. Prefer HTTPS.

`HDWebView` inherits the visibility and sizing methods of `HDWidget`.
Use `Navigate( cUrl )` to load an HTTP or HTTPS URL after activation.

```harbour
WEBVIEW oWeb SIZE -1,360 ZOOMTOOL
BUTTON oOpen TEXT "Open" ON CLICK {|| oWeb:Navigate( "https://example.org" ) }
```

To enable JavaScript for a trusted application page

```harbour
WEBVIEW oAppWeb TEXT "https://app.example.org" SIZE -1,360 JSCRIPT
```

Replace the example URL with your application's trusted HTTPS address.

The demo includes a WebView tab. Inherited `SetText()` does not navigate
the WebView.

### Delivery route example

The WebView demo opens a Google Maps directions URL between two public
locations. Maps URLs do not require an API key. The page may require
JavaScript and network access. Google Maps may redirect to its app or browser
depending on the device and service behavior.

```harbour
LOCAL cRoute := "https://www.google.com/maps/dir/?api=1&" + ;
   "origin=Pra%C3%A7a+da+S%C3%A9%2C+S%C3%A3o+Paulo&" + ;
   "destination=Mercado+Municipal+de+S%C3%A3o+Paulo&travelmode=driving"
WEBVIEW oMap SIZE -1,360 JSCRIPT ZOOMTOOL
BUTTON oRoute TEXT "Delivery route" ON CLICK {|| oMap:Navigate( cRoute ) }
```

For live courier tracking, collect location with the courier's permission
in a separate mobile application, send updates to your backend and display
authorized positions on a map. Google Maps Platform APIs can provide map
rendering and route calculations under their own credentials and billing
requirements. The demo shows directions and does not collect location.

## Command syntax

The patterns below come from the current preprocessor headers. Optional clauses appear in square brackets. See the linked header for the expansion and compatibility forms.

### [hdroidgui.ch](../src/include/hdroidgui.ch)

```text
#xcommand INIT WINDOW <oAct>
             [TITLE <cTitle>   ]
             [ ON INIT <bInit> ]
             [ ON EXIT <bExit> ]

#xcommand ACTIVATE WINDOW <oAct>

#xcommand ACTIVITY <oAct>
             [TITLE <cTitle>   ]
             [ ON INIT <bInit> ]
             [ ON EXIT <bExit> ]

#xcommand ACTIVATE ACTIVITY <oAct>

#xcommand INIT DIALOG <oDlg> [TITLE <cTitle>]
             [ ON INIT <bInit> ]
             [ ON EXIT <bExit> ]

#xcommand ACTIVATE DIALOG <oDlg>

#xcommand MENU [ ID <nId> ] [ TITLE <cTitle> ]

#xcommand ENDMENU

#xcommand MENUITEM <title> [ ID <nId> ]
            ACTION <act>

#xcommand PREPARE FONT <oFont>
             [ FACE <face> ]
             [ STYLE <style> ]
             [ HEIGHT <height> ]

#xcommand INIT FONT <oFont>
             [ FACE <face> ]
             [ STYLE <style> ]
             [ HEIGHT <height> ]

#xcommand BEGIN LAYOUT <oLay>
             [<lHorz: HORIZONTAL>]
             [ SIZE <width>, <height> ]
             [ BACKCOLOR <bcolor> ]
             [ FONT <oFont> ]

#xcommand END LAYOUT <oLay>

#xcommand BEGIN PANEL <oPanel>
             [ CAPTION <cTitle> ]
             [<lHorz: HORIZONTAL>]
             [ SIZE <width>, <height> ]
             [ BACKCOLOR <bcolor> ]
             [ TEXTCOLOR <tcolor> ]
             [ FONT <oFont> ]
             [ BORDERCOLOR <border> ]
             [<lNoBorder: NOBORDER>]
             [ HSTYLE <oStyle> ]

#xcommand END PANEL <oPanel>

#xcommand BEGIN LEFT PANEL <oPanel> WIDTH <width>
             [ CAPTION <cTitle> ]
             [ BACKCOLOR <bcolor> ]
             [ BORDERCOLOR <border> ]
             [<lCollapsed: COLLAPSED>]

#xcommand END LEFT PANEL <oPanel>

#xcommand BEGIN DRAWER <oDrawer> WIDTH <width> [ CAPTION <cTitle> ]

#xcommand END DRAWER <oDrawer>

#xcommand TEXTVIEW <oText>
             [ TEXT <cText> ]
             [ SIZE <width>, <height> ]
             [ TEXTCOLOR <tcolor> ]
             [ BACKCOLOR <bcolor> ]
             [ FONT <oFont> ]
             [<lVScroll: VSCROLL>]
             [<lHScroll: HSCROLL>]

#xcommand BUTTON <oBtn>
             [ TEXT <cText> ]
             [ SIZE <width>, <height> ]
             [ TEXTCOLOR <tcolor> ]
             [ BACKCOLOR <bcolor> ]
             [ FONT <oFont> ]
             [ ON CLICK <bClick> ]

#xcommand EDITBOX <oEdit>
             [ TEXT <cText> ]
             [ HINT <cHint> ]
             [ INPUTTYPE <cInputType> ]
             [<lPass: PASSWORD>]
             [<lReveal: REVEAL>]
             [ SIZE <width>, <height> ]
             [ TEXTCOLOR <tcolor> ]
             [ BACKCOLOR <bcolor> ]
             [ FONT <oFont> ]
             [ ON KEYDOWN <bKeyDown>]

#xcommand CHECKBOX <oChe>
             [ TEXT <cText> ]
             [ SIZE <width>, <height> ]
             [ TEXTCOLOR <tcolor> ]
             [ BACKCOLOR <bcolor> ]
             [ FONT <oFont> ]
             [ INIT <lInit> ]

#xcommand WEBVIEW <oWeb>
             [ TEXT <cText> ]
             [ SIZE <width>, <height> ]
             [ BACKCOLOR <bcolor> ]
             [<lZoom: ZOOMTOOL>]
             [<lJS: JSCRIPT>]

#xcommand IMAGEVIEW <oImg>
             [ URI  <cUri> ]
             [ SIZE <width>, <height> ]
             [ BACKCOLOR <bcolor> ]

#xcommand BROWSE <oBrw>
             [ SIZE <width>, <height> ]
             [ TEXTCOLOR <tcolor> ]
             [ BACKCOLOR <bcolor> ]
             [ FONT <oFont> ]
             [<lHScroll: HSCROLL>]
             [ ON CLICK <bClick> ]

#xcommand BROWSE <oBrw> ARRAY <aArr>
             [ SIZE <width>, <height> ]
             [ TEXTCOLOR <tcolor> ]
             [ BACKCOLOR <bcolor> ]
             [ FONT <oFont> ]
             [<lHScroll: HSCROLL>]
             [ ON CLICK <bClick> ]

#xcommand BROWSE <oBrw> DBF <cAlias>
             [ FILTER <xFilter> ]
             [ SIZE <width>, <height> ]
             [ TEXTCOLOR <tcolor> ]
             [ BACKCOLOR <bcolor> ]
             [ FONT <oFont> ]
             [<lHScroll: HSCROLL>]
             [ ON CLICK <bClick> ]

#xcommand @ <x>,<y> BROWSE <oBrw> DATABASE
             [ OF <oWnd> ] [ SIZE <width>,<height> ] [ FONT <oFont> ]
             [ STYLE <nStyle> ] [ ON POSCHANGE <bPos> ] [ ON RIGHTCLICK <bRight> ]

#xcommand ADD COLUMN <block> TO <oBrw>
             [ HEADER <cHeader> ]
             [ TYPE <cType> ]
             [ LENGTH <nLen> ]
             [ DEC <nDec> ]
             [ <lEdit: EDITABLE> ]
             [ JUSTIFY HEAD <nJusHead> ]
             [ JUSTIFY LINE <nJusLine> ]
             [ PICTURE <cPict> ]
             [ VALID <bValid> ]
             [ ON KEYDOWN <bKeyDown> ]
             [ WHEN <bWhen> ]
             [ ITEMS <aItem> ]
             [ COLORBLOCK <bClrBlck> ]
             [ BHEADCLICK <bHeadClick> ]

#xcommand INSERT COLUMN <block> TO <oBrw>
   [ HEADER <header> ] [ TYPE <type> ] [ LENGTH <len> ] [ DEC <dec> ] [<edit: EDITABLE>]
   [ JUSTIFY HEAD <head> ] [ JUSTIFY LINE <line> ] [ PICTURE <pic> ]
   [ VALID <valid> ] [ ON KEYDOWN <key> ] [ WHEN <when> ] [ ITEMS <items> ]
   [ BITMAP <bitmap> ] [ COLORBLOCK <colors> ] INTO <pos>

#xcommand @ <x>,<y> BROWSE <oBrw> ARRAY [ SIZE <w>,<h> ] [ FONT <font> ]
   [ ON CLICK <click> ] [ ON RIGHTCLICK <right> ] [ ON POSCHANGE <pos> ]

#xcommand SET TIMER <oTimer>
             VALUE <value> ACTION <bAction>

#xcommand INIT NOTIFICATION <oNotify> TITLE <cTitle>
             [ TEXT <cText> ]
             [ SUBTEXT <cSubText> ]
             [<lLight: LIGHT>]
             [<lSound: SOUND>]
             [<lVibr:  VIBRATION>]

#xcommand SET <oWidget> MARGINS [ LEFT <ml>] [ TOP <mt>] [ RIGHT <mr>]  [ BOTTOM <mb>]

#xcommand SET <oWidget> PADDING [ LEFT <pl>] [ TOP <pt>] [ RIGHT <pr>]  [ BOTTOM <pb>]

#xcommand  INIT STYLE <ostyle>
                [COLORS <colors,...>]
                [ORIENT <norient>]
                [CORNERS <corners,...>]
                [TEXTCOLOR <tcolor>]

```

### [hdcontrols.ch](../src/include/hdcontrols.ch)

```text
#xcommand CHART <o> TYPE <nType> DATA <aData> [ TITLE <cTitle> ] [ SIZE <w>,<h> ]
   [ COLORS <aColors> ]

#xcommand SPLITTER <o> [ SIZE <w>,<h> ] [ <horizontal: HORIZONTAL> ] [ MIN <nMin> ] [ ON END <b> ]

#xcommand CHECKLIST <o> ITEMS <a> [ SIZE <w>,<h> ] [ ON CHANGE <b> ]

#xcommand LISTBOX <o> ITEMS <a> [ SIZE <w>,<h> ] [ ON CHANGE <b> ]

#xcommand @ <x>,<y> CHECKLIST [<oList>] ITEMS <a> [ SIZE <w>,<h> ] [ ON CHANGE <b> ]

#xcommand @ <x>,<y> LISTBOX [<oList>] ITEMS <a> [ SIZE <w>,<h> ] [ ON CHANGE <b> ]

#xcommand GRIDLIST <o> ITEMS <a> [ SIZE <w>,<h> ] [ COLUMNS <nCols> ]
   [ TILE <nTileW>,<nTileH> ] [ ON CHANGE <b> ]

#xcommand COMBOBOX <o> ITEMS <a> [ VALUE <v> ] [<dialog: DIALOG>] [ ON CHANGE <b> ]

#xcommand RADIOGROUP <o> ITEMS <a> [ VALUE <v> ] [ ON CHANGE <b> ]

#xcommand SWITCH <o> [ TEXT <t> ] [ VALUE <v> ] [ ON CHANGE <b> ]

#xcommand SLIDER <o> [ MAX <m> ] [ VALUE <v> ] [ ON CHANGE <b> ]

#xcommand PROGRESSBAR <o> [ MAX <m> ] [ VALUE <v> ]

#xcommand LEVELBAR <o> [ MIN <min> ] [ MAX <max> ] [ VALUE <v> ] [ WARNING <warn> ] [ CRITICAL <crit> ]
   [ NORMALCOLOR <normalcolor> ] [ WARNINGCOLOR <warncolor> ] [ CRITICALCOLOR <critcolor> ]

#xcommand SEARCHVIEW <o> [ HINT <hint> ] [ ON CHANGE <change> ] [ ON SUBMIT <submit> ]

#xcommand DATEPICKER <o> [ TEXT <t> ] [ VALUE <v> ] [ ON CHANGE <b> ]

#xcommand TIMEPICKER <o> [ TEXT <t> ] [ VALUE <v> ] [ ON CHANGE <b> ]

#xcommand EDITABLELABEL <o> VAR <vari> [ SIZE <w>,<h> ] [ WHEN <when> ] [ VALID <valid> ]

#xcommand GET CHECKBOX <o> VAR <vari> [ TEXT <t> ] [ WHEN <w> ] [ VALID <v> ]

#xcommand GET COMBOBOX <o> VAR <vari> ITEMS <a> [ WHEN <w> ] [ VALID <v> ]

#xcommand GET RADIOGROUP <o> VAR <vari> ITEMS <a> [ WHEN <w> ] [ VALID <v> ]

#xcommand @ <x>,<y> SAY [<oSay> CAPTION] <caption> [ SIZE <w>,<h> ]
   [ COLOR <color> ] [ BACKCOLOR <back> ] [<transp: TRANSPARENT>] [ FONT <font> ]

#xcommand @ <x>,<y> BUTTON [<oBut> CAPTION] [<caption>] [ SIZE <w>,<h> ]
   [ COLOR <color> ] [ BACKCOLOR <back> ] [ ON CLICK <click> ] [ FONT <font> ]

#xcommand @ <x>,<y> EDITBOX [<oEdit> CAPTION] <caption> [ SIZE <w>,<h> ]
   [ COLOR <color> ] [ BACKCOLOR <back> ] [ PICTURE <pic> ]
   [ ON KEYDOWN <key> ] [ ON CHANGE <change> ] [<pass: PASSWORD>] [ FONT <font> ]

#xcommand @ <x>,<y> CHECKBOX [<oCheck> CAPTION] <caption> [ INIT <init> ]
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ]
   [ ON CLICK <click> ] [ FONT <font> ]

#xcommand @ <x>,<y> GET [<oGet> VAR] <vari> [ SIZE <w>,<h> ]
   [ COLOR <color> ] [ BACKCOLOR <back> ] [ PICTURE <pic> ] [ WHEN <when> ] [ VALID <valid> ]
   [ ON KEYDOWN <key> ] [ ON CHANGE <change> ] [<pass: PASSWORD>] [ MAXLENGTH <maxlen> ] [ FONT <font> ]

#xcommand @ <x>,<y> GET CHECKBOX [<oCheck> VAR] <vari> CAPTION <caption>
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ] [ TRANSPARENT ]
   [ VALID <valid> ] [ ON CLICK <click> ] [ WHEN <when> ]

#xcommand @ <x>,<y> GET COMBOBOX [<oCombo> VAR] <vari> ITEMS <items>
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ]
   [ ON CHANGE <change> ] [ WHEN <when> ] [ VALID <valid> ]

#xcommand @ <x>,<y> GET DATEPICKER [<oDate> VAR] <vari>
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ]
   [ WHEN <when> ] [ VALID <valid> ] [ ON CHANGE <change> ] [ FONT <font> ]

#xcommand @ <x>,<y> TREE [<oTree>] [ SIZE <w>,<h> ] [ FONT <font> ]
   [ COLOR <color> ] [ BACKCOLOR <back> ]

#xcommand @ <x>,<y> TAB [<oTab> ITEMS] <items> [ SIZE <w>,<h> ]
   [ FONT <font> ] [ COLOR <color> ] [ BACKCOLOR <back> ] [ ON CHANGE <change> ]

#xcommand BEGIN PAGE <caption> OF <oTab>

#xcommand END PAGE OF <oTab>

#xcommand @ <x>,<y> OWNERBUTTON [<oBtn>] [ SIZE <w>,<h> ] [ BACKCOLOR <back> ]
   [ ON CLICK <click> ] [ HSTYLES <styles,...> ] [<flat: FLAT>] [<disabled: DISABLED>]
   [ TEXT <caption> ] [ BITMAP <bitmap> ] [ TOOLTIP <tip> ]

#xcommand @ <x>,<y> COMBOBOX [<oCombo> ITEMS] <items> [ INIT <init> ]
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ] [ ON CHANGE <change> ] [ FONT <font> ]

#xcommand @ <x>,<y> TRACKBAR [<oTrack>] [ SIZE <w>,<h> ] [ RANGE <low>,<high> ]
   [ INIT <init> ] [ ON CHANGE <change> ]

#xcommand @ <x>,<y> UPDOWN [<oUp> INIT] <init> RANGE <low>,<high> [ SIZE <w>,<h> ]

#xcommand @ <x>,<y> DATEPICKER [<oDate>] [ SIZE <w>,<h> ] [ COLOR <color> ]
   [ BACKCOLOR <back> ] [ INIT <date> ] [ ON CHANGE <change> ] [ FONT <font> ]

#xcommand @ <x>,<y> DATESELECT [<oDate>] [ SIZE <w>,<h> ] [ COLOR <color> ]
   [ BACKCOLOR <back> ] [ FONT <font> ] [ INIT <date> ] [ ON CHANGE <change> ]

#xcommand @ <x>,<y> PROGRESSBAR [<oProgress>] [ SIZE <w>,<h> ] [ RANGE <low>,<high> ] [ INIT <init> ] [ BARWIDTH <barwidth> ] [ QUANTITY <quantity> ]

#xcommand @ <x>,<y> GET RADIOGROUP [<oGroup> VAR] <vari> [ CAPTION <caption> ] [ SIZE <w>,<h> ]

#xcommand @ <x>,<y> RADIOBUTTON [<oRadio> CAPTION] <caption> [ SIZE <w>,<h> ] [ ON CLICK <click> ]

#xcommand END RADIOGROUP [ SELECTED <selected> ]

#xcommand @ <x>,<y> GET UPDOWN [<oUpd> VAR] <vari> RANGE <lo>,<hi>
   [ SIZE <w>,<h> ] [ WHEN <bWhen> ] [ VALID <bValid> ]

#xcommand @ <x>,<y> GET DATESELECT [<oDate> VAR] <vari>
   [ SIZE <w>,<h> ] [ WHEN <bWhen> ] [ VALID <bValid> ]

#xcommand GET STEP <o> VAR <vari> [ STEP <nStep> ] [ MIN <nMin> ] [ MAX <nMax> ]
   [ PICTURE <cPicture> ] [ WHEN <bWhen> ] [ VALID <bValid> ]

#xcommand BEGIN GROUPBOX <o> CAPTION <cTitle> [ SIZE <w>, <h> ]

#xcommand END GROUPBOX <o>

#xcommand BEGIN TABS <o> ITEMS <a> [ VALUE <v> ] [ <drag: DRAGGABLE> ] [ <hide: HIDE TABS> ]
   [ ON CHANGE <b> ] [ ON REORDER <r> ]

#xcommand END TABS <o>

#xcommand BEGIN SCROLL <o>

#xcommand BEGIN SCROLL <o> HORIZONTAL

#xcommand BEGIN SCROLL <o> BOTH

#xcommand END SCROLL <o>

#xcommand GET <o> VAR <vari> [ HINT <cHint> ] [ SIZE <nWidth>, <nHeight> ]
   [ PICTURE <cPicture> ] [ WHEN <bWhen> ] [ VALID <bValid> ]
   [ <lPassword: PASSWORD> ] [ INPUTTYPE <cInputType> ]

#xcommand TREEVIEW <o> [ SIZE <w>, <h> ]

#xcommand INSERT NODE <o> CAPTION <c> TO <parent> [ ON CLICK <b> ]

#xcommand INSERT NODE <c> TO <parent> [ ON CLICK <b> ]

#xcommand OWNERBUTTON <o> [ TEXT <t> ] [ ICON <i> ] [ TOOLTIP <tip> ]
   [ SIZE <w>, <h> ] [ ENABLED <e> ] [ HSTYLES <normal>, <pressed>, <focused> ]
   [ ON CLICK <b> ]

#xcommand BEGIN TOOLBAR <o> [ SIZE <w>, <h> ]

#xcommand END TOOLBAR <o>

```

## Classes and methods

The index lists methods declared by each class. Inherited methods are available through the parent class. Follow the source link for behavior, defaults and return values.

### HDFont

Source [drawwidg.prg:9](../src/prg/drawwidg.prg#L9) · Inherits `HDGUIObject`

- `New( typeface, style, height )`
- `Release()`

### HDStyle

Source [drawwidg.prg:65](../src/prg/drawwidg.prg#L65) · Inherits `HDGUIObject`

- `New( aColors, nOrient, aCorners, tColor )`
- `toString( nId )`

### HDGUIObject

Source [hdactiv.prg:11](../src/prg/hdactiv.prg#L11)


### HDWindow

Source [hdactiv.prg:19](../src/prg/hdactiv.prg#L19) · Inherits `HDGUIObject`

- `New( cTitle, bInit, bExit )`
- `Init()`
- `Close( cId )`
- `FindByName( cName )`

### HDActivity

Source [hdactiv.prg:105](../src/prg/hdactiv.prg#L105) · Inherits `HDWindow`

- `New( cTitle, bInit, bExit )`
- `Activate()`
- `AddMenu( nId, cTitle )`
- `EndMenu()`
- `AddMenuItem( cTitle, nId, bAction )`
- `ToArray()`

### HDDialog

Source [hdactiv.prg:227](../src/prg/hdactiv.prg#L227) · Inherits `HDWindow`

- `New( cTitle, bInit, bExit )`
- `Activate()`
- `onBtnClick( cName )`
- `ToArray()`

### HDTimer

Source [hdactiv.prg:294](../src/prg/hdactiv.prg#L294) · Inherits `HDGUIObject`

- `New( value, bAction )`
- `TimerFunc( id )`
- `End()`

### HDNotify

Source [hdactiv.prg:346](../src/prg/hdactiv.prg#L346) · Inherits `HDGUIObject`

- `New( lLight, lSound, lVibr, cTitle, cText, cSubtext )`
- `Run()`

### HDColumn

Source [hdbrowse.prg:8](../src/prg/hdbrowse.prg#L8) · Inherits `HDGUIObject`

- `New( block, nWidth, cHeader, cFooter, nAlign, nHeadAlign )`

### HColumn

Source [hdbrowse.prg:35](../src/prg/hdbrowse.prg#L35) · Inherits `HDColumn`

- `New( cHeading, bValue, cType, nLength, nDec, lEditable, nHead, nLine, `

### HDBrowse

The DBF and array variants share column definitions and navigation.
Set `EDITABLE` on a column with a writable value block such as
`FieldBlock( "PRECO" )` for a DBF. Tap a cell to edit it. DBF writes
acquire and release the record lock when needed. See
[Browse examples](controles-hdroidgui.md#colunas-e-edição-com-sintaxe-hwgui)
for alignment, validation, pictures and search.

Source [hdbrowse.prg:57](../src/prg/hdbrowse.prg#L57) · Inherits `HDWidget`

- `EnableSearch( nColumn, bSearch, cHint )`
- `Search( cText )`
- `CellStyles( nRow, lSelected )`
- `EditInfo( nRow, nCol )`
- `EditValue( nRow, nCol, cText )`
- `EditValueCore( nRow, nCol, cText )`
- `EditValueLocked( nRow, nCol, cText )`
- `New( cName, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick )`
- `AddColumn( oColumn )`
- `InsColumn( oColumn, nPos )`
- `GoTo( nRow )`
- `Navigate( cAction, nVisible, nFrom )`
- `SetColumn( nCol )`
- `RowCount()`
- `CalcRow()`
- `GetRow( nRow )`
- `Refresh()`
- `ToArray( arr )`

### HDBrwArray

Source [hdbrowse.prg:541](../src/prg/hdbrowse.prg#L541) · Inherits `HDBrowse`

- `New( cName, aArray, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick )`
- `RowCount()`

### HDBrwDbf

Source [hdbrowse.prg:562](../src/prg/hdbrowse.prg#L562) · Inherits `HDBrowse`

- `New( cName, cAlias, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick, xFilter )`
- `RowCount()`
- `GoTo( nRow )`
- `GetRow( nRow )`
- `Rebuild( xFilter )`
- `Refresh()`
- `RefreshRow( nRow )`
- `Search( cText )`
- `CellStyles( nRow, lSelected )`
- `EditInfo( nRow, nCol )`
- `EditValue( nRow, nCol, cText )`
- `ToArray( arr )`

### HBrowse

Source [hdbrowse.prg:769](../src/prg/hdbrowse.prg#L769) · Inherits `HDBrwDbf`

- `New( cName, xSource, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick )`
- `Attach( xSource )`
- `Edit( nRow, nCol, cText )`
- `EditValue( nRow, nCol, cText )`
- `Refresh()`
- `ToArray( arr )`

### HChart

Source [hdchart.prg:3](../src/prg/hdchart.prg#L3) · Inherits `HDWidget`

- `New( cName, nType, aData, cTitle, nWidth, nHeight, aColors, lShowGrid, lShowValue )`
- `SetData( aData )`
- `SetColors( aColors )`
- `SetType( nType )`
- `SetTitle( cTitle )`
- `Config()`
- `Refresh()`
- `ToArray( arr )`

### HSplitter

Source [hdchart.prg:64](../src/prg/hdchart.prg#L64) · Inherits `HDWidget`

- `New( cName, nWidth, nHeight, lVertical, nMinimum, bEndDrag )`
- `ToArray( arr )`

### HDControl

Source [hdcontrols.prg:3](../src/prg/hdcontrols.prg#L3) · Inherits `HDWidget`

- `New( cKind, cName, cText, aOptions, xValue, bChange, nMaximum, lHorizontal, lDraggable, bReorder )`
- `Begin()`
- `End()`
- `FindByName( cName )`
- `GetValue()`
- `SetValue( xValue )`
- `ToArray( arr )`

### HLevelBar

Source [hdcontrols.prg:180](../src/prg/hdcontrols.prg#L180) · Inherits `HDControl`

- `New( cName, nValue, nMinimum, nMaximum, nWarning, nCritical, cNormalColor, cWarningColor, cCriticalColor )`
- `ToArray( arr )`

### HSearchView

Source [hdcontrols.prg:208](../src/prg/hdcontrols.prg#L208) · Inherits `HDControl`

- `New( cName, cHint, bChange, bSubmit, nWidth, nHeight )`
- `GetValue()`
- `SetValue( cValue )`

### HDBoundEdit

Source [hdget.prg:3](../src/prg/hdget.prg#L3) · Inherits `HDEdit`

- `New( cName, bSetGet, cPicture, bWhen, bValid, cHint, nWidth, nHeight, lPassword, cInputType )`
- `FormatValue( xValue )`
- `EditText( xValue )`
- `ParseValue( cText, xValue )`
- `Refresh()`
- `ToArray( arr )`

### HDBoundStep

Source [hdget.prg:17](../src/prg/hdget.prg#L17) · Inherits `HDBoundEdit`

- `New( cName, bSetGet, cPicture, bWhen, bValid, nStep, nMin, nMax, nWidth, nHeight )`
- `ToArray( arr )`

### HDBoundCheck

Source [hdget.prg:42](../src/prg/hdget.prg#L42) · Inherits `HDCheckBox`

- `New( cName, bSetGet, cText, bWhen, bValid )`
- `GetValue()`
- `Value( lValue ) SETGET`
- `Refresh()`
- `CommitChange( lValue )`

### HDBoundSelect

Source [hdget.prg:54](../src/prg/hdget.prg#L54) · Inherits `HDControl`

- `New( cKind, cName, bSetGet, aOptions, bWhen, bValid )`
- `SetValue( xValue )`
- `Refresh()`
- `CommitChange( xValue )`

### HDCompatRadioOption

Source [hdget.prg:476](../src/prg/hdget.prg#L476)


### HEditableLabel

Source [hdget.prg:539](../src/prg/hdget.prg#L539) · Inherits `HDBoundEdit`

- `New( cName, bSetGet, bWhen, bValid, nWidth, nHeight )`
- `ToArray( arr )`

### HDItemList

Source [hdlists.prg:5](../src/prg/hdlists.prg#L5) · Inherits `HDControl`

- `New( cKind, cName, aEntries, nWidth, nHeight, bChange )`
- `SetItems( aItems )`
- `AddItem( cLabel, xValue )`
- `DeleteItem( nIndex )`
- `Clear()`
- `GetCount()`
- `SyncSelection()`
- `SendItems()`
- `ToArray( arr )`

### HCheckList

Source [hdlists.prg:103](../src/prg/hdlists.prg#L103) · Inherits `HDItemList`

- `New( cName, aItems, nWidth, nHeight, bChange )`
- `AddItem( cLabel, lChecked, xValue )`
- `IsChecked( nIndex )`
- `SetChecked( nIndex, lChecked )`
- `GetChecked()`
- `GetCheckedItems()`
- `GetCheckedValues()`
- `GetValue()`

### HListBox

Source [hdlists.prg:160](../src/prg/hdlists.prg#L160) · Inherits `HDItemList`

- `New( cName, aItems, nWidth, nHeight, bChange )`
- `SetItem( nIndex )`
- `GetValue()`
- `SetValue( nIndex )`
- `AddItems( aItems )`

### HGridList

Source [hdlists.prg:200](../src/prg/hdlists.prg#L200) · Inherits `HListBox`

- `New( cName, aItems, nWidth, nHeight, bChange, nColumns, nTileWidth, nTileHeight )`
- `ToArray( arr )`

### HComboBox

Source [hdlists.prg:224](../src/prg/hdlists.prg#L224) · Inherits `HListBox`

- `New( cName, aItems, nWidth, nHeight, bChange, nValue, lDialog )`
- `SendItems()`
- `ToArray( arr )`

### HDOwnerButton

Source [hdownerbutton.prg:3](../src/prg/hdownerbutton.prg#L3) · Inherits `HDWidget`

- `New( cName, cText, cIcon, cTip, nWidth, nHeight, lEnabled, bClick, oNormal, oPressed, oFocused )`
- `SetEnabled( lEnabled )`
- `ToArray( arr )`

### HDToolBar

Source [hdownerbutton.prg:45](../src/prg/hdownerbutton.prg#L45) · Inherits `HDControl`

- `New( cName, nWidth, nHeight )`

### HTab

Source [hdtabs.prg:3](../src/prg/hdtabs.prg#L3) · Inherits `HDControl`

- `New( cName, aTabs, xValue, bChange, lDraggable, bReorder, lTabsVisible )`
- `ToArray( arr )`
- `SetTabsVisible( lVisible )`
- `NextPage()`
- `PreviousPage()`
- `StepPage( nStep )`
- `SetDraggable( lEnable, bReorder )`
- `MovePage( nFrom, nTo, lNative )`
- `SetTab( nPage )`
- `GoPage( nPage )`
- `GetActivePage( nFirst, nEnd )`
- `Page( nPage )`
- `DeletePage( nPage )`
- `SetTabDisabled( nPage, lDisable )`

### HTabPage

Source [hdtabs.prg:165](../src/prg/hdtabs.prg#L165)

- `New( oTab, nTab )`
- `Disable()`
- `Enable()`
- `IsDisabled()`

### HDTree

Source [hdtree.prg:3](../src/prg/hdtree.prg#L3) · Inherits `HDWidget`

- `New( cName, nWidth, nHeight )`
- `AddNode( cCaption, bClick )`
- `SelectNode( nId )`
- `GetSelected()`
- `Select( oNode )`
- `Expand( oNode, lExpand )`
- `Clean()`
- `Refresh()`
- `DeleteNode( oNode )`
- `VisibleNodes()`
- `ToArray( arr )`

### HDTreeNode

Source [hdtree.prg:145](../src/prg/hdtree.prg#L145)

- `New( oTree, nParent, cCaption, bClick )`
- `AddNode( cCaption, bClick )`
- `Delete()`
- `GetText()`
- `SetText( cCaption )`
- `getNodeIndex()`
- `PrevNode()`
- `NextNode()`

### HTree

Source [hdtree.prg:211](../src/prg/hdtree.prg#L211) · Inherits `HDTree`


### HTreeNode

Source [hdtree.prg:214](../src/prg/hdtree.prg#L214) · Inherits `HDTreeNode`


### HDWidget

Source [hdwidget.prg:8](../src/prg/hdwidget.prg#L8) · Inherits `HDGUIObject`

- `New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont )`
- `getText()`
- `setText( cText )`
- `getSize()`
- `setSize( nWidth, nHeight )`
- `SetVisible( lVisible, nDuration )`
- `Show( nDuration )`
- `Hide( nDuration )`
- `ToArray( arr )`

### HDLayout

Source [hdwidget.prg:176](../src/prg/hdwidget.prg#L176) · Inherits `HDWidget`

- `New( cName, lHorz, nWidth, nHeight, bcolor, oFont )`
- `FindByName( cName )`
- `ToArray( arr )`

### HDPanel

Source [hdwidget.prg:238](../src/prg/hdwidget.prg#L238) · Inherits `HDLayout`

- `New( cName, cTitle, lHorz, nWidth, nHeight, bColor, tColor, oFont, xBorderColor, lNoBorder, oStyle )`
- `ToArray( arr )`

### HDLeftPanel

Source [hdwidget.prg:265](../src/prg/hdwidget.prg#L265) · Inherits `HDPanel`

- `New( cName, cTitle, lHorz, nWidth, nHeight, bColor, tColor, oFont, xBorderColor, lNoBorder, lCollapsed )`
- `ToArray( arr )`
- `SetCollapsed( lCollapsed )`
- `ToggleCollapse()`
- `SetAutoCollapse( lEnabled )`

### HDDrawer

Source [hdwidget.prg:316](../src/prg/hdwidget.prg#L316) · Inherits `HDLayout`

- `New( cName, cTitle, nWidth )`
- `ToArray( arr )`
- `SetOpen( lOpen )`
- `Open()`
- `Close()`
- `Toggle()`
- `NativeClosed()`
- `Navigate( oTabs, nPage )`

### HDTextView

Source [hdwidget.prg:379](../src/prg/hdwidget.prg#L379) · Inherits `HDWidget`

- `New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, lVScroll, lHScroll )`
- `ToArray( arr )`

### HDButton

Source [hdwidget.prg:414](../src/prg/hdwidget.prg#L414) · Inherits `HDWidget`

- `New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, bClick )`
- `ToArray( arr )`

### HDEdit

Source [hdwidget.prg:445](../src/prg/hdwidget.prg#L445) · Inherits `HDWidget`

- `New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, cHint, lPass, bKeyDown, cInputType, lReveal )`
- `GetValue()`
- `getCursorPos( n )`
- `setCursorPos( nPos )`
- `ToArray( arr )`

### HDCheckBox

Source [hdwidget.prg:520](../src/prg/hdwidget.prg#L520) · Inherits `HDWidget`

- `New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, lInit )`
- `Value( lValue ) SETGET`
- `GetValue()`
- `ToArray( arr )`

### HDWebView

Source [hdwidget.prg:573](../src/prg/hdwidget.prg#L573) · Inherits `HDWidget`

- `New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, lZoom, lJS )`
- `Navigate( cUrl )`
- `ToArray( arr )`

### HDImageView

Source [hdwidget.prg:607](../src/prg/hdwidget.prg#L607) · Inherits `HDWidget`

- `New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, cUri )`
- `SetImage( cPath )`
- `ToArray( arr )`


### HMediaPlayer

Source [hdwidget.prg](../src/prg/hdwidget.prg) · Inherits `HDWidget`

- `New( cName, cUri, nWidth, nHeight, lControls, bEnd, bError )`
- `SetSource( cUri )`
- `Play()`, `Pause()`, `Stop()`
- `Seek( nMilliseconds )`, `Position()`, `Duration()`

## Functions

Public helper functions and their signatures are defined in [hdmain.prg](../src/prg/hdmain.prg), [hdform.prg](../src/prg/hdform.prg) and the class source files linked above. The [manual](manual.md) covers database setup and platform-specific behavior.

### Public helper signatures

[hdmain.prg](../src/prg/hdmain.prg)

- [`hd_takePhoto( cDir, cName, block )`](../src/prg/hdmain.prg#L186)
- [`hd_callPhone( cNumber )`](../src/prg/hdmain.prg#L195)
- [`hd_WrLog( cMessage )`](../src/prg/hdmain.prg#L203)
- [`hd_Toast( cMessage )`](../src/prg/hdmain.prg#L206)
- [`hd_cpFromAsset( cFileIn, cFileOut )`](../src/prg/hdmain.prg#L209)
- [`hd_getSysDir( cType )`](../src/prg/hdmain.prg#L212)
- [`hd_RequestLocalNetwork( bResult )`](../src/prg/hdmain.prg#L215)
- [`hd_LockOrient()`](../src/prg/hdmain.prg#L237)
- [`hd_UnLockOrient()`](../src/prg/hdmain.prg#L240)
- [`hd_ColorN2C( nColor )`](../src/prg/hdmain.prg#L243)
- [`hd_Version( n )`](../src/prg/hdmain.prg#L255)
- [`hd_getScreenSize()`](../src/prg/hdmain.prg#L267)
- [`hd_setMargins( oWidget, ml, mt, mr, mb )`](../src/prg/hdmain.prg#L278)
- [`hd_setPadding( oWidget, pl, pt, pr, pb )`](../src/prg/hdmain.prg#L294)
- [`hd_MsgInfo( cMessage, bExit )`](../src/prg/hdmain.prg#L310)
- [`hd_MsgYesNo( cMessage, bExit )`](../src/prg/hdmain.prg#L322)
- [`hd_MsgGet( cMessage, cText, cHint, bExit )`](../src/prg/hdmain.prg#L335)
- [`hd_Progress( symfunc, cTitle, cMess, bNext, aData )`](../src/prg/hdmain.prg#L354)
- [`hd_ThreadClosed( oTimer )`](../src/prg/hdmain.prg#L378)
- [`hd_getCurrWindow()`](../src/prg/hdmain.prg#L384)
- [`hd_HrbLoad( cName )`](../src/prg/hdmain.prg#L389)
- [`hd_Main( cAppType )`](../src/prg/hdmain.prg#L413)
- [`hd_InitWindow( cId )`](../src/prg/hdmain.prg#L449)
- [`hd_CloseAct( cId )`](../src/prg/hdmain.prg#L475)
