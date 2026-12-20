#include "dbinfo.ch"

PROCEDURE Main()
   LOCAL cFile := hb_DirTemp() + "hd-cdp-" + hb_ntos( Int( Seconds() * 1000 ) ) + ".dbf"
   LOCAL cText := "ação", h, cHeader, nHeader, cBytes := Space( 4 ), nFailures := 0

   hb_cdpSelect( "UTF8" )
   hd_SetLocale( "pt-BR" )
   Check( hd_IsPortuguese(), "Português", @nFailures )
   Check( !hd_DbCreate( cFile, {}, "DBFCDX", "INVALID" ), "invalid codepage", @nFailures )
   Check( hd_DbCreate( cFile, { { "NAME", "C", 20, 0 } }, "DBFCDX", "PTISO" ), "create PTISO", @nFailures )
   Check( hd_DbUseArea( .T., "DBFCDX", cFile, "TST", .F., .F., "PTISO" ), "open PTISO", @nFailures )
   Check( TST->( dbInfo( DBI_CODEPAGE ) ) == "PTISO", "RDD codepage", @nFailures )
   TST->( dbAppend() )
   TST->NAME := cText
   TST->( dbCloseArea() )

   h := FOpen( cFile )
   cHeader := Space( 32 )
   FRead( h, @cHeader, 32 )
   nHeader := Asc( Substr( cHeader, 9, 1 ) ) + 256 * Asc( Substr( cHeader, 10, 1 ) )
   FSeek( h, nHeader + 1 )
   FRead( h, @cBytes, 4 )
   FClose( h )
   Check( cBytes == "a" + Chr( 231 ) + Chr( 227 ) + "o", "ISO bytes on disk", @nFailures )

   hd_DbUseArea( .T., "DBFCDX", cFile, "TST", .F., .T., "PTISO" )
   Check( AllTrim( TST->NAME ) == cText, "UTF-8 round trip", @nFailures )
   TST->( dbCloseArea() )
   FErase( cFile )
   OutStd( "Failures: " + hb_ntos( nFailures ) + hb_eol() )
   ErrorLevel( Iif( nFailures > 0, 1, 0 ) )
   RETURN

STATIC PROCEDURE Check( lOk, cName, nFailures )
   IF !lOk
      nFailures++
   ENDIF
   OutStd( Iif( lOk, "OK: ", "FAIL: " ) + cName + hb_eol() )
   RETURN
