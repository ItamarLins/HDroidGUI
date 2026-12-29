#ifndef __HD_CONTROLS_CH
#define __HD_CONTROLS_CH

#ifndef CHART_BAR
#define CHART_BAR  1
#define CHART_LINE 2
#define CHART_PIE  3
#endif

#xcommand MEDIAPLAYER <o> SOURCE <uri> [ SIZE <w>,<h> ] [ CONTROLS <controls> ] ;
   [ ON END <end> ] [ ON ERROR <error> ] ;
   => <o> := HMediaPlayer():New( <(o)>, <uri>, <w>, <h>, <controls>, <end>, <error> )

#xcommand CHART <o> TYPE <nType> DATA <aData> [ TITLE <cTitle> ] [ SIZE <w>,<h> ] ;
   [ COLORS <aColors> ] => <o> := HChart():New( <(o)>, <nType>, <aData>, <cTitle>, <w>, <h>, <aColors> )

#xcommand SPLITTER <o> [ SIZE <w>,<h> ] [ <horizontal: HORIZONTAL> ] [ MIN <nMin> ] [ ON END <b> ] ;
   => <o> := HSplitter():New( <(o)>, <w>, <h>, !<.horizontal.>, <nMin>, <b> )


#xcommand CHECKLIST <o> ITEMS <a> [ SIZE <w>,<h> ] [ ON CHANGE <b> ] ;
   => <o> := HCheckList():New( <(o)>, <a>, <w>, <h>, <b> )

#xcommand LISTBOX <o> ITEMS <a> [ SIZE <w>,<h> ] [ ON CHANGE <b> ] ;
   => <o> := HListBox():New( <(o)>, <a>, <w>, <h>, <b> )

#xcommand @ <x>,<y> CHECKLIST [<oList>] ITEMS <a> [ SIZE <w>,<h> ] [ ON CHANGE <b> ] ;
   => [<oList> :=] HCheckList():New( "", <a>, <w>, <h>, <b> )

#xcommand @ <x>,<y> LISTBOX [<oList>] ITEMS <a> [ SIZE <w>,<h> ] [ ON CHANGE <b> ] ;
   => [<oList> :=] HListBox():New( "", <a>, <w>, <h>, <b> )

#xcommand GRIDLIST <o> ITEMS <a> [ SIZE <w>,<h> ] [ COLUMNS <nCols> ] ;
   [ TILE <nTileW>,<nTileH> ] [ ON CHANGE <b> ] ;
   => <o> := HGridList():New( <(o)>, <a>, <w>, <h>, <b>, <nCols>, <nTileW>, <nTileH> )

#xcommand COMBOBOX <o> ITEMS <a> [ VALUE <v> ] [<dialog: DIALOG>] [ ON CHANGE <b> ] ;
   => <o> := HComboBox():New( <(o)>, <a>, NIL, NIL, <b>, <v>, <.dialog.> )

#xcommand RADIOGROUP <o> ITEMS <a> [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "rad", <(o)>, NIL, <a>, <v>, <b> )

#xcommand SWITCH <o> [ TEXT <t> ] [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "swi", <(o)>, <t>, NIL, <v>, <b> )

#xcommand SLIDER <o> [ MAX <m> ] [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "sld", <(o)>, NIL, NIL, <v>, <b>, <m> )

#xcommand PROGRESSBAR <o> [ MAX <m> ] [ VALUE <v> ] ;
   => <o> := HDControl():New( "prg", <(o)>, NIL, NIL, <v>, NIL, <m> )

#xcommand LEVELBAR <o> [ MIN <min> ] [ MAX <max> ] [ VALUE <v> ] [ WARNING <warn> ] [ CRITICAL <crit> ] ;
   [ NORMALCOLOR <normalcolor> ] [ WARNINGCOLOR <warncolor> ] [ CRITICALCOLOR <critcolor> ] ;
   => <o> := HLevelBar():New( <(o)>, <v>, <min>, <max>, <warn>, <crit>, <normalcolor>, <warncolor>, <critcolor> )

