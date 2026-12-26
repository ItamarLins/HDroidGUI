/*
 * HDroidGUI - Harbour for Android GUI framework
 * HDBrowse
 */

#include "hbclass.ch"

CLASS HDColumn INHERIT HDGUIObject

   DATA nWidth
   DATA block
   DATA lBool  INIT .F.
   DATA cHead, cFoot
   DATA nAlign, nHeadAlign
   DATA lEditable INIT .F.
   DATA bWhen, bValid, bColorBlock, aBitmaps, cPicture
   DATA bKeyDown, bHeadClick, aList, cType, nDec

   METHOD New( block, nWidth, cHeader, cFooter, nAlign, nHeadAlign )

ENDCLASS

METHOD New( block, nWidth, cHeader, cFooter, nAlign, nHeadAlign ) CLASS HDColumn

   ::block  := block
   ::nWidth := Iif( Empty(nWidth), 0, nWidth )
   ::cHead := cHeader
   ::cFoot := cFooter
   ::nAlign := nAlign
   ::nHeadAlign := nHeadAlign

   RETURN Self

/* HwGUI column constructor for ADD COLUMN syntax. Width is in Android dp. */
CLASS HColumn INHERIT HDColumn
   METHOD New( cHeading, bValue, cType, nLength, nDec, lEditable, nHead, nLine, ;
      cPicture, bValid, bKeyDown, bWhen, aItem, bColorBlock, bHeadClick )
ENDCLASS

METHOD New( cHeading, bValue, cType, nLength, nDec, lEditable, nHead, nLine, ;
      cPicture, bValid, bKeyDown, bWhen, aItem, bColorBlock, bHeadClick ) CLASS HColumn

   ::cType := cType
   ::nDec := nDec
   ::cPicture := cPicture
   ::bKeyDown := bKeyDown
   ::aList := aItem
   ::bHeadClick := bHeadClick
   ::Super:New( bValue, Iif( HB_ISNUMERIC( nLength ), nLength * 8, 0 ), cHeading, NIL, nLine, nHead )
   ::lEditable := lEditable
   ::lBool := Upper( hb_defaultValue( cType, "" ) ) == "L"
   ::bWhen := bWhen
   ::bValid := bValid
   ::bColorBlock := bColorBlock
   RETURN Self

CLASS HDBrowse INHERIT HDWidget

   DATA lHScroll   INIT  .F.
   DATA aColumns   INIT  {}
   DATA data
   DATA cSourceType INIT "CUSTOM"
   DATA nCurrent   INIT  1
   DATA nColCurrent INIT 1

   DATA nRowHeight INIT 0
   DATA RowTColor, oRowStyle

   DATA nHeadHeight, HeadBColor, HeadTColor
   DATA nFootHeight, FootBColor, FootTColor
   DATA oFontHead
   DATA lDispSep INIT .T.
   DATA lNoBorder INIT .F.
   DATA sepColor, sepColorHdr

   DATA bRowcount
   DATA bClick, bLong, bCheck, bPosChange, bRClick
   DATA lSearch INIT .F.
   DATA nSearchColumn INIT 1
   DATA bSearch, cSearchHint

   METHOD EnableSearch( nColumn, bSearch, cHint )
   METHOD Search( cText )
   METHOD CellStyles( nRow, lSelected )
   METHOD EditInfo( nRow, nCol )
   METHOD EditValue( nRow, nCol, cText )
   METHOD EditValueCore( nRow, nCol, cText )
   METHOD EditValueLocked( nRow, nCol, cText )

   METHOD New( cName, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick )
   METHOD AddColumn( oColumn )
   METHOD InsColumn( oColumn, nPos )
   METHOD GoTo( nRow )
   METHOD Navigate( cAction, nVisible, nFrom )
   METHOD SetColumn( nCol )
   METHOD RowCount()
   METHOD CalcRow()
   METHOD GetRow( nRow )
   METHOD Refresh()

   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick ) CLASS HDBrowse

   ::Super:New( cName,, nWidth, nHeight, tcolor, bcolor, oFont )

   ::lHScroll := lHScroll
   ::bClick   := bClick

   RETURN Self

