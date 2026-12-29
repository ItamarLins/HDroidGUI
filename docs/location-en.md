# Android location with HDLocation

Use `LOCATION` to create an `HDLocation` object. The application explicitly
starts and stops tracking. Android requests location permission on first use.
Only one location session can run per application.

```harbour
LOCAL oGPS, oInfo, oStart, oStop
TEXTVIEW oInfo TEXT "Location stopped"
LOCATION oGPS ON CHANGE {|o, hPos| oInfo:SetText( ;
   hb_ValToStr( hPos["latitude"] ) + ", " + hb_ValToStr( hPos["longitude"] ) ) } ;
   ON ERROR {|o, cError| oInfo:SetText( cError ) } ;
   ON STATUS {|o, cStatus| oInfo:SetText( cStatus ) }
BUTTON oStart TEXT "Start GPS" ON CLICK {|| oGPS:Start( 5000 ) }
BUTTON oStop TEXT "Stop GPS" ON CLICK {|| oGPS:Stop() }
```

## Methods and callbacks

- `Start( nInterval )` requests updates in milliseconds, default 10000,
  minimum 1000. Returns a logical value indicating whether the request was
  accepted. Android controls the actual update frequency.
- `Stop()` ends the session and returns the object.
- `GetStatus()` returns the current status string.
- `GetPosition()` returns the last position hash or NIL before a reading.
- `ON CHANGE` receives the object and a position hash.
- `ON ERROR` receives the object and an error message.
- `ON STATUS` receives the object and the new status string.

Statuses are `stopped`, `permission`, `starting`, `acquiring`, `active`
and `error`. Acquiring means the service is running and waiting for a fix.
Active means a position has been received during the session.

The position hash contains `latitude`, `longitude`, `accuracy` in meters,
`speed_mps`, `bearing` in degrees, `time_ms` (Unix milliseconds) and
`provider`. Optional measurements may be null. Check the timestamp for
freshness.

## Android behavior

With precise permission and GPS enabled, HDroidGUI requests the GPS provider.
Otherwise it can use the network provider when available. GPS receives
satellite signals and does not require a SIM or Wi-Fi. A first fix may take
several minutes indoors or with a poor view of the sky. The network provider
is not an automatic timeout fallback while GPS is acquiring.

The library declares location and foreground-service permissions in its
manifest. A user-started foreground service shows a notification according
to Android rules. Stop tracking when it is no longer needed. The service does
not restart after process death.

The GPS tab in the demo provides start and stop controls. Position upload,
authentication, access control and map rendering belong to the application.

## Displaying a position on a map

Create a `WEBVIEW` and call `ShowLocation( nLatitude, nLongitude )` when
a position arrives. Repeated calls move the existing marker.

```harbour
WEBVIEW oMap SIZE -1,280 ZOOMTOOL JSCRIPT
// In the ON CHANGE callback
oMap:ShowLocation( hPos["latitude"], hPos["longitude"] )
```

The GPS demo tab includes this map. Leaflet is bundled with the library;
OpenStreetMap tiles require internet access. Tile requests reveal the viewed
map area to the tile provider. For remote tracking, send positions to an
authenticated server and call the same method with authorized updates on
the viewer. The demo displays the device's own position.
