STATIC PROCEDURE DemoDbfBrowse()
   LOCAL oDbBrowse
   LOCAL lDbReady := OpenDemoDbf()

   IF lDbReady
      SET DATE FORMAT TO "dd/mm/yy"
      SET EPOCH TO Year( Date() ) - 90
      SET CENTURY OFF
      hd_SetLocale( "pt-BR" ) // Demonstração em português, independentemente do Android.
      dbSelectArea( "DEMODBF" )
      @ 3,80 BROWSE oDbBrowse DATABASE SIZE -1, 260 ;
         ON POSCHANGE {|| NIL } ON RIGHTCLICK {|o,nLine,nCol| NIL }
      oDbBrowse:lDispSep := .T.
      oDbBrowse:sepColor := 0x605040
      oDbBrowse:sepColorHdr := 0x907050
      oDbBrowse:EnableSearch( 2 )
      ADD COLUMN {|| DEMODBF->CODIGO } TO oDbBrowse HEADER "Código" LENGTH 8 ;
         JUSTIFY LINE DT_LEFT JUSTIFY HEAD DT_CENTER
      ADD COLUMN {|| AllTrim( DEMODBF->DESCRICAO ) } TO oDbBrowse HEADER "Descrição" ;
         JUSTIFY LINE DT_LEFT JUSTIFY HEAD DT_CENTER ;
         COLORBLOCK {|o,n,c| { 0xE0E0E0, Iif( n == 2, 0x403020, 0x303030 ), 0xFFFFFF, 0x805020 } }
      ADD COLUMN FieldBlock( "PRECO" ) TO oDbBrowse HEADER "Preço" LENGTH 10 ;
         EDITABLE JUSTIFY LINE DT_RIGHT JUSTIFY HEAD DT_CENTER ;
         VALID {|x| x >= 0 } ;
         BHEADCLICK {|o,nCol| hd_MsgInfo( "Coluna " + hb_ntos( nCol ) ) }
      ADD COLUMN {|| DEMODBF->PRECO } TO oDbBrowse HEADER "Estado" LENGTH 9
      oDbBrowse:aColumns[4]:aBitmaps := { { {|v| v > 0 }, "$$hd_action_save" }, ;
         { {|v| v <= 0 }, "$$hd_action_delete" } }
      ADD COLUMN FieldBlock( "VALIDADE" ) TO oDbBrowse HEADER "Validade" LENGTH 12 ;
         EDITABLE JUSTIFY LINE DT_CENTER JUSTIFY HEAD DT_CENTER ;
         VALID {|x| Empty( x ) .OR. x >= SToD( "20200101" ) }
      ADD COLUMN FieldBlock( "ATIVO" ) TO oDbBrowse HEADER "Ativo" TYPE "L" LENGTH 6 ;
         EDITABLE JUSTIFY LINE DT_CENTER JUSTIFY HEAD DT_CENTER
      oDbBrowse:aColumns[3]:cPicture := "@E 999,999.99"
   ELSE
      TEXTVIEW oDbBrowse TEXT "Não foi possível abrir o DBF de exemplo."
   ENDIF
   RETURN

STATIC FUNCTION OpenDemoDbf()
   LOCAL cFile := hd_HomeDir() + "produtos-demo-ptiso-v2.dbf"
   LOCAL aRow, bPrevious
   LOCAL lReady := .F.

   IF Used( "DEMODBF" )
      RETURN .T.
   ENDIF

   bPrevious := ErrorBlock( {|oError| Break( oError ) } )
   BEGIN SEQUENCE
      IF ! File( cFile )
         dbCreate( cFile, { { "CODIGO", "C", 8, 0 }, ;
            { "DESCRICAO", "C", 40, 0 }, { "PRECO", "N", 10, 2 }, ;
            { "VALIDADE", "D", 8, 0 }, { "ATIVO", "L", 1, 0 } }, "DBFCDX", NIL, NIL, NIL, "PTISO" )
         dbUseArea( .T., "DBFCDX", cFile, "DEMODBF", .F., .F., "PTISO" )
         FOR EACH aRow IN { { "001", "Argamassa", 39.72 }, { "002", "Rejunte", 12.50 }, ;
            { "003", "Tinta branca", 89.90 }, { "004", "Rolo para pintura", 18.75 } }
            DEMODBF->( dbAppend() )
            DEMODBF->CODIGO := aRow[1]
            DEMODBF->DESCRICAO := aRow[2]
            DEMODBF->PRECO := aRow[3]
            DEMODBF->VALIDADE := Date() + 30
            DEMODBF->ATIVO := .T.
         NEXT
         DEMODBF->( dbCloseArea() )
      ENDIF
      dbUseArea( .T., "DBFCDX", cFile, "DEMODBF", .T., .F., "PTISO" )
      lReady := Used( "DEMODBF" )
   RECOVER
      IF Used( "DEMODBF" )
         DEMODBF->( dbCloseArea() )
      ENDIF
   END SEQUENCE
   ErrorBlock( bPrevious )

   RETURN lReady