METHOD CellStyles( nRow, lSelected ) CLASS HDBrowse

   LOCAL aStyles := {}, oCol, aColors, cText, cBack, cImage, xValue, n, nCol := 0
   IF nRow < 1 .OR. nRow > ::RowCount()
      RETURN "[]"
   ENDIF
   ::GoTo( nRow )
   FOR EACH oCol IN ::aColumns
      nCol++
      cText := ""
      cBack := ""
      cImage := ""
      xValue := BrowseValue( oCol, Self, nCol )
      IF HB_ISBLOCK( oCol:bColorBlock )
         aColors := Eval( oCol:bColorBlock, Self, nRow, nCol )
         IF HB_ISARRAY( aColors ) .AND. Len( aColors ) >= 2
            n := Iif( lSelected .AND. Len( aColors ) >= 4, 3, 1 )
            cText := BrowseColor( aColors[n] )
            cBack := BrowseColor( aColors[n+1] )
         ENDIF
      ENDIF
      IF HB_ISARRAY( oCol:aBitmaps )
         FOR n := 1 TO Len( oCol:aBitmaps )
            IF HB_ISARRAY( oCol:aBitmaps[n] ) .AND. Len( oCol:aBitmaps[n] ) >= 2 .AND. ;
               HB_ISBLOCK( oCol:aBitmaps[n,1] ) .AND. Eval( oCol:aBitmaps[n,1], xValue, lSelected )
               IF HB_ISCHAR( oCol:aBitmaps[n,2] )
                  cImage := oCol:aBitmaps[n,2]
               ENDIF
               EXIT
            ENDIF
         NEXT
      ENDIF
      AAdd( aStyles, { cText, cBack, cImage } )
   NEXT
   RETURN hb_jsonEncode( aStyles )

STATIC FUNCTION BrowseValue( oCol, oBrowse, nCol )
   RETURN Eval( oCol:block, NIL, oBrowse, nCol )

STATIC FUNCTION BrowseDisplayValue( oCol, xValue )
   IF HB_ISDATE( xValue )
      RETURN DToC( xValue )
   ENDIF
   IF HB_ISLOGICAL( xValue )
      RETURN Iif( xValue, "T", "F" )
   ENDIF
   IF HB_ISNUMERIC( xValue ) .AND. hd_IsPortuguese() .AND. ;
         HB_ISNUMERIC( oCol:nDec ) .AND. oCol:nDec >= 0 .AND. oCol:nDec <= 15
      RETURN hd_FormatNumber( xValue, oCol:nDec, .T. )
   ENDIF
   IF !Empty( oCol:cPicture )
      RETURN AllTrim( Transform( xValue, oCol:cPicture ) )
   ENDIF
   IF HB_ISNUMERIC( xValue ) .AND. HB_ISNUMERIC( oCol:nDec ) .AND. oCol:nDec >= 0 .AND. oCol:nDec <= 15
      xValue := AllTrim( Str( xValue, Max( 20, oCol:nDec + 3 ), oCol:nDec ) )
      RETURN Iif( hd_IsPortuguese(), StrTran( xValue, ".", "," ), xValue )
   ENDIF
   IF HB_ISNUMERIC( xValue ) .AND. hd_IsPortuguese()
      RETURN AllTrim( Transform( xValue, "@E" ) )
   ENDIF
   RETURN xValue

STATIC FUNCTION BrowseColor( xColor )
   DO CASE
   CASE HB_ISCHAR( xColor )
      RETURN xColor
   CASE HB_ISNUMERIC( xColor )
      RETURN hd_ColorN2C( xColor )
   ENDCASE
   RETURN ""

METHOD EditInfo( nRow, nCol ) CLASS HDBrowse

   LOCAL oCol, xValue
   IF nRow < 1 .OR. nRow > ::RowCount() .OR. nCol < 1 .OR. nCol > Len( ::aColumns )
      RETURN "[]"
   ENDIF
   oCol := ::aColumns[nCol]
   IF !oCol:lEditable
      RETURN "[]"
   ENDIF
   ::GoTo( nRow )
   xValue := BrowseValue( oCol, Self, nCol )
   IF HB_ISBLOCK( oCol:bWhen ) .AND. Eval( oCol:bWhen, xValue, Self, nCol ) == .F.
      RETURN "[]"
   ENDIF
   IF HB_ISDATE( xValue )
      RETURN hb_jsonEncode( { DToC( xValue ), "D", DToS( xValue ) } )
   ENDIF
   IF HB_ISLOGICAL( xValue )
      RETURN hb_jsonEncode( { Iif( xValue, "T", "F" ), "L" } )
   ENDIF
   IF !HB_ISCHAR( xValue ) .AND. !HB_ISNUMERIC( xValue )
      RETURN "[]"
   ENDIF
   IF HB_ISNUMERIC( xValue )
      RETURN hb_jsonEncode( { Iif( hd_IsPortuguese() .AND. HB_ISNUMERIC( oCol:nDec ), ;
         hd_FormatNumber( xValue, oCol:nDec, .F. ), ;
         Iif( hd_IsPortuguese(), StrTran( hb_ntos( xValue ), ".", "," ), hb_ntos( xValue ) ) ), "N" } )
   ENDIF
   RETURN hb_jsonEncode( { hb_ValToStr( xValue ), ValType( xValue ) } )