#xcommand SEARCHVIEW <o> [ HINT <hint> ] [ ON CHANGE <change> ] [ ON SUBMIT <submit> ] ;
   => <o> := HSearchView():New( <(o)>, <hint>, <change>, <submit> )

#xcommand DATEPICKER <o> [ TEXT <t> ] [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "dat", <(o)>, <t>, NIL, <v>, <b> )

#xcommand TIMEPICKER <o> [ TEXT <t> ] [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "tim", <(o)>, <t>, NIL, <v>, <b> )

#xcommand EDITABLELABEL <o> VAR <vari> [ SIZE <w>,<h> ] [ WHEN <when> ] [ VALID <valid> ] ;
   => <o> := HEditableLabel():New( <(o)>, ;
      {|v,wr| Iif(v == NIL .AND. !hb_defaultValue(wr,.F.), <vari>, <vari> := v)}, ;
      <when>, <valid>, <w>, <h> )

#xcommand GET CHECKBOX <o> VAR <vari> [ TEXT <t> ] [ WHEN <w> ] [ VALID <v> ] ;
   => <o> := HDBoundCheck():New( <(o)>, {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, <t>, <w>, <v> )

#xcommand GET COMBOBOX <o> VAR <vari> ITEMS <a> [ WHEN <w> ] [ VALID <v> ] ;
   => <o> := HDBoundSelect():New( "cmb", <(o)>, {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, <a>, <w>, <v> )

#xcommand GET RADIOGROUP <o> VAR <vari> ITEMS <a> [ WHEN <w> ] [ VALID <v> ] ;
   => <o> := HDBoundSelect():New( "rad", <(o)>, {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, <a>, <w>, <v> )

/* HwGUI syntax. Android layouts determine position; coordinates are accepted.
 * Existing HDroidGUI commands remain available for Android-specific features.
 */
#xcommand @ <x>,<y> SAY [<oSay> CAPTION] <caption> [ SIZE <w>,<h> ] ;
   [ COLOR <color> ] [ BACKCOLOR <back> ] [<transp: TRANSPARENT>] [ FONT <font> ] ;
   => [<oSay> :=] HDTextView():New( "", <caption>, <w>, <h>, <color>, <back>, <font> )

#xcommand @ <x>,<y> BUTTON [<oBut> CAPTION] [<caption>] [ SIZE <w>,<h> ] ;
   [ COLOR <color> ] [ BACKCOLOR <back> ] [ ON CLICK <click> ] [ FONT <font> ] ;
   => [<oBut> :=] HDButton():New( "", <caption>, <w>, <h>, <color>, <back>, <font>, <click> )

#xcommand @ <x>,<y> EDITBOX [<oEdit> CAPTION] <caption> [ SIZE <w>,<h> ] ;
   [ COLOR <color> ] [ BACKCOLOR <back> ] [ PICTURE <pic> ] ;
   [ ON KEYDOWN <key> ] [ ON CHANGE <change> ] [<pass: PASSWORD>] [ FONT <font> ] ;
   => [<oEdit> :=] HDCompatEdit( <caption>, <w>, <h>, <color>, <back>, <font>, <pic>, <key>, <change>, <.pass.> )

#xcommand @ <x>,<y> CHECKBOX [<oCheck> CAPTION] <caption> [ INIT <init> ] ;
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ] ;
   [ ON CLICK <click> ] [ FONT <font> ] ;
   => [<oCheck> :=] HDCompatCheck( <caption>, <init>, <w>, <h>, <color>, <back>, <font>, <click> )

#xcommand @ <x>,<y> GET [<oGet> VAR] <vari> [ SIZE <w>,<h> ] ;
   [ COLOR <color> ] [ BACKCOLOR <back> ] [ PICTURE <pic> ] [ WHEN <when> ] [ VALID <valid> ] ;
   [ ON KEYDOWN <key> ] [ ON CHANGE <change> ] [<pass: PASSWORD>] [ MAXLENGTH <maxlen> ] [ FONT <font> ] ;
   => [<oGet> :=] HDCompatBoundEdit( ;
      {|v,wr| Iif( v == NIL .AND. !hb_defaultValue(wr,.F.), <vari>, <vari> := v ) }, ;
      <pic>, <when>, <valid>, <w>, <h>, <.pass.>, <color>, <back>, <font>, <key>, <change>, <maxlen> )

#xcommand @ <x>,<y> GET CHECKBOX [<oCheck> VAR] <vari> CAPTION <caption> ;
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ] [ TRANSPARENT ] ;
   [ VALID <valid> ] [ ON CLICK <click> ] [ WHEN <when> ] ;
   => [<oCheck> :=] HDCompatSize( HDBoundCheck():New( "", ;
      {|v,wr| Iif(v == NIL .AND. !hb_defaultValue(wr,.F.), <vari>, <vari> := v) }, ;
      <caption>, <when>, hb_defaultValue( <valid>, <click> ) ), <w>, <h>, <color>, <back> )

#xcommand @ <x>,<y> GET COMBOBOX [<oCombo> VAR] <vari> ITEMS <items> ;
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ] ;
   [ ON CHANGE <change> ] [ WHEN <when> ] [ VALID <valid> ] ;
   => [<oCombo> :=] HDCompatSelect( "cmb", ;
      {|v,wr| Iif(v == NIL .AND. !hb_defaultValue(wr,.F.), <vari>, <vari> := v) }, ;
      <items>, <when>, <valid>, <change>, <w>, <h>, <color>, <back> )

