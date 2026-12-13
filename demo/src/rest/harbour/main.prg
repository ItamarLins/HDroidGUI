#include "hdroidgui.ch"
#include "browse_rest.prg"

FUNCTION HDroidMain( lFirst )
   LOCAL oWindow, oRoot, oScroll, oContent

   HB_SYMBOL_UNUSED( lFirst )

   INIT WINDOW oWindow TITLE "Browse API HTTPS"
   BEGIN LAYOUT oRoot SIZE -1, -1
      BEGIN SCROLL oScroll
         BEGIN LAYOUT oContent
            SET oContent PADDING LEFT 16 TOP 12 RIGHT 16 BOTTOM 16
            DemoRestBrowse()
         END LAYOUT oContent
      END SCROLL oScroll
   END LAYOUT oRoot
   ACTIVATE WINDOW oWindow

   RETURN oWindow
