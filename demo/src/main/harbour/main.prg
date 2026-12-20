#include "hdroidgui.ch"

#include "browse_rest.prg"
#include "browse_dbf.prg"
#include "form-produto.prg"

FUNCTION HDroidMain( lFirst )

   LOCAL oWindow, oRoot, oScroll, oForm, oTabs, oPage, oDetails, oAbout
   LOCAL oEmail, oStatus, oCombo, oSwitch, oRadio, oSlider, oProgress, oDate, oTime, oButton

   LOCAL oDbPage, oRestPage, oGetPage, oActionsPage, oXmlPage, oBanksPage, oPanelPage

   HB_SYMBOL_UNUSED( lFirst )

   INIT WINDOW oWindow TITLE "HDroidGUI"
   BEGIN LAYOUT oRoot SIZE -1, -1
      BEGIN SCROLL oScroll
         BEGIN LAYOUT oForm
            SET oForm PADDING LEFT 16 TOP 12 RIGHT 16 BOTTOM 16
            TEXTVIEW oStatus TEXT "Harbour no Android"
            BEGIN TABS oTabs ITEMS { "Controles", "GET", "Panel", "DBF local", "Bancos", "API HTTPS", "Ações", "XML e CSS", "Sobre" } VALUE 1
               BEGIN LAYOUT oPage
                  EDITBOX oEmail HINT "E-mail" INPUTTYPE "email"
                  COMBOBOX oCombo ITEMS { "Primeiro item", "Segundo item" } VALUE 1 ;
                     ON CHANGE { |o, n| oStatus:SetText( "Item " + hb_ntos( n ) ) }
                  SWITCH oSwitch TEXT "Ativo" VALUE .T.
                  RADIOGROUP oRadio ITEMS { "Opção A", "Opção B" } VALUE 1
                  SLIDER oSlider MAX 100 VALUE 25 ;
                     ON CHANGE { |o, n| oProgress:SetValue( n ) }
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
               BEGIN LAYOUT oDetails
                  TEXTVIEW oAbout TEXT "Interface Kotlin com Harbour 3.2.0"
               END LAYOUT oDetails
            END TABS oTabs
         END LAYOUT oForm
      END SCROLL oScroll
   END LAYOUT oRoot
   ACTIVATE WINDOW oWindow

   RETURN oWindow

STATIC PROCEDURE DemoGet()
   LOCAL cNome := "Produto demo", cCodigo := "123456", nPreco := 15.90
   LOCAL lEditar := .F., lAtivo := .F., nStatus := 1, nVisibilidade := 1
   LOCAL oNome, oCodigo, oPreco, oAtivo, oStatus, oVisibilidade
   LOCAL oPermitir, oRefresh, oMostrar, oInfo

   GET oNome VAR cNome HINT "Nome" PICTURE "@!" ;
      VALID {|cValor| DemoGetValid( !Empty( cValor ), oInfo, "Informe o nome." ) }
   GET oCodigo VAR cCodigo HINT "Código" PICTURE "@R 999-999" INPUTTYPE "number" ;
      WHEN {|| DemoGetValid( lEditar, oInfo, "Toque em Liberar código para editar." ) } ;
      VALID {|cValor| DemoGetValid( Len( AllTrim( cValor ) ) == 6, oInfo, "Informe seis dígitos." ) }
   GET oPreco VAR nPreco HINT "Preço" PICTURE "@E 999,999.99" ;
      VALID {|nValor| DemoGetValid( nValor > 0, oInfo, "O preço deve ser maior que zero." ) }
   GET CHECKBOX oAtivo VAR lAtivo TEXT "Produto ativo" ;
      WHEN {|| DemoGetValid( lEditar, oInfo, "Toque em Liberar código para editar." ) }
   GET COMBOBOX oStatus VAR nStatus ITEMS { "Rascunho", "Liberado", "Bloqueado" } ;
      WHEN {|| DemoGetValid( lEditar, oInfo, "Toque em Liberar código para editar." ) } ;
      VALID {|nValor| DemoGetValid( nValor > 1, oInfo, "Escolha um status diferente de Rascunho." ) }
   GET RADIOGROUP oVisibilidade VAR nVisibilidade ITEMS { "Público", "Privado" } ;
      VALID {|nValor| DemoGetValid( nValor >= 1 .AND. nValor <= 2, oInfo, "Selecione uma visibilidade válida." ) }
   BUTTON oPermitir TEXT "Liberar código" ON CLICK {|| lEditar := .T., oInfo:SetText( "Código liberado." ) }
   BUTTON oRefresh TEXT "Alterar variáveis e atualizar" ON CLICK {|| cNome := "Novo produto", ;
      cCodigo := "987654", nPreco := 29.75, lAtivo := .T., nStatus := 2, ;
      nVisibilidade := 1, oNome:Refresh(), oCodigo:Refresh(), oPreco:Refresh(), ;
      oAtivo:Refresh(), oStatus:Refresh(), oVisibilidade:Refresh() }
   BUTTON oMostrar TEXT "Mostrar valores" ON CLICK {|| oInfo:SetText( cNome + " · " + cCodigo + ;
      " · R$ " + AllTrim( Transform( nPreco, "@E 999,999.99" ) ) + ;
      " · Ativo: " + Iif( lAtivo, "Sim", "Não" ) + " · Status: " + ;
      hb_ntos( nStatus ) + " · Visibilidade: " + hb_ntos( nVisibilidade ) ) }
   TEXTVIEW oInfo TEXT "GET de texto, checkbox, combo e radiogrupo: teste WHEN, VALID e Refresh()."

   RETURN