METHOD EditValue( nRow, nCol, cText ) CLASS HDBrowse

   IF ::cSourceType == "DBF"
      IF nRow < 1 .OR. nRow > ::RowCount() .OR. nCol < 1 .OR. nCol > Len( ::aColumns )
         RETURN .F.
      ENDIF
      RETURN (::data)->( ::EditValueLocked( nRow, nCol, cText ) )
   ENDIF
   RETURN ::EditValueCore( nRow, nCol, cText )

METHOD EditValueLocked( nRow, nCol, cText ) CLASS HDBrowse

   LOCAL nRec, lOwned, lSaved := .F.
   IF !::aColumns[nCol]:lEditable .OR. ::GoTo( nRow ) == 0 .OR. Eof()
      RETURN .F.
   ENDIF
   nRec := RecNo()
   lOwned := AScan( dbRLockList(), nRec ) != 0
   IF !lOwned .AND. !dbRLock( nRec )
      RETURN .F.
   ENDIF
   BEGIN SEQUENCE
      lSaved := ::EditValueCore( nRow, nCol, cText )
      IF lSaved
         dbCommit()
      ENDIF
   ALWAYS
      IF !lOwned
         dbRUnlock( nRec )
      ENDIF
   END SEQUENCE
   RETURN lSaved

METHOD EditValueCore( nRow, nCol, cText ) CLASS HDBrowse

   LOCAL oCol, xOld, xNew, xResult
   IF nRow < 1 .OR. nRow > ::RowCount() .OR. nCol < 1 .OR. nCol > Len( ::aColumns )
      RETURN .F.
   ENDIF
   oCol := ::aColumns[nCol]
   IF !oCol:lEditable
      RETURN .F.
   ENDIF
   ::GoTo( nRow )
   xOld := BrowseValue( oCol, Self, nCol )
   IF HB_ISBLOCK( oCol:bWhen ) .AND. Eval( oCol:bWhen, xOld, Self, nCol ) == .F.
      RETURN .F.
   ENDIF
   DO CASE
   CASE HB_ISCHAR( xOld )
      xNew := cText
   CASE HB_ISNUMERIC( xOld )
      xNew := hd_ParseNumber( cText )
      IF xNew == NIL
         RETURN .F.
      ENDIF
      xNew := hd_PictureNumber( xNew, oCol:cPicture )
      IF xNew == NIL
         RETURN .F.
      ENDIF
   CASE HB_ISDATE( xOld )
      xNew := hd_ParseDate( cText )
      IF xNew == NIL
         RETURN .F.
      ENDIF
   CASE HB_ISLOGICAL( xOld )
      cText := Upper( AllTrim( cText ) )
      IF !( cText == "T" .OR. cText == "F" )
         RETURN .F.
      ENDIF
      xNew := cText == "T"
   OTHERWISE
      RETURN .F.
   ENDCASE
   IF HB_ISBLOCK( oCol:bValid ) .AND. Eval( oCol:bValid, xNew, Self, nCol ) == .F.
      RETURN .F.
   ENDIF
   xResult := Eval( oCol:block, xNew, Self, nCol )
   IF HB_ISLOGICAL( xNew ) .AND. !xNew .AND. HB_ISLOGICAL( xResult ) .AND. !xResult
      RETURN BrowseValue( oCol, Self, nCol ) == xNew
   ENDIF
   RETURN !( HB_ISLOGICAL( xResult ) .AND. !xResult )

METHOD EnableSearch( nColumn, bSearch, cHint ) CLASS HDBrowse

   ::lSearch := .T.
   ::nSearchColumn := hb_defaultValue( nColumn, 1 )
   ::bSearch := bSearch
   ::cSearchHint := hb_defaultValue( cHint, "Buscar..." )
   RETURN Self

