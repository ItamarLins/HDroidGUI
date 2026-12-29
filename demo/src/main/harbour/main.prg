#include "hdroidgui.ch"
#include "hbver.ch"
#include "dbinfo.ch"

STATIC s_oScanResult, s_oScanStatus, s_oDemoLocation

#include "browse_rest.prg"
#include "browse_dbf.prg"
#include "form-produto.prg"


FUNCTION HDroidMain( lFirst )

   LOCAL oWindow, oRoot, oScroll, oForm, oTabs, oPage, oDetails, oAbout, oSvg
   LOCAL oFade, oFadeShow, oFadeHide, oLevel, oSearch
   LOCAL oEmail, oStatus, oCombo, oSwitch, oRadio, oSlider, oProgress, oDate, oTime, oButton

   LOCAL oScanGtin, oScanQr, oScanPage, oDbPage, oRestPage, oGetPage, oActionsPage, oXmlPage, oBanksPage, oPanelPage, oSidePage, oDrawerPage, oTreePage, oScrollPage, oMediaPage, oWebPage, oGpsPage

   HB_SYMBOL_UNUSED( lFirst )

   hd_cpFromAsset( "levels.svg", "levels.svg" )
   hd_cpFromAsset( "test-video.mp4", "test-video.mp4" )
   INIT WINDOW oWindow TITLE "HDroidGUI"
   BEGIN LAYOUT oRoot SIZE -1, -1
      BEGIN SCROLL oScroll
         BEGIN LAYOUT oForm
            SET oForm PADDING LEFT 16 TOP 12 RIGHT 16 BOTTOM 16
            TEXTVIEW oStatus TEXT "Harbour no Android"
            BEGIN TABS oTabs ITEMS { "Controles", "GET", "Panel", "Lateral", "Menu", "DBF local", "Bancos", "API HTTPS", "Ações", "XML e CSS", "TreeView", "Rolagem", "GTIN / QR", "Mídia", "WebView", "GPS", "Sobre" } VALUE 1 DRAGGABLE ;
               ON REORDER {|o, nFrom, nTo| oStatus:SetText( "Aba " + hb_ntos(nFrom) + " movida para " + hb_ntos(nTo) ) }
               BEGIN LAYOUT oPage
                  TEXTVIEW oFade TEXT "Visibilidade animada"
                  BUTTON oFadeShow TEXT "Mostrar" ON CLICK {|| oFade:Show( 250 ) }
                  BUTTON oFadeHide TEXT "Ocultar" ON CLICK {|| oFade:Hide( 250 ) }
                  EDITBOX oEmail HINT "E-mail" INPUTTYPE "email"
                  COMBOBOX oCombo ITEMS { "Primeiro item", "Segundo item" } VALUE 1 ;
                     ON CHANGE { |o, n| oStatus:SetText( "Item " + hb_ntos( n ) ) }
                  SWITCH oSwitch TEXT "Ativo" VALUE .T.
                  RADIOGROUP oRadio ITEMS { "Opção A", "Opção B" } VALUE 1
                  SEARCHVIEW oSearch HINT "Pesquisar" ;
                     ON CHANGE {|o, cText| oStatus:SetText( cText ) } ;
                     ON SUBMIT {|o, cText| oStatus:SetText( "Busca: " + cText ) }
                  LEVELBAR oLevel MIN 0 MAX 100 VALUE 25 WARNING 70 CRITICAL 90
                  SLIDER oSlider MAX 100 VALUE 25 ;
                     ON CHANGE { |o, n| oProgress:SetValue( n ), oLevel:SetValue( n ) }
                  PROGRESSBAR oProgress MAX 100 VALUE 25
                  DATEPICKER oDate TEXT "Escolher data"
                  TIMEPICKER oTime TEXT "Escolher hora"
                  BUTTON oButton TEXT "Mostrar valores" ;
                     ON CLICK {|| hd_MsgInfo( hb_ntos( oCombo:GetValue() ) + " / " + ;
                     hb_ntos( oRadio:GetValue() ) + " / " + oDate:GetValue() + " " + oTime:GetValue() ) }
               END LAYOUT oPage
               BEGIN LAYOUT oGetPage
                  DemoGet()
               END LAYOUT oGetPage
               BEGIN LAYOUT oPanelPage
                  DemoPanels()
               END LAYOUT oPanelPage
               BEGIN LAYOUT oSidePage
                  DemoSidePanel()
               END LAYOUT oSidePage
               BEGIN LAYOUT oDrawerPage
                  DemoDrawer()
               END LAYOUT oDrawerPage
               BEGIN LAYOUT oDbPage
                  DemoDbfBrowse()
               END LAYOUT oDbPage
               BEGIN LAYOUT oBanksPage
                  DemoDbCheck()
               END LAYOUT oBanksPage
               BEGIN LAYOUT oRestPage
                  DemoRestBrowse()
               END LAYOUT oRestPage
               BEGIN LAYOUT oActionsPage
                  DemoActions()
               END LAYOUT oActionsPage
               BEGIN LAYOUT oXmlPage
                  DemoFormXml()
               END LAYOUT oXmlPage
               BEGIN LAYOUT oTreePage
                  DemoTree()
               END LAYOUT oTreePage
               BEGIN LAYOUT oScrollPage
                  DemoScrollAxes()
               END LAYOUT oScrollPage
               BEGIN LAYOUT oScanPage
                  BUTTON oScanGtin TEXT "Ler GTIN" ON CLICK {|| hd_calljava_s_v( "app:scan-gtin:" ) }
                  BUTTON oScanQr TEXT "Ler QR Code" ON CLICK {|| hd_calljava_s_v( "app:scan-qr:" ) }
                  TEXTVIEW s_oScanStatus TEXT "Toque para iniciar a leitura."
                  TEXTVIEW s_oScanResult TEXT ""
               END LAYOUT oScanPage
               BEGIN LAYOUT oMediaPage
                  DemoMedia()
               END LAYOUT oMediaPage
               BEGIN LAYOUT oWebPage
                  DemoWebView()
               END LAYOUT oWebPage
               BEGIN LAYOUT oGpsPage
                  DemoGps()
               END LAYOUT oGpsPage
               BEGIN LAYOUT oDetails
                  TEXTVIEW oAbout TEXT DemoAboutInfo()
                  IMAGEVIEW oSvg URI "levels.svg" SIZE 240,120
               END LAYOUT oDetails
            END TABS oTabs
         END LAYOUT oForm
      END SCROLL oScroll
   END LAYOUT oRoot
   ACTIVATE WINDOW oWindow

   RETURN oWindow