#xcommand @ <x>,<y> GET DATEPICKER [<oDate> VAR] <vari> ;
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ] ;
   [ WHEN <when> ] [ VALID <valid> ] [ ON CHANGE <change> ] [ FONT <font> ] ;
   => [<oDate> :=] HDCompatBoundEdit( ;
      {|v,wr| Iif(v == NIL .AND. !hb_defaultValue(wr,.F.), <vari>, <vari> := v) }, ;
      NIL, <when>, <valid>, <w>, <h>, .F., <color>, <back>, <font>, NIL, <change>, NIL, "date" )

#xcommand @ <x>,<y> TREE [<oTree>] [ SIZE <w>,<h> ] [ FONT <font> ] ;
   [ COLOR <color> ] [ BACKCOLOR <back> ] ;
   => [<oTree> :=] HDCompatSize( HDTree():New( "", <w>, <h> ), <w>, <h>, <color>, <back>, <font> )

#xcommand @ <x>,<y> TAB [<oTab> ITEMS] <items> [ SIZE <w>,<h> ] ;
   [ FONT <font> ] [ COLOR <color> ] [ BACKCOLOR <back> ] [ ON CHANGE <change> ] ;
   => [<oTab> :=] HDCompatTab( <items>, <w>, <h>, <color>, <back>, <font>, <change> ):Begin()

#xcommand BEGIN PAGE <caption> OF <oTab> ;
   => HDCompatPage( <oTab>, <caption> )
#xcommand END PAGE OF <oTab> => HDCompatEndPage( <oTab> )

#xcommand @ <x>,<y> OWNERBUTTON [<oBtn>] [ SIZE <w>,<h> ] [ BACKCOLOR <back> ] ;
   [ ON CLICK <click> ] [ HSTYLES <styles,...> ] [<flat: FLAT>] [<disabled: DISABLED>] ;
   [ TEXT <caption> ] [ BITMAP <bitmap> ] [ TOOLTIP <tip> ] ;
   => [<oBtn> :=] HDCompatOwner( <caption>, <bitmap>, <tip>, <w>, <h>, !<.disabled.>, <click>, { <styles> }, <back> )

