STATIC PROCEDURE DemoDbfBrowse()
   LOCAL oDbBrowse
   LOCAL lDbReady := OpenDemoDbf()

   IF lDbReady
      BROWSE oDbBrowse DBF "DEMODBF" SIZE -1, 260
      oDbBrowse:lDispSep := .T.
      oDbBrowse:sepColor := 0x605040
      oDbBrowse:sepColorHdr := 0x907050
      oDbBrowse:EnableSearch( 2 )
      oDbBrowse:AddColumn( HDColumn():New( {|| DEMODBF->CODIGO }, 68, "Código" ) )
      oDbBrowse:AddColumn( HDColumn():New( {|| AllTrim( DEMODBF->DESCRICAO ) }, 0, "Descrição" ) )
      oDbBrowse:AddColumn( HDColumn():New( ;
         {|| Transform( DEMODBF->PRECO, "@E 999,999.99" ) }, 82, "Preço" ) )
   ELSE
      TEXTVIEW oDbBrowse TEXT "Não foi possível abrir o DBF de exemplo."
   ENDIF
   RETURN

STATIC FUNCTION OpenDemoDbf()
   LOCAL cFile := hd_HomeDir() + "produtos-demo.dbf"
   LOCAL aRow, bPrevious
   LOCAL lReady := .F.

   IF Used( "DEMODBF" )
      RETURN .T.
   ENDIF

   bPrevious := ErrorBlock( {|oError| Break( oError ) } )
   BEGIN SEQUENCE
      IF ! File( cFile )
         dbCreate( cFile, { { "CODIGO", "C", 8, 0 }, ;
            { "DESCRICAO", "C", 40, 0 }, { "PRECO", "N", 10, 2 } }, "DBFCDX" )
         dbUseArea( .T., "DBFCDX", cFile, "DEMODBF", .F., .F. )
         FOR EACH aRow IN { { "001", "Argamassa", 39.72 }, { "002", "Rejunte", 12.50 }, ;
            { "003", "Tinta branca", 89.90 }, { "004", "Rolo para pintura", 18.75 } }
            DEMODBF->( dbAppend() )
            DEMODBF->CODIGO := aRow[1]
            DEMODBF->DESCRICAO := aRow[2]
            DEMODBF->PRECO := aRow[3]
         NEXT
         DEMODBF->( dbCloseArea() )
      ENDIF
      dbUseArea( .T., "DBFCDX", cFile, "DEMODBF", .T., .T. )
      lReady := Used( "DEMODBF" )
   RECOVER
      IF Used( "DEMODBF" )
         DEMODBF->( dbCloseArea() )
      ENDIF
   END SEQUENCE
   ErrorBlock( bPrevious )

   RETURN lReady
