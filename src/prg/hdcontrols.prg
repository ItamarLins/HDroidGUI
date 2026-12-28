#include "hbclass.ch"

CLASS HDControl INHERIT HDWidget

   DATA cKind
   DATA aOptions
   DATA xValue
   DATA nMaximum, nMinimum
   DATA bChange
   DATA lDraggable
   DATA bReorder
   DATA aItems
   DATA lHorizontal
   DATA oPreviousParent

   METHOD New( cKind, cName, cText, aOptions, xValue, bChange, nMaximum, lHorizontal, lDraggable, bReorder )
   METHOD Begin()
   METHOD End()
   METHOD FindByName( cName )
   METHOD GetValue()
   METHOD SetValue( xValue )
   METHOD ToArray( arr )

ENDCLASS

METHOD New( cKind, cName, cText, aOptions, xValue, bChange, nMaximum, lHorizontal, lDraggable, bReorder ) CLASS HDControl

   ::Super:New( cName, cText )
   ::cKind := cKind
   ::aOptions := aOptions
   ::xValue := xValue
   ::bChange := bChange
   ::lDraggable := hb_defaultValue( lDraggable, .F. )
   ::bReorder := bReorder
   ::nMaximum := nMaximum
   ::lHorizontal := hb_defaultValue( lHorizontal, .F. )
   ::aItems := {}

   RETURN Self

METHOD Begin() CLASS HDControl

   ::oPreviousParent := ::oDefaultParent
   ::oDefaultParent := Self

   RETURN Self

METHOD End() CLASS HDControl

   ::oDefaultParent := ::oPreviousParent

   RETURN Self

METHOD FindByName( cName ) CLASS HDControl

   LOCAL oItem, oFound

   FOR EACH oItem IN ::aItems
      IF oItem:objName == cName
         RETURN oItem
      ENDIF
      IF __objHasMsg( oItem, "FINDBYNAME" ) .AND. ( oFound := oItem:FindByName( cName ) ) != NIL
         RETURN oFound
      ENDIF
   NEXT

   RETURN NIL

METHOD GetValue() CLASS HDControl

   LOCAL cValue := hd_calljava_s_s( "getval:" + ::objName + ":" )

   DO CASE
   CASE ::cKind == "swi"
      RETURN cValue == "1"
   CASE ::cKind $ "dat,tim"
      RETURN cValue
   ENDCASE

   RETURN Val( cValue )

METHOD SetValue( xValue ) CLASS HDControl

   ::xValue := xValue
   hd_calljava_s_v( "setval:" + ::objName + ":" + hd_ControlValue( xValue ) )

   RETURN xValue

METHOD ToArray( arr ) CLASS HDControl

   LOCAL oItem, aChildren := {}

   arr := { ::cKind + ":" + ::objName }
   IF HB_ISARRAY( ::aOptions )
      AAdd( arr, "items:" + hb_jsonEncode( ::aOptions ) )
   ENDIF
   IF ::xValue != NIL
      AAdd( arr, "v:" + hd_ControlValue( ::xValue ) )
   ENDIF
   IF HB_ISBLOCK( ::bChange )
      AAdd( arr, "chg:1" )
   ENDIF
   IF ::lDraggable
      AAdd( arr, "drag:1" )
   ENDIF
   IF HB_ISBLOCK( ::bReorder )
      AAdd( arr, "reorder:1" )
   ENDIF
   IF ::nMinimum != NIL
      AAdd( arr, "min:" + hd_ControlValue( ::nMinimum ) )
   ENDIF
   IF ::nMaximum != NIL
      AAdd( arr, "max:" + hd_ControlValue( ::nMaximum ) )
   ENDIF
   IF ::lHorizontal
      AAdd( arr, "o:h" )
   ENDIF
   ::Super:ToArray( arr )
   IF !Empty( ::aItems )
      FOR EACH oItem IN ::aItems
         AAdd( aChildren, oItem:ToArray() )
      NEXT
      AAdd( arr, aChildren )
   ENDIF

   RETURN arr

FUNCTION event_Change( cCommand )

   LOCAL oWindow := hd_getCurrWindow(), oItem, xValue
   LOCAL cName := hb_TokenGet( cCommand, 1, ":" )

   IF oWindow != NIL
      oItem := oWindow:FindByName( cName )
      IF oItem != NIL .AND. __objHasMsg( oItem, "SYNCSELECTION" )
         oItem:SyncSelection()
      ENDIF
      IF oItem != NIL .AND. __objHasMsg( oItem, "BCHANGE" ) .AND. HB_ISBLOCK( oItem:bChange )
         xValue := oItem:GetValue()
         IF __objHasMsg( oItem, "XVALUE" )
            oItem:xValue := xValue
         ENDIF
         Eval( oItem:bChange, oItem, xValue )
      ENDIF
   ENDIF

   RETURN ""

FUNCTION event_Reorder( cCommand )
   LOCAL oWindow := hd_getCurrWindow(), oItem
   LOCAL cName := hb_TokenGet( cCommand, 1, ":" )
   IF oWindow != NIL
      oItem := oWindow:FindByName( cName )
      IF oItem != NIL .AND. __objHasMsg( oItem, "MOVEPAGE" )
         oItem:MovePage( Val( hb_TokenGet( cCommand, 2, ":" ) ), ;
            Val( hb_TokenGet( cCommand, 3, ":" ) ), .T. )
      ENDIF
      IF oItem != NIL .AND. __objHasMsg( oItem, "BREORDER" ) .AND. HB_ISBLOCK( oItem:bReorder )
         oItem:xValue := oItem:GetValue()
         Eval( oItem:bReorder, oItem, Val( hb_TokenGet( cCommand, 2, ":" ) ), ;
            Val( hb_TokenGet( cCommand, 3, ":" ) ) )
      ENDIF
   ENDIF
   RETURN ""

STATIC FUNCTION hd_ControlValue( xValue )

   DO CASE
   CASE HB_ISLOGICAL( xValue )
      RETURN Iif( xValue, "1", "0" )
   CASE HB_ISNUMERIC( xValue )
      RETURN hb_ntos( xValue )
   CASE HB_ISCHAR( xValue )
      RETURN xValue
   ENDCASE

   RETURN ""