STATIC FUNCTION DemoAboutInfo()
   RETURN hd_Version() + Chr( 10 ) + ;
      "Harbour: " + hb_Version( HB_VERSION_HARBOUR ) + Chr( 10 ) + ;
      "Última entrada do Harbour: " + hb_Version( HB_VERSION_CHANGELOG_LAST ) + Chr( 10 ) + ;
      "ID do ChangeLog Harbour: " + hb_Version( HB_VERSION_CHANGELOG_ID ) + Chr( 10 ) + ;
      "Máquina virtual Harbour: " + hb_Version( HB_VERSION_CPU ) + " / " + ;
      hb_ntos( hb_Version( HB_VERSION_BITWIDTH ) ) + " bits" + Chr( 10 ) + ;
      "Compilador: " + hb_Version( HB_VERSION_COMPILER ) + Chr( 10 ) + ;
      "Interface: Kotlin / controles nativos Android" + Chr( 10 ) + ;
      hd_calljava_s_s( "", "getDeviceInfo" )

STATIC PROCEDURE DemoGet()
   LOCAL cNome := "Produto demo", cCodigo := "123456", nPreco := 15.90
   LOCAL cInline := "Toque para editar", oInline, oStack, oStackPrev, oStackNext
   LOCAL oStackFirst, oStackSecond, oStackThird
   LOCAL lEditar := .F., lAtivo := .F., nStatus := 1, nVisibilidade := 1
   LOCAL oNome, oCodigo, oPreco, oAtivo, oStatus, oVisibilidade
   LOCAL oPermitir, oRefresh, oMostrar, oInfo, oGrupo, oQuantidade
   LOCAL nQuantidade := 12, upd := 12, d1 := Date()

   EDITABLELABEL oInline VAR cInline SIZE -1,48 ;
      VALID {|cValor| !Empty(cValor) }
   BEGIN TABS oStack ITEMS { "Primeira", "Segunda", "Terceira" } HIDE TABS
      BEGIN PAGE "Primeira" OF oStack
         TEXTVIEW oStackFirst TEXT "Página 1"
      END PAGE OF oStack
      BEGIN PAGE "Segunda" OF oStack
         TEXTVIEW oStackSecond TEXT "Página 2"
      END PAGE OF oStack
      BEGIN PAGE "Terceira" OF oStack
         TEXTVIEW oStackThird TEXT "Página 3"
      END PAGE OF oStack
   END TABS oStack
   BUTTON oStackPrev TEXT "Página anterior" ON CLICK {|| oStack:PreviousPage() }
   BUTTON oStackNext TEXT "Próxima página" ON CLICK {|| oStack:NextPage() }
   GET oNome VAR cNome HINT "Nome" PICTURE "@!" ;
      VALID {|cValor| DemoGetValid( !Empty( cValor ), oInfo, "Informe o nome." ) }
   GET oCodigo VAR cCodigo HINT "Código" PICTURE "@R 999-999" INPUTTYPE "number" ;
      WHEN {|| DemoGetValid( lEditar, oInfo, "Toque em Liberar código para editar." ) } ;
      VALID {|cValor| DemoGetValid( Len( AllTrim( cValor ) ) == 6, oInfo, "Informe seis dígitos." ) }
   GET oPreco VAR nPreco HINT "Preço" PICTURE "@E 999,999.99" ;
      VALID {|nValor| DemoGetValid( nValor > 0, oInfo, "O preço deve ser maior que zero." ) }
   @ 0,0 GET CHECKBOX oAtivo VAR lAtivo CAPTION "Produto ativo" ;
      WHEN {|| DemoGetValid( lEditar, oInfo, "Toque em Liberar código para editar." ) }
   @ 0,0 GET COMBOBOX oStatus VAR nStatus ITEMS { "Rascunho", "Liberado", "Bloqueado" } ;
      WHEN {|| DemoGetValid( lEditar, oInfo, "Toque em Liberar código para editar." ) } ;
      VALID {|nValor| DemoGetValid( nValor > 1, oInfo, "Escolha um status diferente de Rascunho." ) }
   BEGIN GROUPBOX oGrupo CAPTION "Quantidade e visibilidade" SIZE -1, -2
      @ 0,0 GET UPDOWN oQuantidade VAR nQuantidade RANGE 0,999 ;
         VALID {|nValor| DemoGetValid( nValor >= 0 .AND. nValor <= 999, oInfo, "Quantidade inválida." ) }
      GET RADIOGROUP oVisibilidade VAR nVisibilidade ITEMS { "Público", "Privado" } ;
         VALID {|nValor| DemoGetValid( nValor >= 1 .AND. nValor <= 2, oInfo, "Selecione uma visibilidade válida." ) }
   END GROUPBOX oGrupo
   BUTTON oPermitir TEXT "Liberar código" ON CLICK {|| lEditar := .T., oInfo:SetText( "Código liberado." ) }
   BUTTON oRefresh TEXT "Alterar variáveis e atualizar" ON CLICK {|| cNome := "Novo produto", ;
      cCodigo := "987654", nPreco := 29.75, lAtivo := .T., nStatus := 2, ;
      nVisibilidade := 1, oNome:Refresh(), oCodigo:Refresh(), oPreco:Refresh(), ;
      nQuantidade := 20, oQuantidade:Refresh(), ;
      oAtivo:Refresh(), oStatus:Refresh(), oVisibilidade:Refresh() }
   BUTTON oMostrar TEXT "Mostrar valores" ON CLICK {|| oInfo:SetText( cNome + " · " + cCodigo + ;
      " · R$ " + AllTrim( Transform( nPreco, "@E 999,999.99" ) ) + ;
      " · Ativo: " + Iif( lAtivo, "Sim", "Não" ) + " · Status: " + ;
      hb_ntos( nStatus ) + " · Visibilidade: " + hb_ntos( nVisibilidade ) + ;
      " · Quantidade: " + hb_ntos( nQuantidade ) ) }
   TEXTVIEW oInfo TEXT "GET de texto, checkbox, combo e radiogrupo: teste WHEN, VALID e Refresh()."

   RETURN

