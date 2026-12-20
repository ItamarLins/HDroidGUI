#include "hbclass.ch"

CLASS HDOwnerButton INHERIT HDWidget
   DATA cIcon, cTip, bClick, lEnabled

   METHOD New( cName, cText, cIcon, cTip, nWidth, nHeight, lEnabled, bClick, oNormal, oPressed, oFocused )
   METHOD SetEnabled( lEnabled )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, cText, cIcon, cTip, nWidth, nHeight, lEnabled, bClick, oNormal, oPressed, oFocused ) CLASS HDOwnerButton
   ::Super:New( cName, cText, nWidth, nHeight )
   ::cIcon := cIcon
   ::cTip := cTip
   ::lEnabled := hb_defaultValue( lEnabled, .T. )
   ::bClick := bClick
   IF oNormal != NIL
      ::oStyle := { oNormal, oPressed, oFocused }
   ENDIF
   RETURN Self

METHOD SetEnabled( lEnabled ) CLASS HDOwnerButton
   IF HB_ISLOGICAL( lEnabled )
      ::lEnabled := lEnabled
      hd_calljava_s_v( "setena:" + ::objName + ":" + Iif( lEnabled, "1", "0" ) )
   ENDIF
   RETURN ::lEnabled

METHOD ToArray( arr ) CLASS HDOwnerButton
   arr := { "own:" + ::objName }
   IF !Empty( ::cIcon )
      AAdd( arr, "ico:" + ::cIcon )
   ENDIF
   IF !Empty( ::cTip )
      AAdd( arr, "tip:" + ::cTip )
   ENDIF
   IF !::lEnabled
      AAdd( arr, "ena:0" )
   ENDIF
   IF HB_ISBLOCK( ::bClick )
      AAdd( arr, "bcli:1" )
   ENDIF
   RETURN ::Super:ToArray( arr )

CLASS HDToolBar INHERIT HDControl
   METHOD New( cName, nWidth, nHeight )
ENDCLASS

METHOD New( cName, nWidth, nHeight ) CLASS HDToolBar
   ::Super:New( "bar", cName, NIL, NIL, NIL, NIL, NIL, .T. )
   ::nWidth := nWidth
   ::nHeight := nHeight
   RETURN Self