METHOD Search( cText ) CLASS HDBrowse

   LOCAL n, nFound := 0, nOld := ::nCurrent, nCount := ::RowCount(), xValue
   LOCAL cPrefix

   IF !HB_ISCHAR( cText ) .OR. Empty( AllTrim( cText ) ) .OR. nCount == 0
      RETURN 0
   ENDIF
   cPrefix := Upper( AllTrim( cText ) )
   IF HB_ISBLOCK( ::bSearch )
      nFound := Eval( ::bSearch, Self, cPrefix )
   ELSEIF HB_ISNUMERIC( ::nSearchColumn ) .AND. ;
      ::nSearchColumn >= 1 .AND. ::nSearchColumn <= Len( ::aColumns )
      FOR n := 1 TO nCount
         ::GoTo( n )
         xValue := BrowseValue( ::aColumns[::nSearchColumn], Self, ::nSearchColumn )
         IF Left( Upper( AllTrim( hb_ValToStr( xValue ) ) ), Len( cPrefix ) ) == cPrefix
            nFound := n
            EXIT
         ENDIF
      NEXT
   ENDIF
   IF !HB_ISNUMERIC( nFound ) .OR. nFound < 1 .OR. nFound > nCount
      IF nOld >= 1 .AND. nOld <= nCount
         ::GoTo( nOld )
      ENDIF
      RETURN 0
   ENDIF
   ::GoTo( nFound )
   RETURN nFound

METHOD AddColumn( oColumn ) CLASS HDBrowse

   AAdd( ::aColumns, oColumn )

   RETURN oColumn

METHOD InsColumn( oColumn, nPos ) CLASS HDBrowse
   IF !HB_ISNUMERIC( nPos ) .OR. nPos < 1 .OR. nPos > Len( ::aColumns ) + 1
      RETURN NIL
   ENDIF
   ASize( ::aColumns, Len( ::aColumns ) + 1 )
   AIns( ::aColumns, nPos )
   ::aColumns[nPos] := oColumn
   RETURN oColumn

METHOD GoTo( nRow ) CLASS HDBrowse

   ::nCurrent := nRow

   RETURN nRow

METHOD SetColumn( nCol ) CLASS HDBrowse
   IF HB_ISNUMERIC( nCol ) .AND. nCol >= 1 .AND. nCol <= Len( ::aColumns )
      ::nColCurrent := nCol
   ENDIF
   RETURN ::nColCurrent

METHOD Navigate( cAction, nVisible, nFrom ) CLASS HDBrowse
   LOCAL nTarget := Iif( HB_ISNUMERIC( nFrom ) .AND. nFrom > 0, nFrom, ::nCurrent ), nCount := ::RowCount()
   IF nCount == 0
      RETURN 0
   ENDIF
   DO CASE
   CASE cAction == "down"
      nTarget++
   CASE cAction == "up"
      nTarget--
   CASE cAction == "pageDown"
      nTarget += Max( 1, nVisible - 1 )
   CASE cAction == "pageUp"
      nTarget -= Max( 1, nVisible - 1 )
   CASE cAction == "top"
      nTarget := 1
   CASE cAction == "bottom"
      nTarget := nCount
   ENDCASE
   ::GoTo( Max( 1, Min( nCount, nTarget ) ) )
   IF HB_ISBLOCK( ::bPosChange )
      Eval( ::bPosChange, Self )
   ENDIF
   RETURN ::nCurrent

METHOD RowCount() CLASS HDBrowse

   IF ::bRowcount != Nil
      RETURN Eval( ::bRowcount, Self )
   ENDIF

   RETURN 0

METHOD CalcRow() CLASS HDBrowse

   LOCAL i, aRet := Array(Len(::aColumns))

   FOR i := 1 TO Len( ::aColumns )
      aRet[i] := BrowseDisplayValue( ::aColumns[i], BrowseValue( ::aColumns[i], Self, i ) )
   NEXT

   RETURN hb_jsonEncode(aRet)

METHOD GetRow( nRow ) CLASS HDBrowse

   ::GoTo( nRow )

   RETURN ::CalcRow( nRow )