#xcommand @ <x>,<y> COMBOBOX [<oCombo> ITEMS] <items> [ INIT <init> ] ;
   [ SIZE <w>,<h> ] [ COLOR <color> ] [ BACKCOLOR <back> ] [ ON CHANGE <change> ] [ FONT <font> ] ;
   => [<oCombo> :=] HDCompatSize( HDControl():New( "cmb", "", NIL, <items>, <init>, <change> ), ;
      <w>, <h>, <color>, <back>, <font> )

#xcommand @ <x>,<y> TRACKBAR [<oTrack>] [ SIZE <w>,<h> ] [ RANGE <low>,<high> ] ;
   [ INIT <init> ] [ ON CHANGE <change> ] ;
   => [<oTrack> :=] HDCompatRange( "sld", <low>, <high>, <init>, <change>, <w>, <h> )

#xcommand @ <x>,<y> UPDOWN [<oUp> INIT] <init> RANGE <low>,<high> [ SIZE <w>,<h> ] ;
   => [<oUp> :=] HDCompatStep( <init>, <low>, <high>, <w>, <h> )

#xcommand @ <x>,<y> DATEPICKER [<oDate>] [ SIZE <w>,<h> ] [ COLOR <color> ] ;
   [ BACKCOLOR <back> ] [ INIT <date> ] [ ON CHANGE <change> ] [ FONT <font> ] ;
   => [<oDate> :=] HDCompatDate( <date>, <change>, <w>, <h>, <color>, <back>, <font> )

#xcommand @ <x>,<y> DATESELECT [<oDate>] [ SIZE <w>,<h> ] [ COLOR <color> ] ;
   [ BACKCOLOR <back> ] [ FONT <font> ] [ INIT <date> ] [ ON CHANGE <change> ] ;
   => [<oDate> :=] HDCompatDate( <date>, <change>, <w>, <h>, <color>, <back>, <font> )

#xcommand @ <x>,<y> PROGRESSBAR [<oProgress>] [ SIZE <w>,<h> ] [ RANGE <low>,<high> ] [ INIT <init> ] [ BARWIDTH <barwidth> ] [ QUANTITY <quantity> ] ;
   => [<oProgress> :=] HDCompatRange( "prg", <low>, hb_defaultValue(<quantity>, <high>), <init>, NIL, <w>, <h> )

#xcommand @ <x>,<y> GET RADIOGROUP [<oGroup> VAR] <vari> [ CAPTION <caption> ] [ SIZE <w>,<h> ] ;
   => [<oGroup> :=] HDCompatRadio( {|v,wr| Iif(v == NIL .AND. !hb_defaultValue(wr,.F.), <vari>, <vari> := v)}, <w>, <h> )

#xcommand @ <x>,<y> RADIOBUTTON [<oRadio> CAPTION] <caption> [ SIZE <w>,<h> ] [ ON CLICK <click> ] ;
   => [<oRadio> :=] HDCompatRadioItem( <caption>, <click> )
#xcommand END RADIOGROUP [ SELECTED <selected> ] => HDCompatRadioEnd( <selected> )

