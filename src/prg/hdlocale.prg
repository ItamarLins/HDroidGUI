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
   ELSE
      c := StrTran( c, ",", "." )
   ENDIF
   IF !hb_regexLike( "^([0-9]+([.][0-9]*)?|[.][0-9]+)$", c )
      RETURN NIL
   ENDIF
   RETURN Val( cSign + c )

/* Harbour picture masks use a dot for the decimal position, even with @E. */
FUNCTION hd_PictureNumber( nValue, cPicture )
   LOCAL cMask := AllTrim( hb_defaultValue( cPicture, "" ) ), nSpace, nDot, nDecimals, cFormatted
   IF Empty( cMask )
      RETURN nValue
   ENDIF
   cFormatted := Transform( nValue, cMask )
   IF "*" $ cFormatted
      RETURN NIL
   ENDIF
   IF Left( cMask, 1 ) == "@"
      nSpace := At( " ", cMask )
      cMask := Iif( nSpace > 0, LTrim( SubStr( cMask, nSpace + 1 ) ), "" )
   ENDIF
   IF !Empty( cMask )
      nDot := RAt( ".", cMask )
      nDecimals := 0
      IF nDot > 0
         nDecimals := Len( SubStr( cMask, nDot + 1 ) ) - ;
            Len( hb_StrReplace( SubStr( cMask, nDot + 1 ), "9#$*", "" ) )
      ENDIF
      nValue := Round( nValue, nDecimals )
   ENDIF
   RETURN nValue
