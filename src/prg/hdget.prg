#include "hbclass.ch"

CLASS HDBoundEdit INHERIT HDEdit

   DATA bSetGet, bWhen, bValid
   DATA cPicture, cPictureFlags, cMask

   METHOD New( cName, bSetGet, cPicture, bWhen, bValid, cHint, nWidth, nHeight, lPassword, cInputType )
   METHOD FormatValue( xValue )
   METHOD EditText( xValue )
   METHOD ParseValue( cText, xValue )
   METHOD Refresh()
   METHOD ToArray( arr )

ENDCLASS

CLASS HDBoundStep INHERIT HDBoundEdit
   DATA nStep, nMin, nMax
   METHOD New( cName, bSetGet, cPicture, bWhen, bValid, nStep, nMin, nMax, nWidth, nHeight )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, bSetGet, cPicture, bWhen, bValid, nStep, nMin, nMax, nWidth, nHeight ) CLASS HDBoundStep
   ::nStep := hb_defaultValue( nStep, 1 )
   ::nMin := nMin
   ::nMax := nMax
   ::Super:New( cName, bSetGet, cPicture, bWhen, bValid, NIL, nWidth, nHeight, .F., "decimal" )
   RETURN Self

METHOD ToArray( arr ) CLASS HDBoundStep
   arr := ::Super:ToArray( arr )
   arr[1] := "stp:" + ::objName
   AAdd( arr, "step:" + hb_ntos( ::nStep ) )
   IF HB_ISNUMERIC( ::nMin )
      AAdd( arr, "min:" + hb_ntos( ::nMin ) )
   ENDIF
   IF HB_ISNUMERIC( ::nMax )
      AAdd( arr, "max:" + hb_ntos( ::nMax ) )
   ENDIF
   RETURN arr

CLASS HDBoundCheck INHERIT HDCheckBox

   DATA bSetGet, bWhen, bValid, xCommitted, xValue

   METHOD New( cName, bSetGet, cText, bWhen, bValid )
   METHOD GetValue()
   METHOD Value( lValue ) SETGET
   METHOD Refresh()
   METHOD CommitChange( lValue )

ENDCLASS

CLASS HDBoundSelect INHERIT HDControl

   DATA bSetGet, bWhen, bValid, xCommitted, bAfterChange, aCompatOptions

   METHOD New( cKind, cName, bSetGet, aOptions, bWhen, bValid )
   METHOD SetValue( xValue )
   METHOD Refresh()
   METHOD CommitChange( xValue )

ENDCLASS

METHOD New( cName, bSetGet, cText, bWhen, bValid ) CLASS HDBoundCheck

   ::bSetGet := bSetGet
   ::bWhen := bWhen
   ::bValid := bValid
   ::xCommitted := Eval( bSetGet )
   ::xValue := ::xCommitted
   ::bChange := {|oCheck, lValue| oCheck:CommitChange( lValue ) }
   ::Super:New( cName, cText, NIL, NIL, NIL, NIL, NIL, ::xCommitted )

   RETURN Self

METHOD GetValue() CLASS HDBoundCheck

   RETURN ::Super:Value()

METHOD Value( lValue ) CLASS HDBoundCheck

   IF lValue == NIL
      RETURN ::GetValue()
   ENDIF

   Eval( ::bSetGet, lValue )
   ::xCommitted := lValue
   ::xValue := lValue

   RETURN ::Super:Value( lValue )

METHOD Refresh() CLASS HDBoundCheck

   ::xCommitted := Eval( ::bSetGet )
   ::xValue := ::xCommitted
   ::Super:Value( ::xCommitted )

   RETURN Self

METHOD CommitChange( lValue ) CLASS HDBoundCheck

   LOCAL lOld := ::xCommitted

   IF HB_ISBLOCK( ::bWhen ) .AND. Eval( ::bWhen, lOld, Self ) == .F.
      ::xValue := lOld
      ::Super:Value( lOld )
      RETURN .F.
   ENDIF

   Eval( ::bSetGet, lValue )
   IF HB_ISBLOCK( ::bValid ) .AND. Eval( ::bValid, lValue, Self ) == .F.
      Eval( ::bSetGet, lOld, .T. )
      ::xValue := lOld
      ::Super:Value( lOld )
      RETURN .F.
   ENDIF

   ::xValue := lValue
   ::xCommitted := lValue

   RETURN .T.

