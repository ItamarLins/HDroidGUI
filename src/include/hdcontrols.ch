#ifndef __HD_CONTROLS_CH
#define __HD_CONTROLS_CH

#xcommand COMBOBOX <o> ITEMS <a> [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "cmb", <(o)>, NIL, <a>, <v>, <b> )

#xcommand RADIOGROUP <o> ITEMS <a> [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "rad", <(o)>, NIL, <a>, <v>, <b> )

#xcommand SWITCH <o> [ TEXT <t> ] [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "swi", <(o)>, <t>, NIL, <v>, <b> )

#xcommand SLIDER <o> [ MAX <m> ] [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "sld", <(o)>, NIL, NIL, <v>, <b>, <m> )

#xcommand PROGRESSBAR <o> [ MAX <m> ] [ VALUE <v> ] ;
   => <o> := HDControl():New( "prg", <(o)>, NIL, NIL, <v>, NIL, <m> )

#xcommand DATEPICKER <o> [ TEXT <t> ] [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "dat", <(o)>, <t>, NIL, <v>, <b> )

#xcommand TIMEPICKER <o> [ TEXT <t> ] [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "tim", <(o)>, <t>, NIL, <v>, <b> )

#xcommand GET CHECKBOX <o> VAR <vari> [ TEXT <t> ] [ WHEN <w> ] [ VALID <v> ] ;
   => <o> := HDBoundCheck():New( <(o)>, {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, <t>, <w>, <v> )

#xcommand GET COMBOBOX <o> VAR <vari> ITEMS <a> [ WHEN <w> ] [ VALID <v> ] ;
   => <o> := HDBoundSelect():New( "cmb", <(o)>, {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, <a>, <w>, <v> )

#xcommand GET RADIOGROUP <o> VAR <vari> ITEMS <a> [ WHEN <w> ] [ VALID <v> ] ;
   => <o> := HDBoundSelect():New( "rad", <(o)>, {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, <a>, <w>, <v> )

/* HwGUI coordinate syntax. Android layouts determine position. */
#xcommand @ <x>,<y> GET UPDOWN [<oUpd> VAR] <vari> RANGE <lo>,<hi> ;
   [ SIZE <w>,<h> ] [ WHEN <bWhen> ] [ VALID <bValid> ] ;
   => [<oUpd> :=] HDBoundStep():New( <(vari)>, ;
      {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, ;
      NIL, <bWhen>, <bValid>, 1, <lo>, <hi>, <w>, <h> )

#xcommand @ <x>,<y> GET DATESELECT [<oDate> VAR] <vari> ;
   [ SIZE <w>,<h> ] [ VALID <bValid> ] ;
   => [<oDate> :=] HDBoundEdit():New( <(vari)>, ;
      {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, ;
      NIL, NIL, <bValid>, NIL, <w>, <h>, .F., "date" )

#xcommand GET STEP <o> VAR <vari> [ STEP <nStep> ] [ MIN <nMin> ] [ MAX <nMax> ] ;
   [ PICTURE <cPicture> ] [ WHEN <bWhen> ] [ VALID <bValid> ] ;
   => <o> := HDBoundStep():New( <(o)>, {|xValue, lWrite| Iif( xValue == NIL .AND. !hb_defaultValue( lWrite, .F. ), <vari>, <vari> := xValue ) }, ;
      <cPicture>, <bWhen>, <bValid>, <nStep>, <nMin>, <nMax> )

#xcommand BEGIN GROUPBOX <o> CAPTION <cTitle> [ SIZE <w>, <h> ] ;
   => <o> := HDPanel():New( <(o)>, <cTitle>, .F., <w>, <h>, NIL, NIL, NIL, NIL, .F., NIL )

#xcommand END GROUPBOX <o> => <o>:oDefaultParent := <o>:oParent

#xcommand BEGIN TABS <o> ITEMS <a> [ VALUE <v> ] [ ON CHANGE <b> ] ;
   => <o> := HDControl():New( "tab", <(o)>, NIL, <a>, <v>, <b> ):Begin()

#xcommand END TABS <o> => <o>:End()

#xcommand BEGIN SCROLL <o> => <o> := HDControl():New( "scr", <(o)> ):Begin()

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
