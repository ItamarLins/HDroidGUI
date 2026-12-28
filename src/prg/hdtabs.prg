#include "hbclass.ch"

CLASS HTab INHERIT HDControl
   DATA aPages INIT {}
   DATA lTabsVisible INIT .T.
   METHOD New( cName, aTabs, xValue, bChange, lDraggable, bReorder, lTabsVisible )
   METHOD ToArray( arr )
   METHOD SetTabsVisible( lVisible )
   METHOD NextPage()
   METHOD PreviousPage()
   METHOD StepPage( nStep )
   METHOD SetDraggable( lEnable, bReorder )
   METHOD MovePage( nFrom, nTo, lNative )
   METHOD SetTab( nPage )
   METHOD GoPage( nPage )
   METHOD GetActivePage( nFirst, nEnd )
   METHOD Page( nPage )
   METHOD DeletePage( nPage )
   METHOD SetTabDisabled( nPage, lDisable )
ENDCLASS

METHOD New( cName, aTabs, xValue, bChange, lDraggable, bReorder, lTabsVisible ) CLASS HTab
   ::Super:New( "tab", cName, NIL, hb_defaultValue( aTabs, {} ), ;
      hb_defaultValue( xValue, 1 ), bChange, NIL, .F., lDraggable, bReorder )
   ::aPages := {}
   ::lTabsVisible := hb_defaultValue( lTabsVisible, .T. )
   RETURN Self

METHOD ToArray( arr ) CLASS HTab
   arr := ::Super:ToArray( arr )
   IF !::lTabsVisible
      AAdd( arr, "tabhide:1" )
   ENDIF
   RETURN arr

METHOD SetTabsVisible( lVisible ) CLASS HTab
   ::lTabsVisible := hb_defaultValue( lVisible, .T. )
   hd_calljava_s_v( "tabvisible:" + ::objName + ":" + Iif( ::lTabsVisible, "1", "0" ) )
   RETURN Self

METHOD StepPage( nStep ) CLASS HTab
   LOCAL nPage
   IF nStep != 1 .AND. nStep != -1
      RETURN Self
   ENDIF
   nPage := ::GetValue() + nStep
   DO WHILE nPage >= 1 .AND. nPage <= Len( ::aOptions )
      IF !::Page( nPage ):IsDisabled()
         ::SetTab( nPage )
         EXIT
      ENDIF
      nPage += nStep
   ENDDO
   RETURN Self

METHOD NextPage() CLASS HTab
   RETURN ::StepPage( 1 )

METHOD PreviousPage() CLASS HTab
   RETURN ::StepPage( -1 )

METHOD Page( nPage ) CLASS HTab
   IF nPage < 1 .OR. nPage > Len( ::aOptions )
      RETURN NIL
   ENDIF
   DO WHILE Len( ::aPages ) < Len( ::aOptions )
      AAdd( ::aPages, HTabPage():New( Self, Len( ::aPages ) + 1 ) )
   ENDDO
   RETURN ::aPages[ nPage ]

METHOD SetDraggable( lEnable, bReorder ) CLASS HTab
   ::lDraggable := hb_defaultValue( lEnable, .T. )
   IF bReorder != NIL
      ::bReorder := bReorder
   ENDIF
   hd_calljava_s_v( "tabdrag:" + ::objName + ":" + Iif( ::lDraggable, "1", "0" ) )
   RETURN Self

STATIC PROCEDURE MoveEntry( aList, nFrom, nTo )
   LOCAL xValue := aList[ nFrom ], nIndex
   IF nFrom < nTo
      FOR nIndex := nFrom TO nTo - 1
         aList[ nIndex ] := aList[ nIndex + 1 ]
      NEXT
   ELSE
      FOR nIndex := nFrom TO nTo + 1 STEP -1
         aList[ nIndex ] := aList[ nIndex - 1 ]
      NEXT
   ENDIF
   aList[ nTo ] := xValue
   RETURN

