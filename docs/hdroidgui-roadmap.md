# HDroidGUI roadmap

Priorities for native Android controls exposed through Harbour.
Evaluate existing classes and methods before adding controls.

| Priority | Capability | Android implementation |
|---:|---|---|
| 1 | Virtualized lists | Existing native ListView |
| 2 | Tile grid | HGridList using native GridView |
| 3 | Selection | HComboBox with native Spinner, dropdown or dialog |
| 4 | Inline text editing | HEditableLabel with bound native text editor |
| 5 | Page navigation | HTab with optional hidden tab bar and page navigation |
| 6 | Sidebar navigation | HDDrawer:Navigate with HTab page selection |
| 7 | Animated visibility | HDWidget:SetVisible / Show / Hide with optional fade duration |
| 8 | Level indicator | HLevelBar with native progress indicator and warning/critical levels |
| 9 | Menu and search | Native options menu and HSearchView with change/submit callbacks |
| 10 | Text and SVG display | Native TextView and ImageView with runtime SVG support |
| 11 | Media playback | HMediaPlayer with native VideoView and playback controls |