STATIC FUNCTION DemoGetValid( lOk, oInfo, cError )
   IF !lOk
      oInfo:SetText( cError )
   ENDIF
   RETURN lOk

STATIC PROCEDURE DemoActions()
   LOCAL oBar, oAdd, oEdit, oDelete, oToggle, oActionsInfo
   LOCAL oNormal, oPressed, oFocused
   LOCAL lEnabled := .T.

   INIT STYLE oNormal COLORS 0x805020, 0x603810 ORIENT 1 TEXTCOLOR 0xffffff
   INIT STYLE oPressed COLORS 0x502808 ORIENT 1 TEXTCOLOR 0xffffff
   INIT STYLE oFocused COLORS 0xa07038 ORIENT 1 TEXTCOLOR 0xffffff

   TEXTVIEW oActionsInfo TEXT "Selecione uma ação."
   BEGIN TOOLBAR oBar
      OWNERBUTTON oAdd TEXT "Incluir" ICON "add" TOOLTIP "Incluir produto" ;
         HSTYLES oNormal, oPressed, oFocused ;
         ON CLICK {|| oActionsInfo:SetText( "Incluir" ) }
      OWNERBUTTON oEdit TEXT "Alterar" ICON "edit" ;
         ON CLICK {|| oActionsInfo:SetText( "Alterar" ) }
      OWNERBUTTON oDelete TEXT "Excluir" ICON "delete" ;
         ON CLICK {|| oActionsInfo:SetText( "Excluir" ) }
   END TOOLBAR oBar
   BUTTON oToggle TEXT "Alternar exclusão" ON CLICK {|| lEnabled := !lEnabled, oDelete:SetEnabled( lEnabled ) }
   RETURN

