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

   IF cInputType == NIL .AND. HB_ISNUMERIC( xValue )
      cInputType := "decimal"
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

   LOCAL cRaw, cFormat, cParts, xConverted
   LOCAL cOldText := ::EditText( xValue )

   IF cText == cOldText
      RETURN { .T., xValue }
   ENDIF

   DO CASE
   CASE HB_ISNUMERIC( xValue )
      cRaw := AllTrim( StrTran( cText, ",", "." ) )
      IF !hb_regexLike( "^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$", cRaw )
         RETURN { .F., NIL }
      ENDIF
      xConverted := Val( cRaw )
      IF !Empty( ::cPicture )
         cFormat := ::FormatValue( xConverted )
         IF "*" $ cFormat .AND. Empty( StrTran( cFormat, "*" ) )
            RETURN { .F., NIL }
         ENDIF
         RoundPictureValue( ::cMask, @xConverted )
      ENDIF

   CASE HB_ISDATE( xValue )
      cParts := AllTrim( cText )
      xConverted := CToD( cParts )
      IF Empty( xConverted ) .AND. !Empty( cParts )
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

STATIC PROCEDURE RoundPictureValue( cMask, xValue )

   LOCAL nDot := RAt( ".", cMask ), nDecimals := 0

   IF !Empty( cMask )
      IF nDot > 0
         nDecimals := Len( SubStr( cMask, nDot + 1 ) ) - ;
            Len( hb_StrReplace( SubStr( cMask, nDot + 1 ), "9#$*", "" ) )
      ENDIF
      xValue := Round( xValue, nDecimals )
   ENDIF

   RETURN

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
      RETURN hb_jsonEncode( { .T., oGet:EditText( Eval( oGet:bSetGet ) ) } )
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