METHOD New( cKind, cName, bSetGet, aOptions, bWhen, bValid ) CLASS HDBoundSelect

   ::bSetGet := bSetGet
   ::bWhen := bWhen
   ::bValid := bValid
   ::xCommitted := Eval( bSetGet )
   ::Super:New( cKind, cName, NIL, aOptions, ::xCommitted, ;
      {|oControl, xValue| oControl:CommitChange( xValue ) } )

   RETURN Self

METHOD SetValue( xValue ) CLASS HDBoundSelect

   Eval( ::bSetGet, xValue )
   ::xCommitted := xValue
   ::xValue := xValue
   ::Super:SetValue( xValue )

   RETURN xValue

METHOD Refresh() CLASS HDBoundSelect

   ::xCommitted := Eval( ::bSetGet )
   ::xValue := ::xCommitted
   ::Super:SetValue( ::xCommitted )

   RETURN Self

METHOD CommitChange( xValue ) CLASS HDBoundSelect

   LOCAL xOld := ::xCommitted

   IF HB_ISBLOCK( ::bWhen ) .AND. Eval( ::bWhen, xOld, Self ) == .F.
      ::xValue := xOld
      ::Super:SetValue( xOld )
      RETURN .F.
   ENDIF

   Eval( ::bSetGet, xValue )
   IF HB_ISBLOCK( ::bValid ) .AND. Eval( ::bValid, xValue, Self ) == .F.
      Eval( ::bSetGet, xOld, .T. )
      ::xValue := xOld
      ::Super:SetValue( xOld )
      RETURN .F.
   ENDIF

   ::xValue := xValue
   ::xCommitted := xValue
   IF HB_ISBLOCK( ::bAfterChange )
      Eval( ::bAfterChange, Self, xValue )
   ENDIF

   RETURN .T.

METHOD New( cName, bSetGet, cPicture, bWhen, bValid, cHint, nWidth, nHeight, lPassword, cInputType ) CLASS HDBoundEdit

   LOCAL xValue := Eval( bSetGet ), nSpace

   ::bSetGet := bSetGet
   ::bWhen := bWhen
   ::bValid := bValid
   ::cPicture := AllTrim( hb_defaultValue( cPicture, "" ) )
   ::cPictureFlags := ""
   ::cMask := ::cPicture
   IF Left( ::cPicture, 1 ) == "@"
      nSpace := At( " ", ::cPicture )
      ::cPictureFlags := Upper( Iif( nSpace == 0, ::cPicture, Left( ::cPicture, nSpace - 1 ) ) )
      ::cMask := Iif( nSpace == 0, "", LTrim( SubStr( ::cPicture, nSpace + 1 ) ) )
   ENDIF

   IF cInputType == NIL
      DO CASE
      CASE HB_ISNUMERIC( xValue )
         cInputType := "decimal"
      CASE HB_ISDATE( xValue )
         cInputType := "date"
      ENDCASE
   ENDIF
   ::Super:New( cName, ::FormatValue( xValue ), nWidth, nHeight,,,, cHint, lPassword,, cInputType )

   RETURN Self

METHOD FormatValue( xValue ) CLASS HDBoundEdit

   IF xValue == NIL .OR. ( HB_ISCHAR( xValue ) .AND. Empty( xValue ) )
      RETURN ""
   ENDIF
   IF !Empty( ::cPicture )
      RETURN LTrim( Transform( xValue, ::cPicture ) )
   ENDIF

   RETURN hb_ValToStr( xValue )

METHOD EditText( xValue ) CLASS HDBoundEdit

   LOCAL cValue

   DO CASE
   CASE HB_ISNUMERIC( xValue )
      cValue := hb_ntos( xValue )
      IF "E" $ ::cPictureFlags
         cValue := StrTran( cValue, ".", "," )
      ENDIF
      RETURN cValue
   CASE HB_ISDATE( xValue )
      RETURN DToC( xValue )
   ENDCASE

   IF HB_ISCHAR( xValue ) .AND. !Empty( ::cMask )
      RETURN RTrim( CharacterPicture( ::FormatValue( xValue ), ::cMask, .T. ) )
   ENDIF

   RETURN ::FormatValue( xValue )