METHOD MovePage( nFrom, nTo, lNative ) CLASS HTab
   LOCAL nIndex
   IF !HB_ISNUMERIC( nFrom ) .OR. !HB_ISNUMERIC( nTo )
      RETURN .F.
   ENDIF
   IF nFrom < 1 .OR. nTo < 1 .OR. nFrom > Len( ::aOptions ) .OR. ;
      nTo > Len( ::aOptions ) .OR. nFrom == nTo
      RETURN .F.
   ENDIF
   ::Page( nFrom )
   MoveEntry( ::aOptions, nFrom, nTo )
   MoveEntry( ::aPages, nFrom, nTo )
   IF Len( ::aItems ) == Len( ::aOptions )
      MoveEntry( ::aItems, nFrom, nTo )
   ENDIF
   FOR nIndex := 1 TO Len( ::aPages )
      ::aPages[ nIndex ]:nTab := nIndex
   NEXT
   IF !hb_defaultValue( lNative, .F. )
      hd_calljava_s_v( "tabmove:" + ::objName + ":" + hb_ntos( nFrom ) + "," + hb_ntos( nTo ) )
   ENDIF
   RETURN .T.

METHOD SetTab( nPage ) CLASS HTab
   IF nPage >= 1 .AND. nPage <= Len( ::aOptions ) .AND. !::Page( nPage ):IsDisabled()
      ::SetValue( nPage )
   ENDIF
   RETURN Self

METHOD GoPage( nPage ) CLASS HTab
   IF !HB_ISNUMERIC( nPage ) .OR. nPage < 1 .OR. nPage > Len( ::aOptions )
      RETURN .F.
   ENDIF
   IF ::Page( nPage ):IsDisabled()
      RETURN .F.
   ENDIF
   ::SetTab( nPage )
   RETURN ::GetValue() == nPage

METHOD GetActivePage( nFirst, nEnd ) CLASS HTab
   nFirst := 1
   nEnd := Len( ::aItems )
   RETURN ::GetValue()

METHOD DeletePage( nPage ) CLASS HTab
   LOCAL nIndex
   IF nPage >= 1 .AND. nPage <= Len( ::aOptions )
      ::Page( nPage )
      ADel( ::aOptions, nPage )
      ASize( ::aOptions, Len( ::aOptions ) - 1 )
      ADel( ::aPages, nPage )
      ASize( ::aPages, Len( ::aPages ) - 1 )
      IF Len( ::aItems ) > Len( ::aOptions )
         ADel( ::aItems, nPage )
         ASize( ::aItems, Len( ::aItems ) - 1 )
      ENDIF
      FOR nIndex := 1 TO Len( ::aPages )
         ::aPages[ nIndex ]:nTab := nIndex
      NEXT
      hd_calljava_s_v( "tabdelete:" + ::objName + ":" + hb_ntos( nPage ) )
   ENDIF
   RETURN Self

METHOD SetTabDisabled( nPage, lDisable ) CLASS HTab
   LOCAL oPage := ::Page( nPage )
   IF oPage != NIL
      oPage:lDisabled := hb_defaultValue( lDisable, .T. )
      hd_calljava_s_v( "tabdisable:" + ::objName + ":" + hb_ntos( nPage ) + "," + ;
         Iif( oPage:lDisabled, "1", "0" ) )
   ENDIF
   RETURN Self

CLASS HTabPage
   DATA oTab, nTab
   DATA lDisabled INIT .F.
   METHOD New( oTab, nTab )
   METHOD Disable()
   METHOD Enable()
   METHOD IsDisabled()
ENDCLASS

METHOD New( oTab, nTab ) CLASS HTabPage
   ::oTab := oTab
   ::nTab := nTab
   RETURN Self

METHOD Disable() CLASS HTabPage
   ::oTab:SetTabDisabled( ::nTab, .T. )
   RETURN Self

METHOD Enable() CLASS HTabPage
   ::oTab:SetTabDisabled( ::nTab, .F. )
   RETURN Self

METHOD IsDisabled() CLASS HTabPage
   RETURN ::lDisabled
