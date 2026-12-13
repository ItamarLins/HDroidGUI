#include "hdroidgui.ch"

#include "browse_rest.prg"
#include "browse_dbf.prg"

FUNCTION HDroidMain( lFirst )

   LOCAL oWindow, oRoot, oScroll, oForm, oTabs, oPage, oDetails, oAbout
   LOCAL oEmail, oStatus, oCombo, oSwitch, oRadio, oSlider, oProgress, oDate, oTime, oButton

   LOCAL oDbPage, oRestPage

   HB_SYMBOL_UNUSED( lFirst )

   INIT WINDOW oWindow TITLE "HDroidGUI"
   BEGIN LAYOUT oRoot SIZE -1, -1
      BEGIN SCROLL oScroll
         BEGIN LAYOUT oForm
            SET oForm PADDING LEFT 16 TOP 12 RIGHT 16 BOTTOM 16
            TEXTVIEW oStatus TEXT "Harbour no Android"
            BEGIN TABS oTabs ITEMS { "Controles", "DBF local", "API HTTPS", "Sobre" } VALUE 1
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
