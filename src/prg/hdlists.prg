#include "hbclass.ch"

/* Entries keep application values in Harbour. Only labels and check states
 * cross the Android bridge. Indices exposed to applications are one-based. */
CLASS HDItemList INHERIT HDControl
   DATA aEntries INIT {}
   METHOD New( cKind, cName, aEntries, nWidth, nHeight, bChange )
   METHOD SetItems( aItems )
   METHOD AddItem( cLabel, xValue )
   METHOD DeleteItem( nIndex )
   METHOD Clear()
   METHOD GetCount()
   METHOD SyncSelection()
   METHOD SendItems()
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cKind, cName, aEntries, nWidth, nHeight, bChange ) CLASS HDItemList
   ::Super:New( cKind, cName, NIL, NIL, NIL, bChange )
   ::nWidth := nWidth
   ::nHeight := nHeight
   ::SetItems( aEntries )
   RETURN Self

METHOD SetItems( aItems ) CLASS HDItemList
   LOCAL xItem, cLabel, lChecked, xValue
   ::aEntries := {}
   IF HB_ISARRAY( aItems )
      FOR EACH xItem IN aItems
         cLabel := ""
         lChecked := .F.
         xValue := NIL
         IF HB_ISARRAY( xItem )
            IF Len( xItem ) >= 1
               cLabel := hb_ValToStr( xItem[ 1 ] )
            ENDIF
            IF ::cKind == "ckl"
               IF Len( xItem ) >= 2 .AND. HB_ISLOGICAL( xItem[ 2 ] )
                  lChecked := xItem[ 2 ]
               ENDIF
               IF Len( xItem ) >= 3
                  xValue := xItem[ 3 ]
               ENDIF
            ELSEIF Len( xItem ) >= 2
               xValue := xItem[ 2 ]
            ENDIF
         ELSE
            cLabel := hb_ValToStr( xItem )
         ENDIF
         AAdd( ::aEntries, { cLabel, lChecked, xValue } )
      NEXT
   ENDIF
   ::SendItems()
   RETURN Self

METHOD AddItem( cLabel, xValue ) CLASS HDItemList
   AAdd( ::aEntries, { cLabel, .F., xValue } )
   ::SendItems()
   RETURN Len( ::aEntries )

METHOD DeleteItem( nIndex ) CLASS HDItemList
   IF nIndex >= 1 .AND. nIndex <= Len( ::aEntries )
      ADel( ::aEntries, nIndex )
      ASize( ::aEntries, Len( ::aEntries ) - 1 )
      ::SendItems()
   ENDIF
   RETURN Self

METHOD Clear() CLASS HDItemList
   ::aEntries := {}
   ::SendItems()
   RETURN Self

METHOD GetCount() CLASS HDItemList
   RETURN Len( ::aEntries )

METHOD SendItems() CLASS HDItemList
   LOCAL aWire := {}, aEntry
   FOR EACH aEntry IN ::aEntries
      AAdd( aWire, { aEntry[ 1 ], aEntry[ 2 ] } )
   NEXT
   hd_calljava_s_v( "setentries:" + ::objName + ":" + hb_jsonEncode( aWire ) )
   RETURN NIL

METHOD SyncSelection() CLASS HDItemList
   LOCAL cSelection := hd_calljava_s_s( "getval:" + ::objName + ":" )
   LOCAL nIndex
   FOR nIndex := 1 TO Len( ::aEntries )
      ::aEntries[ nIndex, 2 ] := ( "," + hb_ntos( nIndex ) + "," ) $ ( "," + cSelection + "," )
   NEXT
   RETURN cSelection

METHOD ToArray( arr ) CLASS HDItemList
   LOCAL aWire := {}, aEntry
   arr := ::Super:ToArray()
   FOR EACH aEntry IN ::aEntries
      AAdd( aWire, { aEntry[ 1 ], aEntry[ 2 ] } )
   NEXT
   AAdd( arr, "entries:" + hb_jsonEncode( aWire ) )
   AAdd( arr, "chg:1" )
   RETURN arr

CLASS HCheckList INHERIT HDItemList
   METHOD New( cName, aItems, nWidth, nHeight, bChange )
   METHOD AddItem( cLabel, lChecked, xValue )
   METHOD IsChecked( nIndex )
   METHOD SetChecked( nIndex, lChecked )
   METHOD GetChecked()
   METHOD GetCheckedItems()
   METHOD GetCheckedValues()
   METHOD GetValue()
ENDCLASS

METHOD New( cName, aItems, nWidth, nHeight, bChange ) CLASS HCheckList
   ::Super:New( "ckl", cName, aItems, nWidth, nHeight, bChange )
   RETURN Self

METHOD AddItem( cLabel, lChecked, xValue ) CLASS HCheckList
   AAdd( ::aEntries, { cLabel, hb_defaultValue( lChecked, .F. ), xValue } )
   ::SendItems()
   RETURN Len( ::aEntries )

METHOD IsChecked( nIndex ) CLASS HCheckList
   RETURN nIndex >= 1 .AND. nIndex <= Len( ::aEntries ) .AND. ::aEntries[ nIndex, 2 ]

METHOD SetChecked( nIndex, lChecked ) CLASS HCheckList
   IF nIndex >= 1 .AND. nIndex <= Len( ::aEntries )
      ::aEntries[ nIndex, 2 ] := lChecked
      ::SendItems()
   ENDIF
   RETURN Self