METHOD ParseValue( cText, xValue ) CLASS HDBoundEdit

   LOCAL cRaw, cFormat, xConverted
   LOCAL cOldText := ::EditText( xValue )

   IF cText == cOldText
      RETURN { .T., xValue }
   ENDIF

   DO CASE
   CASE HB_ISNUMERIC( xValue )
      xConverted := hd_ParseNumber( cText )
      IF xConverted == NIL
         RETURN { .F., NIL }
      ENDIF
      xConverted := hd_PictureNumber( xConverted, ::cPicture )
      IF xConverted == NIL
         RETURN { .F., NIL }
      ENDIF

   CASE HB_ISDATE( xValue )
      xConverted := hd_ParseDate( cText )
      IF xConverted == NIL
         RETURN { .F., NIL }
      ENDIF

   CASE HB_ISLOGICAL( xValue )
      cRaw := Upper( AllTrim( cText ) )
      IF !( cRaw == "T" .OR. cRaw == "F" .OR. cRaw == "Y" .OR. cRaw == "N" )
         RETURN { .F., NIL }
      ENDIF
      xConverted := cRaw == "T" .OR. cRaw == "Y"

   OTHERWISE
      IF Empty( ::cMask )
         xConverted := Iif( Empty( ::cPicture ), cText, Transform( cText, ::cPicture ) )
      ELSE
         cRaw := CharacterPicture( RTrim( cText ), ::cMask, .F. )
         IF cRaw == NIL
            cRaw := CharacterPicture( RTrim( cText ), ::cMask, .T. )
         ENDIF
         IF cRaw == NIL
            RETURN { .F., NIL }
         ENDIF
         cFormat := Transform( cRaw, "@R" + StrTran( StrTran( ::cPictureFlags, "@", "" ), "R", "" ) + " " + ::cMask )
         xConverted := Iif( "R" $ ::cPictureFlags, CharacterPicture( cFormat, ::cMask, .T. ), cFormat )
      ENDIF
   ENDCASE

   RETURN { .T., xConverted }

METHOD Refresh() CLASS HDBoundEdit

   ::cText := ::FormatValue( Eval( ::bSetGet ) )
   hd_calljava_s_v( "getrefresh:" + ::objName + ":" + ;
      hb_jsonEncode( { ::cText, ::EditText( Eval( ::bSetGet ) ) } ) )

   RETURN Self

METHOD ToArray( arr ) CLASS HDBoundEdit

   arr := ::Super:ToArray( arr )
   arr[1] := "get:" + ::objName

   RETURN arr

/* Read raw input or verify pasted text with literals in their mask positions. */
STATIC FUNCTION CharacterPicture( cText, cMask, lFormatted )

   LOCAL nAt := 1, nPos, cSymbol, cChar
   LOCAL cResult := ""

   FOR nPos := 1 TO hb_ULen( cMask )
      cSymbol := hb_USubStr( cMask, nPos, 1 )
      cChar := hb_USubStr( cText, nAt, 1 )
      IF cChar == ""
         EXIT
      ENDIF
      IF cSymbol $ "ANX9#!LY"
         IF !PictureAccepts( cSymbol, cChar )
            RETURN NIL
         ENDIF
         cResult += cChar
         nAt++
      ELSEIF lFormatted
         IF !( cChar == cSymbol )
            RETURN NIL
         ENDIF
         nAt++
      ENDIF
   NEXT

   RETURN Iif( nAt <= hb_ULen( cText ), NIL, cResult )

STATIC FUNCTION PictureAccepts( cSymbol, cChar )

   DO CASE
   CASE cSymbol == "A"
      RETURN IsAlpha( cChar ) .OR. cChar == " "
   CASE cSymbol == "N"
      RETURN IsAlpha( cChar ) .OR. IsDigit( cChar ) .OR. cChar == " "
   CASE cSymbol == "9"
      RETURN IsDigit( cChar ) .OR. cChar == " "
   CASE cSymbol == "#"
      RETURN IsDigit( cChar ) .OR. cChar $ "+- "
   CASE cSymbol == "L"
      RETURN Upper( cChar ) $ "TF "
   CASE cSymbol == "Y"
      RETURN Upper( cChar ) $ "YN "
   ENDCASE

   RETURN .T.

