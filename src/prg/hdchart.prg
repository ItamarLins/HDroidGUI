#include "hbclass.ch"

CLASS HChart INHERIT HDWidget
   DATA nType INIT 1
   DATA aData INIT {}
   DATA aColors
   DATA cTitle INIT ""
   DATA lShowGrid INIT .T.
   DATA lShowValue INIT .T.
   METHOD New( cName, nType, aData, cTitle, nWidth, nHeight, aColors, lShowGrid, lShowValue )
   METHOD SetData( aData )
   METHOD SetColors( aColors )
   METHOD SetType( nType )
   METHOD SetTitle( cTitle )
   METHOD Config()
   METHOD Refresh()
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, nType, aData, cTitle, nWidth, nHeight, aColors, lShowGrid, lShowValue ) CLASS HChart
   ::Super:New( cName, NIL, hb_defaultValue( nWidth, 320 ), hb_defaultValue( nHeight, 220 ) )
   ::nType := hb_defaultValue( nType, 1 )
   ::aData := hb_defaultValue( aData, {} )
   ::cTitle := hb_defaultValue( cTitle, "" )
   ::aColors := hb_defaultValue( aColors, {} )
   ::lShowGrid := hb_defaultValue( lShowGrid, .T. )
   ::lShowValue := hb_defaultValue( lShowValue, .T. )
   RETURN Self

METHOD Config() CLASS HChart
   RETURN { "type" => ::nType, "data" => ::aData, "title" => ::cTitle, ;
      "colors" => ::aColors, "grid" => ::lShowGrid, "values" => ::lShowValue }

METHOD Refresh() CLASS HChart
   hd_calljava_s_v( "setchart:" + ::objName + ":" + hb_jsonEncode( ::Config() ) )
   RETURN Self

METHOD SetData( aData ) CLASS HChart
   ::aData := hb_defaultValue( aData, {} )
   RETURN ::Refresh()

METHOD SetColors( aColors ) CLASS HChart
   IF HB_ISARRAY( aColors )
      ::aColors := aColors
      ::Refresh()
   ENDIF
   RETURN Self

METHOD SetType( nType ) CLASS HChart
   IF nType >= 1 .AND. nType <= 3
      ::nType := nType
      ::Refresh()
   ENDIF
   RETURN Self

METHOD SetTitle( cTitle ) CLASS HChart
   ::cTitle := cTitle
   RETURN ::Refresh()

METHOD ToArray( arr ) CLASS HChart
   arr := { "cht:" + ::objName, "chart:" + hb_jsonEncode( ::Config() ) }
   RETURN ::Super:ToArray( arr )

CLASS HSplitter INHERIT HDWidget
   DATA lVertical INIT .T.
   DATA nMinimum INIT 48
   DATA bEndDrag
   METHOD New( cName, nWidth, nHeight, lVertical, nMinimum, bEndDrag )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, nWidth, nHeight, lVertical, nMinimum, bEndDrag ) CLASS HSplitter
   ::lVertical := hb_defaultValue( lVertical, .T. )
   ::Super:New( cName, NIL, hb_defaultValue( nWidth, Iif( ::lVertical, 8, -1 ) ), ;
      hb_defaultValue( nHeight, Iif( ::lVertical, -1, 8 ) ) )
   ::nMinimum := hb_defaultValue( nMinimum, 48 )
   ::bEndDrag := bEndDrag
   RETURN Self

METHOD ToArray( arr ) CLASS HSplitter
   arr := { "spt:" + ::objName, "vertical:" + Iif( ::lVertical, "1", "0" ), ;
      "min:" + hb_ntos( ::nMinimum ) }
   RETURN ::Super:ToArray( arr )

FUNCTION event_Split( cName )
   LOCAL oWindow := hd_getCurrWindow(), oSplitter
   IF oWindow != NIL
      oSplitter := oWindow:FindByName( cName )
      IF oSplitter != NIL .AND. __objHasMsg( oSplitter, "BENDDRAG" ) .AND. HB_ISBLOCK( oSplitter:bEndDrag )
         Eval( oSplitter:bEndDrag, oSplitter )
      ENDIF
   ENDIF
   RETURN ""