STATIC PROCEDURE DemoFormXml()
   LOCAL cNome := "Produto demo", nPreco := 15.90, lAtivo := .T., nStatus := 1
   LOCAL hBindings := {=>}, hControls, oXmlInfo
   TEXTVIEW oXmlInfo TEXT "Formulário XML com regras Harbour."
   hBindings["oTab"] := { "change" => {|oTab, nPagina| oXmlInfo:SetText( "Aba " + hb_ntos( nPagina ) ) } }
   hBindings["nome"] := { "value" => {|x, lWrite| Iif( x != NIL .OR. hb_defaultValue( lWrite, .F. ), cNome := x, cNome ) }, ;
      "valid" => {|x| !Empty( x ) } }
   hBindings["preco"] := { "value" => {|x, lWrite| Iif( x != NIL .OR. hb_defaultValue( lWrite, .F. ), nPreco := x, nPreco ) }, ;
      "when" => {|| lAtivo }, "valid" => {|x| x > 0 } }
   hBindings["ativo"] := { "value" => {|x, lWrite| Iif( x != NIL .OR. hb_defaultValue( lWrite, .F. ), lAtivo := x, lAtivo ) } }
   hBindings["status"] := { "value" => {|x, lWrite| Iif( x != NIL .OR. hb_defaultValue( lWrite, .F. ), nStatus := x, nStatus ) } }
   hBindings["mostrar"] := { "click" => {|| oXmlInfo:SetText( cNome + " / " + hb_ntos( nPreco ) ) } }
   hControls := FormProduto( hBindings )
   IF hControls == NIL
      oXmlInfo:SetText( "Falha ao criar formulário XML." )
   ENDIF
   RETURN

STATIC PROCEDURE DemoDbCheck()
   LOCAL oServer, oFile, oAlias, oLocal, oRemote, oResult, oSqlMix
   LOCAL oPgTest, cPgHost := "", cPgDatabase := "", cPgUser := "", cPgPassword := ""
   EDITBOX oServer HINT "Servidor Leto: //host:2812/"
   EDITBOX oFile HINT "DBF remoto para leitura (opcional)"
   EDITBOX oAlias HINT "Alias SQLite exclusivo de teste (opcional)"
   TEXTVIEW oResult TEXT "Execute os testes quando desejar."
   GET oPgHost VAR cPgHost HINT "PostgreSQL: host"
   GET oPgDatabase VAR cPgDatabase HINT "Banco PostgreSQL"
   GET oPgUser VAR cPgUser HINT "Usuário PostgreSQL"
   GET oPgPassword VAR cPgPassword HINT "Senha PostgreSQL" PASSWORD
   BUTTON oPgTest TEXT "Testar PostgreSQL" ON CLICK {|| oResult:SetText( ;
      DemoPgCheck( cPgHost, cPgDatabase, cPgUser, cPgPassword ) ) }
   BUTTON oSqlMix TEXT "Verificar SQLMIX" ON CLICK {|| oResult:SetText( DemoSqlMixCheck() ) }
   BUTTON oLocal TEXT "Testar DBF local" ON CLICK {|| oResult:SetText( hd_ConnectionCheck( "DBFCDX", hd_HomeDir() ) ) }
   BUTTON oRemote TEXT "Testar Leto / SQLite" ON CLICK {|| oResult:SetText( ;
      hd_ConnectionCheck( "LETO", AllTrim( oServer:GetText() ), AllTrim( oFile:GetText() ), AllTrim( oAlias:GetText() ) ) ) }
   RETURN

