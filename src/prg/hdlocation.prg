/* Android location tracking, explicitly started by the application. */
#include "hbclass.ch"

STATIC s_oLocation

CLASS HDLocation
   DATA bChange, bError, bStatus
   DATA lStarted INIT .F.
   METHOD New( bChange, bError, bStatus ) CONSTRUCTOR
   METHOD Start( nInterval )
   METHOD Stop()
   METHOD GetPosition()
   METHOD GetStatus()
ENDCLASS

METHOD New( bChange, bError, bStatus ) CLASS HDLocation
   ::bChange := bChange
   ::bError := bError
   ::bStatus := bStatus
   RETURN Self

METHOD Start( nInterval ) CLASS HDLocation
   LOCAL cError
   IF s_oLocation != NIL
      RETURN s_oLocation == Self .AND. ::lStarted
   ENDIF
   nInterval := Max( 1000, Int( hb_defaultValue( nInterval, 10000 ) ) )
   s_oLocation := Self
   ::lStarted := .T.
   cError := hd_calljava_s_s( hb_ntos( nInterval ), "locationStart" )
   IF !Empty( cError )
      ::lStarted := .F.
      s_oLocation := NIL
      IF HB_ISBLOCK( ::bError )
         Eval( ::bError, Self, cError )
      ENDIF
      RETURN .F.
   ENDIF
   RETURN .T.

METHOD Stop() CLASS HDLocation
   IF s_oLocation == Self
      hd_calljava_s_s( "", "locationStop" )
      s_oLocation := NIL
   ENDIF
   ::lStarted := .F.
   RETURN Self

METHOD GetPosition() CLASS HDLocation
   LOCAL cPosition := hd_calljava_s_s( "", "locationPosition" ), hPosition
   IF Empty( cPosition )
      RETURN NIL
   ENDIF
   IF hb_jsonDecode( cPosition, @hPosition ) == 0
      RETURN NIL
   ENDIF
   RETURN hPosition

METHOD GetStatus() CLASS HDLocation
   RETURN hd_calljava_s_s( "", "locationStatus" )

/* Called on the Android main thread by the native location service. */
FUNCTION cb_Location( cEvent )
   LOCAL hEvent, oLocation := s_oLocation
   IF oLocation == NIL .OR. hb_jsonDecode( cEvent, @hEvent ) == 0
      RETURN ""
   ENDIF
   DO CASE
   CASE hEvent[ "event" ] == "change"
      IF HB_ISBLOCK( oLocation:bChange )
         Eval( oLocation:bChange, oLocation, hEvent[ "position" ] )
      ENDIF
   CASE hEvent[ "event" ] == "status"
      IF HB_ISBLOCK( oLocation:bStatus )
         Eval( oLocation:bStatus, oLocation, hEvent[ "status" ] )
      ENDIF
   CASE hEvent[ "event" ] == "stopped"
      oLocation:lStarted := .F.
      s_oLocation := NIL
   CASE hEvent[ "event" ] == "error"
      oLocation:lStarted := .F.
      s_oLocation := NIL
      IF HB_ISBLOCK( oLocation:bError )
         Eval( oLocation:bError, oLocation, hEvent[ "message" ] )
      ENDIF
   ENDCASE
   RETURN ""