/* The Android widget asks before focusing and sends its text before leaving. */
FUNCTION event_Get( cJson )

   LOCAL aEvent, oWindow := hd_getCurrWindow(), oGet, xOld, aValue

   IF oWindow == NIL .OR. hb_jsonDecode( cJson, @aEvent ) == 0 .OR. ;
      !HB_ISARRAY( aEvent ) .OR. Len( aEvent ) != 3
      RETURN "[false]"
   ENDIF

   oGet := oWindow:FindByName( aEvent[1] )
   IF oGet == NIL .OR. !__objHasMsg( oGet, "BSETGET" )
      RETURN "[false]"
   ENDIF

   xOld := Eval( oGet:bSetGet )
   IF aEvent[2] == "when"
      IF HB_ISBLOCK( oGet:bWhen ) .AND. Eval( oGet:bWhen, xOld, oGet ) == .F.
         RETURN "[false]"
      ENDIF
      IF HB_ISDATE( xOld )
         RETURN hb_jsonEncode( { .T., oGet:EditText( xOld ), DToS( xOld ) } )
      ENDIF
      RETURN hb_jsonEncode( { .T., oGet:EditText( xOld ) } )
   ENDIF

   aValue := oGet:ParseValue( aEvent[3], xOld )
   IF !aValue[1]
      RETURN "[false]"
   ENDIF

   IF aValue[2] != NIL
      Eval( oGet:bSetGet, aValue[2] )
   ENDIF
   IF HB_ISBLOCK( oGet:bValid ) .AND. Eval( oGet:bValid, aValue[2], oGet ) == .F.
      Eval( oGet:bSetGet, xOld, .T. )
      RETURN "[false]"
   ENDIF

   RETURN hb_jsonEncode( { .T., oGet:FormatValue( Eval( oGet:bSetGet ) ) } )

/* Compatibility adapters for HwGUI declarations. */
FUNCTION HDCompatSize( o, w, h, color, back, font )
   IF w != NIL
      o:nWidth := w
      o:nHeight := h
   ENDIF
   IF color != NIL
      o:tColor := color
   ENDIF
   IF back != NIL
      o:bColor := back
   ENDIF
   IF font != NIL
      o:oFont := font
   ENDIF
   RETURN o

FUNCTION HDCompatEdit( caption, w, h, color, back, font, pic, key, change, pass )
   LOCAL o, cValue := hb_defaultValue( caption, "" )
   IF !Empty( pic )
      o := HDBoundEdit():New( "", {|v,wr| Iif(v == NIL .AND. !hb_defaultValue(wr,.F.), cValue, cValue := v)}, ;
         pic, NIL, NIL, NIL, w, h, pass )
      o:bKeyDown := key
   ELSE
      o := HDEdit():New( "", caption, w, h, color, back, font, NIL, pass, key )
   ENDIF
   o:tColor := color
   o:bColor := back
   o:oFont := font
   o:bChange := change
   RETURN o

FUNCTION HDCompatCheck( caption, init, w, h, color, back, font, click )
   LOCAL o := HDCheckBox():New( "", caption, w, h, color, back, font, init )
   IF HB_ISBLOCK( click )
      o:bChange := click
   ENDIF
   RETURN o

FUNCTION HDCompatSelect( kind, block, items, when, valid, change, w, h, color, back )
   LOCAL o := HDBoundSelect():New( kind, "", block, items, when, valid )
   IF HB_ISBLOCK( change )
      o:bAfterChange := change
   ENDIF
   RETURN HDCompatSize( o, w, h, color, back )

FUNCTION HDCompatTab( items, w, h, color, back, font, change )
   LOCAL o := HTab():New( "", items, 1, change )
   RETURN HDCompatSize( o, w, h, color, back, font )

FUNCTION HDCompatPage( oTab, caption )
   LOCAL o
   HB_SYMBOL_UNUSED( caption )
   oTab:oDefaultParent := oTab
   o := HDLayout():New( "", .F. )
   RETURN o

FUNCTION HDCompatEndPage( oTab )
   oTab:oDefaultParent := oTab:oParent
   RETURN NIL