METHOD GetChecked() CLASS HCheckList
   LOCAL aChecked := {}, nIndex
   ::SyncSelection()
   FOR nIndex := 1 TO Len( ::aEntries )
      IF ::aEntries[ nIndex, 2 ]
         AAdd( aChecked, nIndex )
      ENDIF
   NEXT
   RETURN aChecked

METHOD GetValue() CLASS HCheckList
   RETURN ::GetChecked()

METHOD GetCheckedItems() CLASS HCheckList
   LOCAL aResult := {}, nIndex
   FOR EACH nIndex IN ::GetChecked()
      AAdd( aResult, ::aEntries[ nIndex, 1 ] )
   NEXT
   RETURN aResult

METHOD GetCheckedValues() CLASS HCheckList
   LOCAL aResult := {}, nIndex
   FOR EACH nIndex IN ::GetChecked()
      AAdd( aResult, ::aEntries[ nIndex, 3 ] )
   NEXT
   RETURN aResult

CLASS HListBox INHERIT HDItemList
   METHOD New( cName, aItems, nWidth, nHeight, bChange )
   METHOD SetItem( nIndex )
   METHOD GetValue()
   METHOD SetValue( nIndex )
   METHOD AddItems( aItems )
ENDCLASS

METHOD New( cName, aItems, nWidth, nHeight, bChange ) CLASS HListBox
   ::Super:New( "lst", cName, aItems, nWidth, nHeight, bChange )
   ::xValue := Iif( ::GetCount() > 0, 1, 0 )
   RETURN Self

METHOD SetItem( nIndex ) CLASS HListBox
   RETURN ::SetValue( nIndex )

METHOD GetValue() CLASS HListBox
   RETURN Val( ::SyncSelection() )

METHOD SetValue( nIndex ) CLASS HListBox
   ::xValue := nIndex
   hd_calljava_s_v( "setval:" + ::objName + ":" + hb_ntos( nIndex ) )
   RETURN nIndex

METHOD AddItems( aItems ) CLASS HListBox
   LOCAL xItem
   IF HB_ISARRAY( aItems )
      FOR EACH xItem IN aItems
         IF HB_ISARRAY( xItem ) .AND. Len( xItem ) > 0
            AAdd( ::aEntries, { hb_ValToStr( xItem[ 1 ] ), .F., ;
               Iif( Len( xItem ) >= 2, xItem[ 2 ], NIL ) } )
         ELSE
            AAdd( ::aEntries, { hb_ValToStr( xItem ), .F., NIL } )
         ENDIF
      NEXT
      ::SendItems()
   ENDIF
   RETURN Self

/* A single-selection tile grid. A zero column count fits the available width. */
CLASS HGridList INHERIT HListBox
   DATA nColumns INIT 0
   DATA nTileWidth INIT 120
   DATA nTileHeight INIT 80
   METHOD New( cName, aItems, nWidth, nHeight, bChange, nColumns, nTileWidth, nTileHeight )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, aItems, nWidth, nHeight, bChange, nColumns, nTileWidth, nTileHeight ) CLASS HGridList
   ::Super:New( cName, aItems, nWidth, nHeight, bChange )
   ::cKind := "grd"
   ::nColumns := Max( 0, hb_defaultValue( nColumns, 0 ) )
   ::nTileWidth := Max( 1, hb_defaultValue( nTileWidth, 120 ) )
   ::nTileHeight := Max( 1, hb_defaultValue( nTileHeight, 80 ) )
   RETURN Self

METHOD ToArray( arr ) CLASS HGridList
   arr := ::Super:ToArray( arr )
   AAdd( arr, "cols:" + hb_ntos( ::nColumns ) )
   AAdd( arr, "tilew:" + hb_ntos( ::nTileWidth ) )
   AAdd( arr, "tileh:" + hb_ntos( ::nTileHeight ) )
   RETURN arr

/* Single selection with Harbour-side item values and an Android Spinner. */
CLASS HComboBox INHERIT HListBox
   DATA lDialog INIT .F.
   METHOD New( cName, aItems, nWidth, nHeight, bChange, nValue, lDialog )
   METHOD SendItems()
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, aItems, nWidth, nHeight, bChange, nValue, lDialog ) CLASS HComboBox
   ::Super:New( cName, aItems, nWidth, nHeight, bChange )
   ::cKind := "cmb"
   ::lDialog := hb_defaultValue( lDialog, .F. )
   IF HB_ISNUMERIC( nValue )
      ::xValue := nValue
   ENDIF
   RETURN Self

METHOD SendItems() CLASS HComboBox
   LOCAL aLabels := {}, aEntry
   FOR EACH aEntry IN ::aEntries
      AAdd( aLabels, aEntry[ 1 ] )
   NEXT
   hd_calljava_s_v( "setoptions:" + ::objName + ":" + hb_jsonEncode( aLabels ) )
   RETURN NIL

METHOD ToArray( arr ) CLASS HComboBox
   LOCAL aLabels := {}, aEntry
   arr := ::Super:ToArray( arr )
   FOR EACH aEntry IN ::aEntries
      AAdd( aLabels, aEntry[ 1 ] )
   NEXT
   AAdd( arr, "items:" + hb_jsonEncode( aLabels ) )
   IF ::lDialog
      AAdd( arr, "dialog:1" )
   ENDIF
   RETURN arr
