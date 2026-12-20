#include "hdroidgui.ch"

STATIC s_oTabs, s_oUrl, s_oEmail, s_oPassword, s_oLoginStatus
STATIC s_oFilter, s_oMode, s_oBrowse, s_oStockStatus

FUNCTION HDroidMain( lFirst )
   LOCAL oWindow, oRoot, oScroll, oContent, oLogin, oStock, oButtons
   LOCAL oSignIn, oLan, oSearch, oScan, oPrevious, oNext, oSignOut

   HB_SYMBOL_UNUSED( lFirst )

   INIT WINDOW oWindow TITLE "SCI Android"
   BEGIN LAYOUT oRoot SIZE -1, -1
      BEGIN SCROLL oScroll
         BEGIN LAYOUT oContent
            SET oContent PADDING LEFT 12 TOP 8 RIGHT 12 BOTTOM 12
            BEGIN TABS s_oTabs ITEMS { "Acesso", "Estoque" } VALUE 1
               BEGIN LAYOUT oLogin
                  EDITBOX s_oUrl HINT "Endereço HTTPS do SCIWEB"
                  EDITBOX s_oEmail HINT "E-mail" INPUTTYPE "email"
                  EDITBOX s_oPassword HINT "Senha" PASSWORD
                  BUTTON oSignIn TEXT "Entrar" ON CLICK {|| SciSubmitLogin() }
                  BUTTON oLan TEXT "Permitir rede local" ON CLICK {|| hd_calljava_s_v( "app:sci-lan:" ) }
                  TEXTVIEW s_oLoginStatus
               END LAYOUT oLogin
               BEGIN LAYOUT oStock
                  COMBOBOX s_oMode ITEMS { "Descrição", "Código de barras" } VALUE 1
                  EDITBOX s_oFilter HINT "Pesquisar mercadoria"
                  BUTTON oSearch TEXT "Pesquisar" ON CLICK {|| hd_calljava_s_v( "app:sci-search:" + ;
                     hb_jsonEncode( { s_oMode:GetValue(), AllTrim( s_oFilter:GetText() ) } ) ) }
                  BUTTON oScan TEXT "Ler código com a câmera" ON CLICK {|| hd_calljava_s_v( "app:sci-scan:" ) }
                  TEXTVIEW s_oStockStatus
                  BROWSE s_oBrowse ARRAY {} SIZE -1, 300 HSCROLL
                  s_oBrowse:AddColumn( HDColumn():New( {|x, o| o:data[ o:nCurrent, 1 ] }, 72, "Código" ) )
                  s_oBrowse:AddColumn( HDColumn():New( {|x, o| o:data[ o:nCurrent, 2 ] }, 160, "Descrição" ) )
                  s_oBrowse:AddColumn( HDColumn():New( {|x, o| o:data[ o:nCurrent, 3 ] }, 75, "Saldo", NIL, 2, 2 ) )
                  s_oBrowse:AddColumn( HDColumn():New( {|x, o| o:data[ o:nCurrent, 4 ] }, 105, "À vista", NIL, 2, 2 ) )
                  BEGIN LAYOUT oButtons HORIZONTAL
                     BUTTON oPrevious TEXT "Anterior" SIZE 0, -2 ON CLICK {|| hd_calljava_s_v( "app:sci-page:-1" ) }
                     BUTTON oNext TEXT "Próxima" SIZE 0, -2 ON CLICK {|| hd_calljava_s_v( "app:sci-page:1" ) }
                  END LAYOUT oButtons
                  BUTTON oSignOut TEXT "Sair" ON CLICK {|| hd_calljava_s_v( "app:sci-logout:" ) }
               END LAYOUT oStock
            END TABS s_oTabs
         END LAYOUT oContent
      END SCROLL oScroll
   END LAYOUT oRoot
   ACTIVATE WINDOW oWindow

   RETURN oWindow

STATIC FUNCTION SciSubmitLogin()
   LOCAL cData := hb_jsonEncode( { AllTrim( s_oUrl:GetText() ), ;
      AllTrim( s_oEmail:GetText() ), s_oPassword:GetText() } )

   s_oPassword:SetText( "" )
   hd_calljava_s_v( "app:sci-login:" + cData )

   RETURN NIL

FUNCTION SciInitUrl( cUrl )
   s_oUrl:SetText( cUrl )
   RETURN ""

FUNCTION SciLoginStatus( cMessage )
   s_oLoginStatus:SetText( cMessage )
   RETURN ""

FUNCTION SciStockStatus( cMessage )
   s_oStockStatus:SetText( cMessage )
   RETURN ""

FUNCTION SciSetSession( cName )
   s_oBrowse:data := {}
   s_oBrowse:GoTo( 1 )
   s_oBrowse:Refresh()
   s_oStockStatus:SetText( "" )
   s_oTabs:SetValue( Iif( Empty( cName ), 1, 2 ) )
   RETURN ""

FUNCTION SciScannedCode( cCode )
   s_oMode:SetValue( 2 )
   s_oFilter:SetText( cCode )
   RETURN ""

FUNCTION SciStockRows( cJson )
   LOCAL aRows

   IF hb_jsonDecode( cJson, @aRows ) > 0 .AND. HB_ISARRAY( aRows )
      s_oBrowse:data := aRows
      s_oBrowse:GoTo( 1 )
      s_oBrowse:Refresh()
   ENDIF

   RETURN ""