METHOD ToArray( arr ) CLASS HDBrowse

   LOCAL arr1, arr2, i, s

   IF arr == Nil
      arr := {}
   ENDIF

   Aadd( arr, "brw:" + ::objname )
   IF ::lSearch
      Aadd( arr, "srch:" + hb_defaultValue( ::cSearchHint, "Buscar..." ) )
   ENDIF
   IF !Empty( ::lHScroll )
      Aadd( arr, "hscroll:t" )
   ENDIF
   IF ::lNoBorder
      Aadd( arr, "noborder:1" )
   ENDIF
   IF !::lDispSep
      Aadd( arr, "nosep:1" )
   ENDIF
   IF ::sepColor != Nil
      Aadd( arr, "sepc:" + Iif( Valtype(::sepColor)=="C", ::sepColor, hd_ColorN2C(::sepColor) ) )
   ENDIF
   IF ::sepColorHdr != Nil
      Aadd( arr, "seph:" + Iif( Valtype(::sepColorHdr)=="C", ::sepColorHdr, hd_ColorN2C(::sepColorHdr) ) )
   ENDIF
   IF HB_ISBLOCK( ::bPosChange )
      Aadd( arr, "pos:1" )
   ENDIF
   IF HB_ISBLOCK( ::bRClick )
      Aadd( arr, "rclk:1" )
   ENDIF
   IF ::bClick != Nil
      Aadd( arr, "bcli:1" )
   ENDIF
   IF ::bLong != Nil
      Aadd( arr, "blong:1" )
   ENDIF
   IF ::nRowHeight > 0 .OR. ::RowTColor != Nil .OR. ::oRowStyle != Nil
      arr1 := {}
      IF ::nRowHeight > 0
         Aadd( arr1, "h:" + Ltrim(Str(::nRowHeight)) )
      ENDIF
      IF ::RowTColor != Nil
         Aadd( arr1, "ct:" + Iif( Valtype(::RowTColor)=="C", ::RowTColor, hd_ColorN2C(::RowTColor) ) )
      ENDIF
      IF ::oRowStyle != Nil
         IF Valtype( ::oRowStyle ) == "A"
            s := ""
            FOR i := 1 TO Len( ::oRowStyle )
               s += Iif( i>1, ",", "" ) + Iif( Empty(::oRowStyle[i]), "", Ltrim(Str(::oRowStyle[i]:id)) )
            NEXT
            Aadd( arr1, "stl:" + s )
         ELSE
            Aadd( arr1, "stl:" + Ltrim(Str(::oRowStyle:id)) )
         ENDIF
      ENDIF
      Aadd( arr, "row:" + hb_jsonEncode(arr1) )
   ENDIF
   IF !Empty( ::nHeadHeight )
      Aadd( arr, "hdh:"+Ltrim(Str(::nHeadHeight)) )
   ENDIF
   IF ::HeadBColor != Nil
      Aadd( arr, "hdcb:" + Iif( Valtype(::HeadBColor)=="C", ::HeadBColor, hd_ColorN2C(::HeadBColor) ) )
   ENDIF
   IF ::HeadTColor != Nil
      Aadd( arr, "hdct:" + Iif( Valtype(::HeadTColor)=="C", ::HeadTColor, hd_ColorN2C(::HeadTColor) ) )
   ENDIF
   IF !Empty( ::nFootHeight )
      Aadd( arr, "fth:"+Ltrim(Str(::nFootHeight)) )
   ENDIF
   IF ::FootBColor != Nil
      Aadd( arr, "ftcb:" + Iif( Valtype(::FootBColor)=="C", ::FootBColor, hd_ColorN2C(::FootBColor) ) )
   ENDIF
   IF ::FootTColor != Nil
      Aadd( arr, "ftct:" + Iif( Valtype(::FootTColor)=="C", ::FootTColor, hd_ColorN2C(::FootTColor) ) )
   ENDIF
   IF ::oFontHead != Nil
      Aadd( arr, "hdf:" + Ltrim(Str(::oFontHead:typeface)) + "/" + ;
            Ltrim(Str(::oFontHead:style)) + "/" + Ltrim(Str(::oFontHead:height)) )
   ENDIF

   arr1 := {}
   FOR i := 1 TO Len( ::aColumns )
      arr2 := { "w:" + Ltrim(Str(::aColumns[i]:nWidth)) }
      IF ::aColumns[i]:lEditable
         Aadd( arr2, "edit:1" )
      ENDIF
      IF HB_ISBLOCK( ::aColumns[i]:bColorBlock )
         Aadd( arr2, "color:1" )
      ENDIF
      IF HB_ISARRAY( ::aColumns[i]:aBitmaps )
         Aadd( arr2, "bmp:1" )
      ENDIF
      IF ::aColumns[i]:lBool
         Aadd( arr2, "bool:1" )
      ENDIF
      IF HB_ISBLOCK( ::aColumns[i]:bKeyDown )
         AAdd( arr2, "key:1" )
      ENDIF
      IF HB_ISBLOCK( ::aColumns[i]:bHeadClick )
         AAdd( arr2, "hclick:1" )
      ENDIF
      IF !Empty( ::aColumns[i]:cHead )
         Aadd( arr2, "hd:"+::aColumns[i]:cHead )
      ENDIF
      IF !Empty( ::aColumns[i]:cFoot )
         Aadd( arr2, "ft:"+::aColumns[i]:cFoot )
      ENDIF
      IF !Empty( ::aColumns[i]:nAlign )
         Aadd( arr2, "ali:"+Ltrim(Str(::aColumns[i]:nAlign)) )
      ENDIF
      IF !Empty( ::aColumns[i]:nHeadAlign )
         Aadd( arr2, "hali:"+Ltrim(Str(::aColumns[i]:nHeadAlign)) )
      ENDIF
      Aadd( arr1, arr2 )
   NEXT
   Aadd( arr, "col:" + hb_jsonEncode(arr1) )

   RETURN ::Super:ToArray( arr )