FUNCTION HDCompatOwner( caption, bitmap, tip, w, h, enabled, click, styles, back )
   LOCAL o := HDOwnerButton():New( "", caption, bitmap, tip, w, h, enabled, click )
   IF Len( styles ) > 0 .AND. styles[1] != NIL
      o:oStyle := styles
   ENDIF
   o:bColor := back
   RETURN o

STATIC FUNCTION HDCompatRadioState( oNew, lSet )
   STATIC oCurrent
   IF lSet
      oCurrent := oNew
   ENDIF
   RETURN oCurrent

FUNCTION HDCompatRadio( block, w, h )
   LOCAL o := HDBoundSelect():New( "rad", "", block, {}, NIL, NIL )
   HDCompatSize( o, w, h )
   o:aCompatOptions := {}
   o:bAfterChange := {|group, n| HDCompatRadioClick(group, n)}
   HDCompatRadioState( o, .T. )
   RETURN o

CLASS HDCompatRadioOption
   DATA cCaption, bClick, nIndex
ENDCLASS

FUNCTION HDCompatRadioItem( caption, click )
   LOCAL o := HDCompatRadioState(), item := HDCompatRadioOption()
   item:cCaption := caption
   item:bClick := click
   IF o != NIL
      AAdd( o:aOptions, caption )
      item:nIndex := Len( o:aOptions )
      AAdd( o:aCompatOptions, item )
   ENDIF
   RETURN item

STATIC FUNCTION HDCompatRadioClick( group, n )
   IF n >= 1 .AND. n <= Len( group:aCompatOptions )
      IF HB_ISBLOCK( group:aCompatOptions[n]:bClick )
         Eval( group:aCompatOptions[n]:bClick, group:aCompatOptions[n], n )
      ENDIF
   ENDIF
   RETURN NIL

FUNCTION HDCompatRadioEnd( selected )
   LOCAL o := HDCompatRadioState()
   IF o != NIL .AND. selected != NIL
      o:xValue := selected
      o:xCommitted := selected
   ENDIF
   HDCompatRadioState( NIL, .T. )
   RETURN NIL

FUNCTION HDCompatRange( kind, low, high, init, change, w, h )
   LOCAL o := HDControl():New( kind, "", NIL, NIL, hb_defaultValue( init, hb_defaultValue(low,0) ), change, hb_defaultValue( high, 100 ) )
   o:nMinimum := hb_defaultValue( low, 0 )
   RETURN HDCompatSize( o, w, h )

FUNCTION HDCompatDate( dateValue, change, w, h, color, back, font )
   LOCAL dValue := hb_defaultValue( dateValue, Date() )
   LOCAL o := HDBoundEdit():New( "", {|v,wr| Iif(v == NIL .AND. !hb_defaultValue(wr,.F.), dValue, dValue := v)}, ;
      NIL, NIL, NIL, NIL, w, h, .F., "date" )
   o:tColor := color
   o:bColor := back
   o:oFont := font
   o:bChange := change
   RETURN o

FUNCTION HDCompatStep( init, low, high, w, h )
   LOCAL nValue := init
   RETURN HDBoundStep():New( "", {|v,wr| Iif(v == NIL .AND. !hb_defaultValue(wr,.F.), nValue, nValue := v)}, ;
      NIL, NIL, NIL, 1, low, high, w, h )

FUNCTION HDCompatBoundEdit( block, pic, when, valid, w, h, pass, color, back, font, key, change, maxlen, input )
   LOCAL o := HDBoundEdit():New( "", block, pic, when, valid, NIL, w, h, pass, input )
   o:tColor := color
   o:bColor := back
   o:oFont := font
   o:bKeyDown := key
   o:bChange := change
   o:nMaxLength := maxlen
   RETURN o

/* Text displayed as a label until the user starts editing. */
CLASS HEditableLabel INHERIT HDBoundEdit
   METHOD New( cName, bSetGet, bWhen, bValid, nWidth, nHeight )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, bSetGet, bWhen, bValid, nWidth, nHeight ) CLASS HEditableLabel
   ::Super:New( cName, bSetGet, NIL, bWhen, bValid, NIL, nWidth, nHeight )
   RETURN Self

METHOD ToArray( arr ) CLASS HEditableLabel
   arr := ::Super:ToArray( arr )
   arr[ 1 ] := "elbl:" + ::objName
   RETURN arr
