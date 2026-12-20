STATIC s_oRestBrowse, s_oRestStatus, s_oRestUrl

STATIC PROCEDURE DemoRestBrowse()
   LOCAL oLoad, oLan

   EDITBOX s_oRestUrl HINT "URL HTTPS da API"
   BUTTON oLoad TEXT "Consultar" ON CLICK {|| hd_calljava_s_v( "app:rest:" + s_oRestUrl:GetText() ) }
   BUTTON oLan TEXT "Permitir rede local" ON CLICK {|| hd_calljava_s_v( "app:lan:" ) }
   TEXTVIEW s_oRestStatus TEXT "Informe a URL e toque em Consultar."
   BROWSE s_oRestBrowse ARRAY {} SIZE -1, 260
   s_oRestBrowse:EnableSearch( 2 )
   s_oRestBrowse:AddColumn( HDColumn():New( {|x, o| o:data[ o:nCurrent, 1 ] }, 68, "Código" ) )
   s_oRestBrowse:AddColumn( HDColumn():New( {|x, o| o:data[ o:nCurrent, 2 ] }, 0, "Descrição" ) )
   s_oRestBrowse:AddColumn( HDColumn():New( {|x, o| o:data[ o:nCurrent, 3 ] }, 82, "Preço" ) )
   RETURN

FUNCTION DemoRestEnabled()
   RETURN "1"

FUNCTION DemoRestUrl( cUrl )
   s_oRestUrl:SetText( cUrl )
   RETURN ""

FUNCTION DemoRestStatus( cMessage )
   s_oRestStatus:SetText( cMessage )
   RETURN ""

FUNCTION DemoRestRows( cJson )
   LOCAL aRows

   IF hb_jsonDecode( cJson, @aRows ) > 0 .AND. HB_ISARRAY( aRows )
      s_oRestBrowse:data := aRows
      s_oRestBrowse:GoTo( 1 )
      s_oRestBrowse:Refresh()
      s_oRestStatus:SetText( hb_ntos( Len( aRows ) ) + " produto(s)." )
   ENDIF

   RETURN ""