METHOD Refresh() CLASS HDBrowse

   RETURN hd_calljava_s_v( "adachg:" + ::objname + ":" )


CLASS HDBrwArray INHERIT HDBrowse

   METHOD New( cName, aArray, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick )
   METHOD RowCount()

ENDCLASS

METHOD New( cName, aArray, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick ) CLASS HDBrwArray

   ::Super:New( cName, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick )

   ::data := aArray
   ::cSourceType := "ARRAY"

   RETURN Self

METHOD RowCount() CLASS HDBrwArray
   RETURN Len( ::data )

#define BROWSE_BUFFER_SIZE   48

CLASS HDBrwDbf INHERIT HDBrowse

   DATA  nBufMax
   DATA  nBufSize  INIT  0
   DATA  nBufCurr  INIT  0
   DATA  aBuffer
   DATA  nRecno INIT 0
   DATA  nRecCount INIT 0
   DATA  lFilter   INIT .F.
   DATA  xFilter

   METHOD New( cName, cAlias, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick, xFilter )
   METHOD RowCount()
   METHOD GoTo( nRow )
   METHOD GetRow( nRow )
   METHOD Rebuild( xFilter )
   METHOD Refresh()
   METHOD RefreshRow( nRow )
   METHOD Search( cText )
   METHOD CellStyles( nRow, lSelected )
   METHOD EditInfo( nRow, nCol )
   METHOD EditValue( nRow, nCol, cText )

   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, cAlias, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick, xFilter ) CLASS HDBrwDbf

   ::Super:New( cName, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick )

   ::data := cAlias
   ::cSourceType := "DBF"

   IF !Empty( cAlias )
      ::Rebuild( xFilter )
   ENDIF

   RETURN Self

METHOD RowCount() CLASS HDBrwDbf
   IF ::cSourceType == "ARRAY"
      RETURN Len( ::data )
   ENDIF
   RETURN ::nRecCount

METHOD CellStyles( nRow, lSelected ) CLASS HDBrwDbf
   IF ::cSourceType == "ARRAY"
      RETURN ::Super:CellStyles( nRow, lSelected )
   ENDIF
   RETURN (::data)->( ::Super:CellStyles( nRow, lSelected ) )

METHOD EditInfo( nRow, nCol ) CLASS HDBrwDbf
   IF ::cSourceType == "ARRAY"
      RETURN ::Super:EditInfo( nRow, nCol )
   ENDIF
   RETURN (::data)->( ::Super:EditInfo( nRow, nCol ) )

METHOD EditValue( nRow, nCol, cText ) CLASS HDBrwDbf
   LOCAL lSaved
   IF ::cSourceType == "ARRAY"
      RETURN ::Super:EditValue( nRow, nCol, cText )
   ENDIF
   lSaved := (::data)->( ::Super:EditValue( nRow, nCol, cText ) )
   IF lSaved
      ::GetRow( nRow, .T. )
   ENDIF
   RETURN lSaved

METHOD Search( cText ) CLASS HDBrwDbf

   IF ::cSourceType == "ARRAY"
      RETURN ::Super:Search( cText )
   ENDIF
   RETURN (::data)->( ::Super:Search( cText ) )

