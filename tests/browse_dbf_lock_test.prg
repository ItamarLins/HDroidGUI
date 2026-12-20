#include "hbclass.ch"

REQUEST DBFCDX

CLASS HDGUIObject
ENDCLASS

CLASS HDWidget INHERIT HDGUIObject
   DATA objName, oFont
   METHOD New( cName, cText, nWidth, nHeight, tColor, bColor, oFont )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, cText, nWidth, nHeight, tColor, bColor, oFont ) CLASS HDWidget
   HB_SYMBOL_UNUSED( cText )
   HB_SYMBOL_UNUSED( nWidth )
   HB_SYMBOL_UNUSED( nHeight )
   HB_SYMBOL_UNUSED( tColor )
   HB_SYMBOL_UNUSED( bColor )
   ::objName := cName
   ::oFont := oFont
   RETURN Self

METHOD ToArray( arr ) CLASS HDWidget
   RETURN arr

FUNCTION hd_calljava_s_v( cCommand )
   HB_SYMBOL_UNUSED( cCommand )
   RETURN NIL

FUNCTION hd_ColorN2C( nColor )
   HB_SYMBOL_UNUSED( nColor )
   RETURN "#000000"

PROCEDURE Main( cMode, cFile )
   LOCAL oBrowse, lSaved, nStart := Seconds()
   DO CASE
   CASE cMode == "create"
      dbCreate( cFile, { { "ID", "N", 8, 0 } }, "DBFCDX" )
      dbUseArea( .T., "DBFCDX", cFile, "TST", .T., .F. )
      TST->( dbAppend() )
      TST->ID := 7
      TST->( dbCommit() )
   CASE cMode == "hold"
      dbUseArea( .T., "DBFCDX", cFile, "TST", .T., .F. )
      TST->( dbGoTop() )
      IF !TST->( dbRLock() )
         ErrorLevel( 1 )
         RETURN
      ENDIF
      OutStd( "LOCKED" + hb_eol() )
      DO WHILE !File( cFile + ".release" ) .AND. ( ( Seconds() - nStart + 86400 ) % 86400 ) < 15
         hb_idleSleep( 0.05 )
         IF !File( cFile )
            EXIT
         ENDIF
      ENDDO
      TST->( dbRUnlock() )
   OTHERWISE
      dbUseArea( .T., "DBFCDX", cFile, "TST", .T., .F. )
      oBrowse := HDBrwDbf():New( "TEST", "TST" )
      oBrowse:AddColumn( HDColumn():New( FieldBlock( "ID" ), 80, "ID" ) )
      oBrowse:aColumns[1]:lEditable := .T.
      IF cMode == "owned"
         IF !TST->( dbRLock() )
            ErrorLevel( 1 )
            RETURN
         ENDIF
      ENDIF
      lSaved := oBrowse:EditValue( 1, 1, "42" )
      IF cMode == "owned"
         IF !lSaved .OR. AScan( TST->( dbRLockList() ), RecNo() ) == 0
            ErrorLevel( 1 )
         ENDIF
         TST->( dbRUnlock() )
      ELSEIF cMode == "blocked"
         IF lSaved .OR. TST->ID != 7
            ErrorLevel( 1 )
         ENDIF
      ELSEIF !lSaved .OR. TST->ID != 42 .OR. Len( TST->( dbRLockList() ) ) != 0
         ErrorLevel( 1 )
      ENDIF
   ENDCASE
   IF Used( "TST" )
      TST->( dbCloseArea() )
   ENDIF
   RETURN
