/* Android exchanges UTF-8 with Harbour. Keep that codepage for the UI. */
#include "set.ch"

REQUEST HB_LANG_PT, HB_LANG_PT_BR
REQUEST HB_CODEPAGE_UTF8, HB_CODEPAGE_PTISO, HB_CODEPAGE_PT850, HB_CODEPAGE_UTF8EX
REQUEST DBFCDX, DBFNTX, DBFFPT, DBFDBT
REQUEST hb_DirExists, hb_DirCreate, hb_DateTime

STATIC s_cLocale := ""

FUNCTION hd_SetLocale( cLocale )
   LOCAL cLang := Lower( hb_defaultValue( cLocale, "" ) )

   s_cLocale := cLang
   IF Left( cLang, 2 ) == "pt"
      IF Left( cLang, 5 ) == "pt-br" .OR. Left( cLang, 5 ) == "pt_br"
         hb_langSelect( "pt_BR" )
      ELSE
         hb_langSelect( "pt" )
      ENDIF
      Set( _SET_DATEFORMAT, "dd/mm/yy" )
   ELSE
      hb_langSelect( "en" )
      Set( _SET_DATEFORMAT, "yyyy-mm-dd" )
   ENDIF
   RETURN s_cLocale

FUNCTION hd_IsPortuguese()
   RETURN Left( s_cLocale, 2 ) == "pt"

/* Pass a separate codepage to each RDD work area. Harbour translates between
 * the VM codepage and the table codepage on field reads and writes. */
FUNCTION hd_DbUseArea( lNew, cRDD, cFile, cAlias, lShared, lReadOnly, cCodepage, nConnection )
   IF !HB_ISCHAR( cCodepage ) .OR. !hb_cdpExists( cCodepage )
      RETURN .F.
   ENDIF
   RETURN dbUseArea( lNew, cRDD, cFile, cAlias, lShared, lReadOnly, cCodepage, nConnection )

FUNCTION hd_DbCreate( cFile, aStruct, cRDD, cCodepage )
   IF !HB_ISCHAR( cCodepage ) .OR. !hb_cdpExists( cCodepage )
      RETURN .F.
   ENDIF
   dbCreate( cFile, aStruct, cRDD, NIL, NIL, NIL, cCodepage )
   RETURN .T.

/* Accept decimal input and validate grouping when both separators occur. */
FUNCTION hd_ParseNumber( cText )
   LOCAL c := AllTrim( cText ), cSign := "", nComma, nDot
   IF Left( c, 1 ) == "-" .OR. Left( c, 1 ) == "+"
      cSign := Left( c, 1 )
      c := SubStr( c, 2 )
   ENDIF
   nComma := RAt( ",", c )
   nDot := RAt( ".", c )
   IF nComma > 0 .AND. nDot > 0
      IF nComma > nDot
         IF !hb_regexLike( "^[0-9]{1,3}([.][0-9]{3})+,[0-9]+$", c )
            RETURN NIL
         ENDIF
         c := StrTran( StrTran( c, ".", "" ), ",", "." )
      ELSE
         IF !hb_regexLike( "^[0-9]{1,3}(,[0-9]{3})+[.][0-9]+$", c )
            RETURN NIL
         ENDIF
         c := StrTran( c, ",", "" )
      ENDIF
   ELSEIF hd_IsPortuguese() .AND. nDot > 0 .AND. ;
         hb_regexLike( "^[0-9]{1,3}([.][0-9]{3})+$", c )
      c := StrTran( c, ".", "" )
   ELSE
      c := StrTran( c, ",", "." )
   ENDIF
   IF !hb_regexLike( "^([0-9]+([.][0-9]*)?|[.][0-9]+)$", c )
      RETURN NIL
   ENDIF
   RETURN Val( cSign + c )

/* Format numeric values with explicit decimal and grouping separators. */
FUNCTION hd_FormatNumber( nValue, nDecimals, lGrouping )
   LOCAL cValue, cInteger, cFraction := "", cSign := "", nDot, nPos
   nDecimals := Max( 0, Min( 15, hb_defaultValue( nDecimals, 0 ) ) )
   cValue := LTrim( Str( Abs( nValue ), 40, nDecimals ) )
   nDot := At( ".", cValue )
   IF nDot > 0
      cInteger := Left( cValue, nDot - 1 )
      cFraction := SubStr( cValue, nDot + 1 )
   ELSE
      cInteger := cValue
   ENDIF
   IF nValue < 0
      cSign := "-"
   ENDIF
   IF hb_defaultValue( lGrouping, .T. )
      FOR nPos := Len( cInteger ) - 3 TO 1 STEP -3
         cInteger := Stuff( cInteger, nPos + 1, 0, Iif( hd_IsPortuguese(), ".", "," ) )
      NEXT
   ENDIF
   RETURN cSign + cInteger + Iif( nDecimals > 0, Iif( hd_IsPortuguese(), ",", "." ) + cFraction, "" )

/* Harbour picture masks use a dot for the decimal position, including with @E. */
FUNCTION hd_PictureNumber( nValue, cPicture )
   LOCAL cMask := AllTrim( hb_defaultValue( cPicture, "" ) ), nSpace, nDot, nDecimals := 0, cFraction
   IF Empty( cMask )
      RETURN nValue
   ENDIF
   IF "*" $ Transform( nValue, cMask )
      RETURN NIL
   ENDIF
   IF Left( cMask, 1 ) == "@"
      nSpace := At( " ", cMask )
      cMask := Iif( nSpace > 0, LTrim( SubStr( cMask, nSpace + 1 ) ), "" )
   ENDIF
   IF !Empty( cMask )
      nDot := RAt( ".", cMask )
      IF nDot > 0
         cFraction := SubStr( cMask, nDot + 1 )
         nDecimals := Len( cFraction )
      ENDIF
      RETURN Round( nValue, nDecimals )
   ENDIF
   RETURN nValue

/* Dates entered in Brazil may omit separators and the century. */
FUNCTION hd_ParseDate( cText )
   LOCAL c := AllTrim( cText ), cDay, cMonth, cYear, nYear, nEpoch, cStamp, dValue
   IF Empty( c )
      RETURN SToD( "" )
   ENDIF
   IF hb_regexLike( "^[0-9]{4}-[0-9]{2}-[0-9]{2}$", c )
      cStamp := Left( c, 4 ) + SubStr( c, 6, 2 ) + Right( c, 2 )
   ELSE
      IF hb_regexLike( "^[0-9]{2}/[0-9]{2}/([0-9]{2}|[0-9]{4})$", c )
         c := StrTran( c, "/", "" )
      ENDIF
      IF !hb_regexLike( "^([0-9]{6}|[0-9]{8})$", c )
         RETURN NIL
      ENDIF
      cDay := Left( c, 2 )
      cMonth := SubStr( c, 3, 2 )
      cYear := SubStr( c, 5 )
      IF Len( cYear ) == 2
         nEpoch := Set( _SET_EPOCH )
         nYear := Int( nEpoch / 100 ) * 100 + Val( cYear )
         IF nYear < nEpoch
            nYear += 100
         ENDIF
         cYear := StrZero( nYear, 4 )
      ENDIF
      cStamp := cYear + cMonth + cDay
   ENDIF
   dValue := SToD( cStamp )
   RETURN Iif( Empty( dValue ) .OR. DToS( dValue ) != cStamp, NIL, dValue )
