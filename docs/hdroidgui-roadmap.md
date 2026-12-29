# HDroidGUI roadmap

Priorities for native Android controls exposed through Harbour.
Status is based on the classes and commands currently present in the fork.
See the [control reference](controles-hdroidgui.md) and the Android demo
for usage. Evaluate existing classes and methods before adding controls.

| Priority | Capability | Android implementation | Status |
|---:|---|---|---|
| 1 | Virtualized lists | Existing native ListView | Implemented |
| 2 | Tile grid | HGridList using native GridView | Implemented |
| 3 | Selection | HComboBox with native Spinner, dropdown or dialog | Implemented |
| 4 | Inline text editing | HEditableLabel with bound native text editor | Implemented |
| 5 | Page navigation | HTab with optional hidden tab bar and page navigation | Implemented |
| 6 | Sidebar navigation | HDDrawer:Navigate with HTab page selection | Implemented |
| 7 | Animated visibility | HDWidget:SetVisible / Show / Hide with optional fade duration | Implemented |
| 8 | Level indicator | HLevelBar with native progress indicator and warning/critical levels | Implemented |
| 9 | Menu and search | Native options menu and HSearchView with change/submit callbacks | Implemented |
| 10 | Text and SVG display | Native TextView and ImageView with runtime SVG support | Implemented |
| 11 | Media playback | HMediaPlayer with native VideoView and playback controls | Implemented |

## Browse and databases

- Implemented — array and DBF Browse, editable cells, validation, navigation,
  incremental search, column alignment, separators and per-cell styles.
- Implemented — SQLMIX with PostgreSQL and MariaDB/MySQL clients, local DBF
  and LetoDBf client. PostgreSQL TLS connection and SELECT were checked on Android.
- Optional — Oracle SDDOCI requires a separately supplied Android OCI/OCILIB
  SDK. A direct Oracle connection has not been validated.
- To evaluate — desktop GRID parity for multiple selection and interactive
  column resizing, and WinAPI-specific controls as needed.

## GPS and delivery tracking

Implemented in HDroidGUI — HDLocation, Android location permissions,
GPS/network provider selection, foreground service, position and error callbacks,
and the GPS demo tab. See the [manual](manual.md#gps-e-localização-android).

Delivery tracking remains an application feature. The application must
authenticate position uploads, authorize viewers and display the map.

## Deferred delivery tracking

Evaluate a courier app that sends authorized Android location updates to the
store server. Store the delivery and courier IDs, latitude, longitude, update
time and delivery status in LetoDBf. The store map can retrieve the latest
position and update its marker. Consider limited route history, access control,
location consent and Android background-location requirements before implementation.

Status: delivery workflow and server integration deferred. Native GPS is available.