STATIC FUNCTION DemoGetValid( lOk, oInfo, cError )
   IF !lOk
      oInfo:SetText( cError )
   ENDIF
   RETURN lOk

STATIC PROCEDURE DemoActions()
   LOCAL oBar, oAdd, oEdit, oDelete, oToggle, oActionsInfo
   LOCAL lEnabled := .T.

   TEXTVIEW oActionsInfo TEXT "Selecione uma ação."
   BEGIN TOOLBAR oBar
      OWNERBUTTON oAdd TEXT "Incluir" ICON "add" TOOLTIP "Incluir produto" ;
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
   LOCAL oServer, oFile, oAlias, oLocal, oRemote, oResult
   EDITBOX oServer HINT "Servidor Leto: //host:2812/"
   EDITBOX oFile HINT "DBF remoto para leitura (opcional)"
   EDITBOX oAlias HINT "Alias SQLite exclusivo de teste (opcional)"
   TEXTVIEW oResult TEXT "Execute os testes quando desejar."
   BUTTON oLocal TEXT "Testar DBF local" ON CLICK {|| oResult:SetText( hd_DbCheckLocal( hd_HomeDir() ) ) }
   BUTTON oRemote TEXT "Testar Leto / SQLite" ON CLICK {|| oResult:SetText( ;
      hd_DbCheckRemote( AllTrim( oServer:GetText() ), AllTrim( oAlias:GetText() ), AllTrim( oFile:GetText() ) ) ) }
   RETURN

STATIC PROCEDURE DemoPanels()
   LOCAL oPanelDados, oPanelAcoes, oPanelNome, oPanelEmail, oPanelSalvar, oPanelStatus
   BEGIN PANEL oPanelDados CAPTION "Dados do cliente" SIZE -1, -2 BORDERCOLOR "#6485A6"
      SET oPanelDados PADDING LEFT 12 TOP 10 RIGHT 12 BOTTOM 10
      EDITBOX oPanelNome HINT "Nome"
      EDITBOX oPanelEmail HINT "E-mail" INPUTTYPE "email"
   END PANEL oPanelDados
   BEGIN PANEL oPanelAcoes CAPTION "Ações" HORIZONTAL SIZE -1, -2
      BUTTON oPanelSalvar TEXT "Mostrar" ON CLICK {|| oPanelStatus:SetText( oPanelNome:GetText() + " / " + oPanelEmail:GetText() ) }
   END PANEL oPanelAcoes
   TEXTVIEW oPanelStatus TEXT "Exemplo de painéis"
   RETURN
