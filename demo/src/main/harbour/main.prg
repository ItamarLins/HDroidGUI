#include "hdroidgui.ch"

#include "browse_rest.prg"
#include "browse_dbf.prg"

FUNCTION HDroidMain( lFirst )

   LOCAL oWindow, oRoot, oScroll, oForm, oTabs, oPage, oDetails, oAbout
   LOCAL oEmail, oStatus, oCombo, oSwitch, oRadio, oSlider, oProgress, oDate, oTime, oButton

   LOCAL oDbPage, oRestPage, oGetPage

   HB_SYMBOL_UNUSED( lFirst )

   INIT WINDOW oWindow TITLE "HDroidGUI"
   BEGIN LAYOUT oRoot SIZE -1, -1
      BEGIN SCROLL oScroll
         BEGIN LAYOUT oForm
            SET oForm PADDING LEFT 16 TOP 12 RIGHT 16 BOTTOM 16
            TEXTVIEW oStatus TEXT "Harbour no Android"
            BEGIN TABS oTabs ITEMS { "Controles", "GET", "DBF local", "API HTTPS", "Sobre" } VALUE 1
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
               BEGIN LAYOUT oDbPage
                  DemoDbfBrowse()
               END LAYOUT oDbPage
               BEGIN LAYOUT oRestPage
                  DemoRestBrowse()
               END LAYOUT oRestPage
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
   LOCAL lEditar := .F.
   LOCAL oNome, oCodigo, oPreco, oPermitir, oRefresh, oMostrar, oInfo

   GET oNome VAR cNome HINT "Nome" PICTURE "@!" ;
      VALID {|cValor| DemoGetValid( !Empty( cValor ), oInfo, "Informe o nome." ) }
   GET oCodigo VAR cCodigo HINT "Código" PICTURE "@R 999-999" INPUTTYPE "number" ;
      WHEN {|| DemoGetValid( lEditar, oInfo, "Toque em Liberar código para editar." ) } ;
      VALID {|cValor| DemoGetValid( Len( AllTrim( cValor ) ) == 6, oInfo, "Informe seis dígitos." ) }
   GET oPreco VAR nPreco HINT "Preço" PICTURE "@E 999,999.99" ;
      VALID {|nValor| DemoGetValid( nValor > 0, oInfo, "O preço deve ser maior que zero." ) }
   BUTTON oPermitir TEXT "Liberar código" ON CLICK {|| lEditar := .T., oInfo:SetText( "Código liberado." ) }
   BUTTON oRefresh TEXT "Alterar variáveis e atualizar" ON CLICK {|| cNome := "Novo produto", ;
      cCodigo := "987654", nPreco := 29.75, oNome:Refresh(), oCodigo:Refresh(), oPreco:Refresh() }
   BUTTON oMostrar TEXT "Mostrar valores" ON CLICK {|| oInfo:SetText( cNome + " · " + cCodigo + ;
      " · R$ " + AllTrim( Transform( nPreco, "@E 999,999.99" ) ) ) }
   TEXTVIEW oInfo TEXT "O código começa bloqueado. O preço precisa ser maior que zero."

   RETURN

STATIC FUNCTION DemoGetValid( lOk, oInfo, cError )
   IF !lOk
      oInfo:SetText( cError )
   ENDIF
   RETURN lOk