/* HwGUI coordinate syntax. Android layouts determine position. */
#xcommand @ <x>,<y> GET UPDOWN [<oUpd> VAR] <vari> RANGE <lo>,<hi> ;
   [ SIZE <w>,<h> ] [ WHEN <bWhen> ] [ VALID <bValid> ] ;
   => [<oUpd> :=] HDBoundStep():New( <(vari)>, ;
      {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, ;
      NIL, <bWhen>, <bValid>, 1, <lo>, <hi>, <w>, <h> )

#xcommand @ <x>,<y> GET DATESELECT [<oDate> VAR] <vari> ;
   [ SIZE <w>,<h> ] [ WHEN <bWhen> ] [ VALID <bValid> ] ;
   => [<oDate> :=] HDBoundEdit():New( <(vari)>, ;
      {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, ;
      NIL, <bWhen>, <bValid>, NIL, <w>, <h>, .F., "date" )

#xcommand GET STEP <o> VAR <vari> [ STEP <nStep> ] [ MIN <nMin> ] [ MAX <nMax> ] ;
   [ PICTURE <cPicture> ] [ WHEN <bWhen> ] [ VALID <bValid> ] ;
   => <o> := HDBoundStep():New( <(o)>, {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, ;
      <cPicture>, <bWhen>, <bValid>, <nStep>, <nMin>, <nMax> )

#xcommand BEGIN GROUPBOX <o> CAPTION <cTitle> [ SIZE <w>, <h> ] ;
   => <o> := HDPanel():New( <(o)>, <cTitle>, .F., <w>, <h>, NIL, NIL, NIL, NIL, .F., NIL )

#xcommand END GROUPBOX <o> => <o>:oDefaultParent := <o>:oParent

#xcommand BEGIN TABS <o> ITEMS <a> [ VALUE <v> ] [ <drag: DRAGGABLE> ] [ <hide: HIDE TABS> ] ;
   [ ON CHANGE <b> ] [ ON REORDER <r> ] ;
   => <o> := HTab():New( <(o)>, <a>, <v>, <b>, <.drag.>, <r>, !<.hide.> ):Begin()

#xcommand END TABS <o> => <o>:End()

#xcommand BEGIN SCROLL <o> => <o> := HDControl():New( "scr", <(o)> ):Begin()
#xcommand BEGIN SCROLL <o> HORIZONTAL => <o> := HDControl():New( "scrh", <(o)> ):Begin()
#xcommand BEGIN SCROLL <o> BOTH => <o> := HDControl():New( "scr2", <(o)> ):Begin()

#xcommand END SCROLL <o> => <o>:End()

#xcommand GET <o> VAR <vari> [ HINT <cHint> ] [ SIZE <nWidth>, <nHeight> ] ;
   [ PICTURE <cPicture> ] [ WHEN <bWhen> ] [ VALID <bValid> ] ;
   [ <lPassword: PASSWORD> ] [ INPUTTYPE <cInputType> ] ;
   => <o> := HDBoundEdit():New( <(o)>, {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, ;
      <cPicture>, <bWhen>, <bValid>, <cHint>, <nWidth>, <nHeight>, <.lPassword.>, <cInputType> )

#endif

/* TreeView: nodes may be attached to a tree or another node. */
#xcommand TREEVIEW <o> [ SIZE <w>, <h> ] ;
   => <o> := HDTree():New( <(o)>, <w>, <h> )

#xcommand INSERT NODE <o> CAPTION <c> TO <parent> [ ON CLICK <b> ] ;
   => <o> := <parent>:AddNode( <c>, <b> )

#xcommand INSERT NODE <c> TO <parent> [ ON CLICK <b> ] ;
   => <parent>:AddNode( <c>, <b> )

#ifndef __HD_OWNERBUTTON_CH
#define __HD_OWNERBUTTON_CH

#xcommand OWNERBUTTON <o> [ TEXT <t> ] [ ICON <i> ] [ TOOLTIP <tip> ] ;
   [ SIZE <w>, <h> ] [ ENABLED <e> ] [ HSTYLES <normal>, <pressed>, <focused> ] ;
   [ ON CLICK <b> ] ;
   => <o> := HDOwnerButton():New( <(o)>, <t>, <i>, <tip>, <w>, <h>, <e>, <b>, ;
      <normal>, <pressed>, <focused> )

#xcommand BEGIN TOOLBAR <o> [ SIZE <w>, <h> ] ;
   => <o> := HDToolBar():New( <(o)>, <w>, <h> ):Begin()
#xcommand END TOOLBAR <o> => <o>:End()

#endif

/* Location is a service object, independent of the screen layout. */
#xcommand LOCATION <oLocation> [ ON CHANGE <bChange> ] [ ON ERROR <bError> ] [ ON STATUS <bStatus> ] ;
   => <oLocation> := HDLocation():New( <bChange>, <bError>, <bStatus> )