/* Read-only PostgreSQL probe. Credentials are supplied at runtime. */
STATIC FUNCTION DemoPgCheck( cHost, cDatabase, cUser, cPassword )
   LOCAL nConnection := 0, cResult := "", cConnection, lOpened := .F., oError
   IF Empty( cHost ) .OR. Empty( cDatabase ) .OR. Empty( cUser )
      RETURN "Informe host, banco e usuário."
   ENDIF
   IF Select( "HDPGTEST" ) != 0
      RETURN "Alias HDPGTEST em uso."
   ENDIF
   cConnection := "host=" + PgQuote( AllTrim( cHost ) ) + ;
      " port=5432 dbname=" + PgQuote( AllTrim( cDatabase ) ) + ;
      " user=" + PgQuote( AllTrim( cUser ) ) + " password=" + PgQuote( cPassword ) + ;
      " sslmode=require connect_timeout=8"
   BEGIN SEQUENCE WITH {|e| Break( e ) }
      nConnection := rddInfo( RDDI_CONNECT, { "POSTGRESQL", cConnection }, "SQLMIX" )
      IF nConnection == 0
         cResult := "Falha PostgreSQL (" + hb_ntos( rddInfo( RDDI_ERRORNO, NIL, "SQLMIX" ) ) + ;
            "): " + hb_ValToStr( rddInfo( RDDI_ERROR, NIL, "SQLMIX" ) )
      ELSE
         IF !dbUseArea( .T., "SQLMIX", "SELECT 1 AS test_value", "HDPGTEST" )
            Break( "Falha no SELECT." )
         ENDIF
         lOpened := .T.
         cResult := "PostgreSQL TLS: OK; SELECT: " + hb_ValToStr( HDPGTEST->( FieldGet( 1 ) ) )
      ENDIF
   RECOVER USING oError
      cResult := iif( HB_ISCHAR( oError ), oError, "Erro no SQLMIX." )
   END SEQUENCE
   IF lOpened
      HDPGTEST->( dbCloseArea() )
   ENDIF
   IF nConnection > 0
      rddInfo( RDDI_DISCONNECT, nConnection, "SQLMIX" )
   ENDIF
   RETURN cResult