METHOD GoTo( nRow ) CLASS HDBrwDbf

   IF !HB_ISNUMERIC( nRow ) .OR. nRow < 1 .OR. nRow > ::RowCount()
      RETURN 0
   ENDIF
   IF ::cSourceType == "ARRAY"
      RETURN ::nCurrent := nRow
   ENDIF
   IF ::lFilter
      (::data)->( dbGoTo( ::aBuffer[nRow,3] ) )
   ELSE
      IF (::data)->( Recno() ) != ::nRecno
         (::data)->( dbGoTo( ::nRecno ) )
      ENDIF
      IF nRow != ::nCurrent
         (::data)->( dbSkip( nRow - ::nCurrent ) )
      ENDIF
   ENDIF
   ::nCurrent := nRow
   ::nRecno := (::data)->( Recno() )

   RETURN nRow

METHOD GetRow( nRow, lUpd ) CLASS HDBrwDbf

   LOCAL i, sRet
   IF ::cSourceType == "ARRAY"
      IF ::GoTo( nRow ) == 0
         RETURN "[]"
      ENDIF
      RETURN ::CalcRow()
   ENDIF

   IF !HB_ISNUMERIC( nRow ) .OR. nRow < 1 .OR. nRow > ::nRecCount
      RETURN "[]"
   ENDIF
   IF ::lFilter
      IF Empty( lUpd ) .AND. ::aBuffer[nRow,2] != NIL
         RETURN ::aBuffer[nRow,2]
      ENDIF
      RETURN ::aBuffer[nRow,2] := (::data)->( ::Super:GetRow( nRow ) )
   ENDIF

   FOR i := 1 TO ::nBufSize
      IF ::aBuffer[i,1] == nRow
         IF Empty( lUpd ) .AND. ::aBuffer[i,2] != NIL
            RETURN ::aBuffer[i,2]
         ENDIF
         ::nBufCurr := i
         EXIT
      ENDIF
   NEXT
   IF i > ::nBufSize
      ::nBufCurr := (::nBufCurr % ::nBufMax) + 1
      IF ::nBufSize < ::nBufMax
         ::nBufSize ++
      ENDIF
   ENDIF
   sRet := (::data)->( ::Super:GetRow( nRow ) )
   ::aBuffer[::nBufCurr,1] := nRow
   ::aBuffer[::nBufCurr,2] := sRet

   RETURN sRet

METHOD Rebuild( xFilter ) CLASS HDBrwDbf

   LOCAL block, arr, nArr := 0

   ::xFilter := xFilter
   ::nBufSize := ::nBufCurr := 0
   ::lFilter := HB_ISCHAR( xFilter ) .AND. !Empty( xFilter )
   IF ::lFilter
      IF Empty( ::aColumns )
         ::aBuffer := NIL
         RETURN NIL
      ENDIF
      block := &( "{||" + xFilter + "}" )
      arr := {}
      (::data)->( dbGoTop() )
      DO WHILE !(::data)->( Eof() )
         IF (::data)->( Eval( block ) )
            nArr ++
            AAdd( arr, { nArr, NIL, (::data)->( Recno() ) } )
         ENDIF
         (::data)->( dbSkip( 1 ) )
      ENDDO
      ::aBuffer := arr
      ::nBufSize := ::nBufMax := ::nRecCount := nArr
      IF nArr > 0
         (::data)->( dbGoTo( arr[1,3] ) )
      ENDIF
   ELSE
      ::nBufMax := BROWSE_BUFFER_SIZE
      ::aBuffer := Array( ::nBufMax, 2 )
      (::data)->( dbGoTop() )
      ::nRecCount := (::data)->( Iif( OrdNumber() == 0, RecCount(), OrdKeyCount() ) )
   ENDIF
   ::nCurrent := Iif( ::nRecCount > 0, 1, 0 )
   ::nRecno := (::data)->( Recno() )

   RETURN NIL

METHOD Refresh() CLASS HDBrwDbf

   LOCAL nRow := ::nCurrent, nRecord := ::nRecno, nFound

   ::Rebuild( ::xFilter )
   IF ::nRecCount > 0
      IF ::lFilter
         nFound := AScan( ::aBuffer, {|aRow| aRow[3] == nRecord } )
         nRow := Iif( nFound > 0, nFound, 1 )
      ELSE
         nRow := Max( 1, Min( nRow, ::nRecCount ) )
      ENDIF
      ::GoTo( nRow )
   ENDIF
   RETURN ::Super:Refresh()

METHOD RefreshRow( nRow ) CLASS HDBrwDbf

   ::GetRow( Iif( nRow == NIL, ::nCurrent, nRow ), .T. )
   RETURN hd_calljava_s_v( "listrefr:" + ::objname + ":" )

