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

/* Read-only level indicator with configurable warning and critical thresholds. */
CLASS HLevelBar INHERIT HDControl
   DATA nWarning, nCritical, cNormalColor, cWarningColor, cCriticalColor
   METHOD New( cName, nValue, nMinimum, nMaximum, nWarning, nCritical, cNormalColor, cWarningColor, cCriticalColor )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, nValue, nMinimum, nMaximum, nWarning, nCritical, cNormalColor, cWarningColor, cCriticalColor ) CLASS HLevelBar
   nMinimum := hb_defaultValue( nMinimum, 0 )
   nMaximum := Max( nMinimum + 1, hb_defaultValue( nMaximum, 100 ) )
   ::Super:New( "lvl", cName, NIL, NIL, hb_defaultValue( nValue, nMinimum ), NIL, nMaximum )
   ::nMinimum := nMinimum
   ::cNormalColor := hb_defaultValue( cNormalColor, "#2E7D32" )
   ::cWarningColor := hb_defaultValue( cWarningColor, "#F59E0B" )
   ::cCriticalColor := hb_defaultValue( cCriticalColor, "#C62828" )
   ::nWarning := Min( nMaximum, Max( nMinimum, hb_defaultValue( nWarning, nMinimum + ( nMaximum - nMinimum ) * 0.7 ) ) )
   ::nCritical := Min( nMaximum, Max( ::nWarning, hb_defaultValue( nCritical, nMinimum + ( nMaximum - nMinimum ) * 0.9 ) ) )
   RETURN Self

METHOD ToArray( arr ) CLASS HLevelBar
   arr := ::Super:ToArray( arr )
   AAdd( arr, "warn:" + hb_ntos( Int( ::nWarning ) ) )
   AAdd( arr, "crit:" + hb_ntos( Int( ::nCritical ) ) )
   AAdd( arr, "normalcolor:" + ::cNormalColor )
   AAdd( arr, "warncolor:" + ::cWarningColor )
   AAdd( arr, "critcolor:" + ::cCriticalColor )
   RETURN arr

/* Native Android search field. Change and submit callbacks receive the query. */
CLASS HSearchView INHERIT HDControl
   DATA bSubmit
   METHOD New( cName, cHint, bChange, bSubmit, nWidth, nHeight )
   METHOD GetValue()
   METHOD SetValue( cValue )
ENDCLASS

METHOD New( cName, cHint, bChange, bSubmit, nWidth, nHeight ) CLASS HSearchView
   ::Super:New( "search", cName, cHint, NIL, "", bChange )
   ::bSubmit := bSubmit
   ::nWidth := nWidth
   ::nHeight := nHeight
   RETURN Self

METHOD GetValue() CLASS HSearchView
   RETURN hd_calljava_s_s( "getval:" + ::objName + ":" )

METHOD SetValue( cValue ) CLASS HSearchView
   ::xValue := hb_defaultValue( cValue, "" )
   hd_calljava_s_v( "searchtext:" + ::objName + ":" + ::xValue )
   RETURN ::xValue
