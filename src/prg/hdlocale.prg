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