METHOD ToArray( arr ) CLASS HDBrwDbf

   IF ::lFilter .AND. ::aBuffer == Nil
      ::Rebuild( ::xFilter )
   ENDIF
   RETURN ::Super:ToArray( arr )

/* Android browse with the HWGUI Edit entry point. */
CLASS HBrowse INHERIT HDBrwDbf
   METHOD New( cName, xSource, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick )
   METHOD Attach( xSource )
   METHOD Edit( nRow, nCol, cText )
   METHOD EditValue( nRow, nCol, cText )
   METHOD Refresh()
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, xSource, nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick ) CLASS HBrowse
   ::Super:New( cName, Iif( HB_ISARRAY( xSource ), NIL, xSource ), ;
      nWidth, nHeight, tcolor, bcolor, oFont, lHScroll, bClick )
   IF HB_ISARRAY( xSource )
      ::cSourceType := "ARRAY"
      ::data := xSource
      ::nCurrent := Iif( Len( xSource ) > 0, 1, 0 )
   ENDIF
   RETURN Self

METHOD Attach( xSource ) CLASS HBrowse
   ::cSourceType := Iif( HB_ISARRAY( xSource ), "ARRAY", "DBF" )
   ::data := xSource
   ::nCurrent := Iif( Empty( xSource ), 0, 1 )
   ::Refresh()
   RETURN Self

METHOD Edit( nRow, nCol, cText ) CLASS HBrowse
   RETURN ::Super:EditValue( nRow, nCol, cText )

METHOD EditValue( nRow, nCol, cText ) CLASS HBrowse
   RETURN ::Edit( nRow, nCol, cText )

METHOD Refresh() CLASS HBrowse
   IF ::cSourceType == "ARRAY"
      ::nCurrent := Iif( Len( ::data ) > 0, Max( 1, Min( ::nCurrent, Len( ::data ) ) ), 0 )
      RETURN hd_calljava_s_v( "adachg:" + ::objname + ":" )
   ENDIF
   IF Empty( ::data )
      ::nRecCount := ::nCurrent := ::nRecno := 0
      ::aBuffer := {}
      ::nBufSize := ::nBufCurr := 0
      RETURN hd_calljava_s_v( "adachg:" + ::objname + ":" )
   ENDIF
   RETURN ::Super:Refresh()

METHOD ToArray( arr ) CLASS HBrowse
   LOCAL n, nColumns, aStruct
   IF Len( ::aColumns ) == 0
      IF ::cSourceType == "ARRAY" .AND. Len( ::data ) > 0
         nColumns := Iif( HB_ISARRAY( ::data[ 1 ] ), Len( ::data[ 1 ] ), 1 )
         FOR n := 1 TO nColumns
            ::AddColumn( HDColumn():New( ;
               {|value, o, col| Iif( HB_ISARRAY( o:data[ o:nCurrent ] ), ;
                  Iif( value == NIL, o:data[ o:nCurrent, col ], ( o:data[ o:nCurrent, col ] := value ) ), ;
                  Iif( value == NIL, o:data[ o:nCurrent ], ( o:data[ o:nCurrent ] := value ) ) ) }, 0, "" ) )
         NEXT
      ELSEIF ::cSourceType == "DBF" .AND. !Empty( ::data ) .AND. Select( ::data ) != 0
         aStruct := (::data)->( dbStruct() )
         FOR n := 1 TO Len( aStruct )
            ::AddColumn( HColumn():New( aStruct[ n, 1 ], FieldWBlock( aStruct[ n, 1 ], Select( ::data ) ), ;
               aStruct[ n, 2 ], aStruct[ n, 3 ], aStruct[ n, 4 ], .F. ) )
         NEXT
      ENDIF
   ENDIF
   RETURN ::Super:ToArray( arr )


FUNCTION HDCompatInsertColumn( oBrowse, oColumn, nPos, xBitmap )
   IF HB_ISCHAR( xBitmap )
      oColumn:aBitmaps := { { {|value, selected| .T. }, xBitmap } }
   ENDIF
   RETURN oBrowse:InsColumn( oColumn, nPos )

FUNCTION HDCompatArrayBrowse( name, w, h, font, click, right, pos )
   LOCAL o := HBrowse():New( name, {}, w, h, NIL, NIL, font, .T., click )
   o:bRClick := right
   o:bPosChange := pos
   RETURN o