STATIC FUNCTION PgQuote( cValue )
   RETURN "'" + StrTran( StrTran( cValue, "\", "\\" ), "'", "\'" ) + "'"

STATIC FUNCTION DemoSqlMixCheck()
   LOCAL cResult := "SQLMIX: OK", bError, lOpened := .F.
   IF AScan( rddList(), "SQLMIX" ) == 0
      RETURN "SQLMIX: indisponível"
   ENDIF
   IF Select( "HDMIXTEST" ) != 0
      RETURN "SQLMIX: alias de teste em uso"
   ENDIF
   bError := ErrorBlock( {|e| Break( e ) } )
   BEGIN SEQUENCE
      IF !dbCreate( "HDMIXTEST", { { "ID", "N", 8, 0 } }, "SQLMIX", .T., "HDMIXTEST" )
         Break( "falha ao criar" )
      ENDIF
      lOpened := .T.
      dbAppend()
      FIELD->ID := 42
      dbGoTop()
      IF FIELD->ID != 42
         Break( "leitura divergente" )
      ENDIF
   RECOVER
      cResult := "SQLMIX: falha no teste"
   END SEQUENCE
   IF lOpened
      HDMIXTEST->( dbCloseArea() )
   ENDIF
   ErrorBlock( bError )
   RETURN cResult

STATIC PROCEDURE DemoPanels()
   LOCAL oPanelDados, oPanelAcoes, oPanelNome, oPanelEmail, oPanelSalvar, oPanelStatus
   LOCAL oPanelStyle
   INIT STYLE oPanelStyle COLORS 0x805020, 0x603810 ORIENT 1 TEXTCOLOR 0xffffff
   BEGIN PANEL oPanelDados CAPTION "Dados do cliente" SIZE -1, -2 BORDERCOLOR "#6485A6"
      SET oPanelDados PADDING LEFT 12 TOP 10 RIGHT 12 BOTTOM 10
      EDITBOX oPanelNome HINT "Nome"
      EDITBOX oPanelEmail HINT "E-mail" INPUTTYPE "email"
   END PANEL oPanelDados
   BEGIN PANEL oPanelAcoes CAPTION "Ações" HORIZONTAL SIZE -1, -2 HSTYLE oPanelStyle
      BUTTON oPanelSalvar TEXT "Mostrar" ON CLICK {|| oPanelStatus:SetText( oPanelNome:GetText() + " / " + oPanelEmail:GetText() ) }
   END PANEL oPanelAcoes
   TEXTVIEW oPanelStatus TEXT "Exemplo de painéis"
   RETURN

STATIC PROCEDURE DemoSidePanel()
   LOCAL oSideRoot, oSide, oSideContent, oSideStatus, oSideButton
   BEGIN LAYOUT oSideRoot HORIZONTAL SIZE -1, 220
      BEGIN LEFT PANEL oSide WIDTH 160 CAPTION "Menu" BACKCOLOR "#263747"
         BUTTON oSideButton TEXT "Início" ON CLICK {|| oSideStatus:SetText( "Início" ) }
      END LEFT PANEL oSide
      BEGIN LAYOUT oSideContent SIZE 0, -1
         TEXTVIEW oSideStatus TEXT "Toque em « para recolher."
      END LAYOUT oSideContent
   END LAYOUT oSideRoot
   oSide:bOnCollapse := {|| oSideStatus:SetText( "Painel recolhido" ) }
   oSide:bOnExpand := {|| oSideStatus:SetText( "Painel expandido" ) }
   oSide:SetAutoCollapse( .T. )
   RETURN

STATIC PROCEDURE DemoDrawer()
   LOCAL oDrawer, oHome, oProducts, oContent, oPages, oFirst, oSecond, oText
   BEGIN LAYOUT oContent SIZE -1, -1
      BEGIN DRAWER oDrawer WIDTH 248 CAPTION "Navegação"
         BUTTON oHome TEXT "Painel principal" ON CLICK {|| oDrawer:Navigate( oPages, 1 ) }
         BUTTON oProducts TEXT "Mercadorias" ON CLICK {|| oDrawer:Navigate( oPages, 2 ) }
      END DRAWER oDrawer
      BEGIN TABS oPages ITEMS { "Início", "Mercadorias" } HIDE TABS
         BEGIN PAGE "Início" OF oPages
            TEXTVIEW oFirst TEXT "Painel principal"
         END PAGE OF oPages
         BEGIN PAGE "Mercadorias" OF oPages
            TEXTVIEW oSecond TEXT "Mercadorias"
         END PAGE OF oPages
      END TABS oPages
      TEXTVIEW oText TEXT "Toque em ☰ para navegar."
   END LAYOUT oContent
   RETURN

STATIC PROCEDURE DemoTree()
   LOCAL oTree, oThird, oInfo
   TEXTVIEW oInfo TEXT "Selecione um nó"
   TREEVIEW oTree SIZE -1, 240
   INSERT NODE "Primeiro" TO oTree ON CLICK {|| oInfo:SetText( "Primeiro" ) }
   INSERT NODE "Segundo" TO oTree ON CLICK {|| oInfo:SetText( "Segundo" ) }
   INSERT NODE oThird CAPTION "Terceiro" TO oTree ON CLICK {|| oInfo:SetText( "Terceiro" ) }
   INSERT NODE "Filho" TO oThird ON CLICK {|| oInfo:SetText( "Filho" ) }
   RETURN

STATIC PROCEDURE DemoScrollAxes()
   LOCAL oScroll, oGrid, oRow, nRow, nCol
   BEGIN SCROLL oScroll BOTH
      oScroll:nHeight := 320
      BEGIN LAYOUT oGrid SIZE -2,-2
         FOR nRow := 1 TO 12
            oRow := HDLayout():New( "", .T., -2, 44 )
            FOR nCol := 1 TO 5
               @ 0,0 SAY "Linha " + hb_ntos( nRow ) + " / " + hb_ntos( nCol ) SIZE 145,40
            NEXT
            oRow:oDefaultParent := oRow:oParent
         NEXT
      END LAYOUT oGrid
   END SCROLL oScroll
   RETURN

FUNCTION DemoScanStatus( cMessage )
   s_oScanStatus:SetText( cMessage )
   RETURN ""

FUNCTION DemoScanResult( cCode )
   s_oScanResult:SetText( cCode )
   RETURN ""

STATIC PROCEDURE DemoGps()
   LOCAL oInfo, oStart, oStop, oMap, oExample
   TEXTVIEW oInfo TEXT "GPS parado. O mapa aparece ao receber uma posição."
   WEBVIEW oMap SIZE -1,280 BACKCOLOR "#FFFFFF" ZOOMTOOL JSCRIPT
   LOCATION s_oDemoLocation ON CHANGE {|o, h| oInfo:SetText( ;
      "Latitude: " + hb_ntos( h["latitude"] ) + Chr(10) + ;
      "Longitude: " + hb_ntos( h["longitude"] ) + Chr(10) + ;
      "Precisão (m): " + hb_ValToStr( h["accuracy"] ) + Chr(10) + ;
      "GPS ativo · posição recebida" ), oMap:ShowLocation( h["latitude"], h["longitude"] ) } ;
      ON ERROR {|o, cError| oInfo:SetText( "GPS: " + cError ) } ;
      ON STATUS {|o, cStatus| oInfo:SetText( DemoGpsState( cStatus ) ) }
   BUTTON oStart TEXT "Iniciar GPS" ON CLICK {|| DemoGpsStart( oInfo ) }
   BUTTON oStop TEXT "Parar GPS" ON CLICK {|| s_oDemoLocation:Stop(), oInfo:SetText( "GPS parado." ) }
   BUTTON oExample TEXT "Ver mapa de exemplo" ON CLICK {|| ;
      oMap:ShowLocation( -23.5505, -46.6333 ), oInfo:SetText( "Mapa de exemplo · São Paulo" ) }
   RETURN

STATIC PROCEDURE DemoGpsStart( oInfo )
   IF s_oDemoLocation:Start( 5000 )
      oInfo:SetText( DemoGpsState( s_oDemoLocation:GetStatus() ) )
   ENDIF
   RETURN

STATIC FUNCTION DemoGpsState( cStatus )
   DO CASE
   CASE cStatus == "permission"
      RETURN "Aguardando permissão de localização."
   CASE cStatus == "starting"
      RETURN "Iniciando serviço GPS..."
   CASE cStatus == "acquiring"
      RETURN "GPS ativo · procurando sinal..."
   CASE cStatus == "active"
      RETURN "GPS ativo · posição recebida."
   CASE cStatus == "error"
      RETURN "GPS com erro."
   ENDCASE
   RETURN "GPS parado."

STATIC PROCEDURE DemoMedia()
   LOCAL oMedia, oInfo, oPlay, oPause, oStop
   MEDIAPLAYER oMedia SOURCE "test-video.mp4" SIZE -1,240 CONTROLS .T. ;
      ON END {|o| oInfo:SetText( "Reprodução concluída" ) } ;
      ON ERROR {|o, nWhat, nExtra| oInfo:SetText( "Erro " + hb_ntos( nWhat ) + "/" + hb_ntos( nExtra ) ) }
   TEXTVIEW oInfo TEXT "Vídeo de teste"
   BUTTON oPlay TEXT "Reproduzir" ON CLICK {|| oMedia:Play() }
   BUTTON oPause TEXT "Pausar" ON CLICK {|| oMedia:Pause() }
   BUTTON oStop TEXT "Parar" ON CLICK {|| oMedia:Stop() }
   RETURN

STATIC PROCEDURE DemoWebView()
   LOCAL oWeb, oOpen, oInfo, oRoute
   LOCAL cRoute := "https://www.google.com/maps/dir/?api=1&" + ;
      "origin=Pra%C3%A7a+da+S%C3%A9%2C+S%C3%A3o+Paulo&" + ;
      "destination=Mercado+Municipal+de+S%C3%A3o+Paulo&travelmode=driving"

   TEXTVIEW oInfo TEXT "Exemplo de navegação e rota de entrega"
   WEBVIEW oWeb SIZE -1,360 BACKCOLOR "#FFFFFF" ZOOMTOOL JSCRIPT
   BUTTON oOpen TEXT "Abrir exemplo HTTPS" ON CLICK {|| oWeb:Navigate( "https://example.org" ) }
   BUTTON oRoute TEXT "Ver rota de entrega no Google Maps" ON CLICK {|| oWeb:Navigate( cRoute ) }
   RETURN
