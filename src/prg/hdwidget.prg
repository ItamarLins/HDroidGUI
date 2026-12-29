/*
 * HDroidGUI - Harbour for Android GUI framework
 * HDWidget
 */

#include "hbclass.ch"

CLASS HDWidget INHERIT HDGUIObject

   DATA oParent
   DATA cText
   DATA nWidth, nHeight
   DATA nMarginL, nMarginT, nMarginR, nMarginB
   DATA nPaddL, nPaddT, nPaddR, nPaddB
   DATA nAlign  INIT 0
   DATA tColor, bColor
   DATA oFont
   DATA oStyle

   DATA objName

   METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont )
   METHOD getText()
   METHOD setText( cText )
   METHOD getSize()
   METHOD setSize( nWidth, nHeight )
   METHOD SetVisible( lVisible, nDuration )
   METHOD Show( nDuration )
   METHOD Hide( nDuration )
   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont ) CLASS HDWidget

   LOCAL nPos

   ::oParent := ::oDefaultParent
   IF !Empty( ::oParent )
      Aadd( ::oParent:aItems, Self )
   ENDIF

   IF Empty( cName ) .OR. ValType( cName ) != "C"
      cName := "_WDG" + Ltrim(Str(HDWindow():nIdWdg++))
   ENDIF

   IF ( nPos :=  RAt( ":", cName ) ) > 0 .OR. ( nPos :=  RAt( ">", cName ) ) > 0
      cName := SubStr( cName, nPos + 1 )
   ENDIF
   ::objName := Upper( cName )

   ::cText := cText
   ::nWidth := nWidth
   ::nHeight := nHeight
   ::tColor := tColor
   ::bColor := bColor
   ::oFont := oFont

   RETURN Self

METHOD getText() CLASS HDWidget

   ::cText := hd_calljava_s_s( "gettxt:" + ::objname + ":" )

   RETURN ::cText

METHOD setText( cText ) CLASS HDWidget

   ::cText := cText
   hd_calljava_s_v( "settxt:" + ::objname + ":" + cText )

   RETURN cText

METHOD getSize() CLASS HDWidget

   LOCAL cSize := hd_calljava_s_s( "getsiz:" + ::objname + ":" )
   LOCAL i, arr := hb_aTokens( cSize, "/" )

   FOR i := 1 TO Len( arr )
      arr[i] := Val( arr[i] )
   NEXT

   RETURN arr

METHOD setSize( nWidth, nHeight ) CLASS HDWidget

   hd_calljava_s_v( "setsiz:" + ::objname + ":" + Iif( nWidth==Nil,"",Ltrim(Str(nWidth)) ) + ;
      "/" + Iif( nHeight==Nil,"",Ltrim(Str(nHeight)) ) )
   RETURN Nil

METHOD SetVisible( lVisible, nDuration ) CLASS HDWidget

   IF ValType( lVisible ) != "L"
      RETURN Self
   ENDIF
   nDuration := Max( 0, Int( hb_defaultValue( nDuration, 0 ) ) )
   hd_calljava_s_v( "setvisible:" + ::objName + ":" + Iif( lVisible, "1", "0" ) + "," + hb_ntos( nDuration ) )

   RETURN Self

METHOD Show( nDuration ) CLASS HDWidget
   RETURN ::SetVisible( .T., nDuration )

METHOD Hide( nDuration ) CLASS HDWidget
   RETURN ::SetVisible( .F., nDuration )

METHOD ToArray( arr ) CLASS HDWidget

   LOCAL s, i

   IF arr == Nil
      arr := {}
   ENDIF

   IF !Empty( ::cText )
      Aadd( arr, "t:" + ::cText )
   ENDIF
   IF  ::nWidth != Nil
      Aadd( arr, "w:" + Ltrim(Str(::nWidth)) )
   ENDIF
   IF ::nHeight != Nil
      Aadd( arr, "h:" + Ltrim(Str(::nHeight)) )
   ENDIF
   IF ::tColor != Nil
      Aadd( arr, "ct:" + Iif( Valtype(::tColor)=="C", ::tColor, hd_ColorN2C(::tColor) ) )
   ENDIF
   IF ::bColor != Nil
      Aadd( arr, "cb:" + Iif( Valtype(::bColor)=="C", ::bColor, hd_ColorN2C(::bColor) ) )
   ENDIF
   IF !Empty( ::oFont )
      Aadd( arr, "f:" + Ltrim(Str(::oFont:typeface)) + "/" + ;
            Ltrim(Str(::oFont:style)) + "/" + Ltrim(Str(::oFont:height)) )
   ENDIF
   IF ::nMarginL != Nil
      Aadd( arr, "ml:" + Ltrim(Str(::nMarginL)) )
   ENDIF
   IF ::nMarginT != Nil
      Aadd( arr, "mt:" + Ltrim(Str(::nMarginT)) )
   ENDIF
   IF ::nMarginR != Nil
      Aadd( arr, "mr:" + Ltrim(Str(::nMarginR)) )
   ENDIF
   IF ::nMarginB != Nil
      Aadd( arr, "mb:" + Ltrim(Str(::nMarginB)) )
   ENDIF
   IF ::nPaddL != Nil
      Aadd( arr, "pl:" + Ltrim(Str(::nPaddL)) )
   ENDIF
   IF ::nPaddT != Nil
      Aadd( arr, "pt:" + Ltrim(Str(::nPaddT)) )
   ENDIF
   IF ::nPaddR != Nil
      Aadd( arr, "pr:" + Ltrim(Str(::nPaddR)) )
   ENDIF
   IF ::nPaddB != Nil
      Aadd( arr, "pb:" + Ltrim(Str(::nPaddB)) )
   ENDIF
   IF ::nAlign != 0
      Aadd( arr, "ali:" + Ltrim(Str(::nAlign)) )
   ENDIF
   IF ::oStyle != Nil
      IF Valtype( ::oStyle ) == "A"
         s := ""
         FOR i := 1 TO Len( ::oStyle )
            s += Iif( i>1, ",", "" ) + Iif( Empty(::oStyle[i]), "", Ltrim(Str(::oStyle[i]:id)) )
         NEXT
         Aadd( arr, "stl:" + s )
      ELSE
         Aadd( arr, "stl:" + Ltrim(Str(::oStyle:id)) )
      ENDIF
   ENDIF

   RETURN arr


CLASS HDLayout INHERIT HDWidget

   DATA aItems   INIT {}
   DATA lHorz

   METHOD New( cName, lHorz, nWidth, nHeight, bcolor, oFont )
   METHOD FindByName( cName )
   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, lHorz, nWidth, nHeight, bcolor, oFont ) CLASS HDLayout

   ::Super:New( cName,, nWidth, nHeight,, bcolor, oFont )
   ::oDefaultParent := Self

   ::lHorz := !Empty( lHorz )
   ::nWidth := nWidth
   ::nHeight := nHeight
   ::bColor := bColor

   RETURN Self

METHOD FindByName( cName ) CLASS HDLayout
 
   LOCAL aItems := ::aItems, oItem, o

   FOR EACH oItem IN aItems
      IF !Empty( oItem:objname ) .AND. oItem:objname == cName
         RETURN oItem
      ELSEIF __ObjHasMsg( oItem, "AITEMS" ) .AND. !Empty( o := oItem:FindByName( cName ) )
         RETURN o
      ENDIF
   NEXT

   RETURN Nil

METHOD ToArray( arr ) CLASS HDLayout

   LOCAL i, nLen := Len( ::aItems ), arr1

   IF arr == Nil
      arr := {}
   ENDIF

   Aadd( arr, "lay:" + ::objname )
   IF !Empty( ::lHorz )
      Aadd( arr, "o:h" )
   ELSE
      Aadd( arr, "o:v" )
   ENDIF
   ::Super:ToArray( arr )

   Aadd( arr, arr1 := {} )
   FOR i := 1 TO nLen
      Aadd( arr1, ::aItems[i]:ToArray() )
   NEXT

   RETURN arr


/* Container com legenda e borda opcionais. */
CLASS HDPanel INHERIT HDLayout
   DATA xBorderColor
   DATA lNoBorder INIT .F.
   METHOD New( cName, cTitle, lHorz, nWidth, nHeight, bColor, tColor, oFont, xBorderColor, lNoBorder, oStyle )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, cTitle, lHorz, nWidth, nHeight, bColor, tColor, oFont, xBorderColor, lNoBorder, oStyle ) CLASS HDPanel
   ::Super:New( cName, lHorz, nWidth, nHeight, bColor, oFont )
   ::cText := cTitle
   ::tColor := tColor
   ::xBorderColor := xBorderColor
   ::lNoBorder := lNoBorder == .T.
   ::oStyle := oStyle
   RETURN Self

METHOD ToArray( arr ) CLASS HDPanel
   arr := ::Super:ToArray( arr )
   arr[1] := "pnl:" + ::objName
   IF ::lNoBorder
      Aadd( arr, "noborder:1" )
   ELSEIF ::xBorderColor != NIL
      Aadd( arr, "border:" + Iif( HB_ISCHAR( ::xBorderColor ), ::xBorderColor, hd_ColorN2C( ::xBorderColor ) ) )
   ENDIF
   RETURN arr


CLASS HDLeftPanel INHERIT HDPanel
   DATA lCollapsed INIT .F.
   DATA lAutoCollapse INIT .F.
   DATA bOnCollapse, bOnExpand
   METHOD New( cName, cTitle, lHorz, nWidth, nHeight, bColor, tColor, oFont, xBorderColor, lNoBorder, lCollapsed )
   METHOD ToArray( arr )
   METHOD SetCollapsed( lCollapsed )
   METHOD ToggleCollapse()
   METHOD SetAutoCollapse( lEnabled )
ENDCLASS

METHOD New( cName, cTitle, lHorz, nWidth, nHeight, bColor, tColor, oFont, xBorderColor, lNoBorder, lCollapsed ) CLASS HDLeftPanel
   ::Super:New( cName, cTitle, lHorz, nWidth, nHeight, bColor, tColor, oFont, xBorderColor, lNoBorder )
   ::lCollapsed := lCollapsed == .T.
   RETURN Self

METHOD ToArray( arr ) CLASS HDLeftPanel
   arr := ::Super:ToArray( arr )
   Aadd( arr, "side:1" )
   IF ::lCollapsed
      Aadd( arr, "collapsed:1" )
   ENDIF
   IF ::lAutoCollapse
      Aadd( arr, "auto:1" )
   ENDIF
   RETURN arr

METHOD SetCollapsed( lCollapsed ) CLASS HDLeftPanel
   IF !HB_ISLOGICAL( lCollapsed ) .OR. ::lCollapsed == lCollapsed
      RETURN ::lCollapsed
   ENDIF
   ::lCollapsed := lCollapsed
   hd_calljava_s_v( "setcollapse:" + ::objName + ":" + Iif( lCollapsed, "1", "0" ) )
   IF lCollapsed .AND. HB_ISBLOCK( ::bOnCollapse )
      Eval( ::bOnCollapse, Self )
   ELSEIF !lCollapsed .AND. HB_ISBLOCK( ::bOnExpand )
      Eval( ::bOnExpand, Self )
   ENDIF
   RETURN ::lCollapsed

METHOD ToggleCollapse() CLASS HDLeftPanel
   RETURN ::SetCollapsed( !::lCollapsed )

METHOD SetAutoCollapse( lEnabled ) CLASS HDLeftPanel
   IF HB_ISLOGICAL( lEnabled )
      ::lAutoCollapse := lEnabled
      hd_calljava_s_v( "setauto:" + ::objName + ":" + Iif( lEnabled, "1", "0" ) )
   ENDIF
   RETURN ::lAutoCollapse


CLASS HDDrawer INHERIT HDLayout
   DATA lOpen INIT .F.
   DATA bOnOpen, bOnClose
   METHOD New( cName, cTitle, nWidth )
   METHOD ToArray( arr )
   METHOD SetOpen( lOpen )
   METHOD Open()
   METHOD Close()
   METHOD Toggle()
   METHOD NativeClosed()
   METHOD Navigate( oTabs, nPage )
ENDCLASS

METHOD New( cName, cTitle, nWidth ) CLASS HDDrawer
   ::Super:New( cName, .F., nWidth, -1 )
   ::cText := cTitle
   RETURN Self

METHOD ToArray( arr ) CLASS HDDrawer
   arr := ::Super:ToArray( arr )
   arr[1] := "drw:" + ::objName
   RETURN arr

METHOD SetOpen( lOpen ) CLASS HDDrawer
   IF HB_ISLOGICAL( lOpen ) .AND. ::lOpen != lOpen
      ::lOpen := lOpen
      hd_calljava_s_v( "setdrawer:" + ::objName + ":" + Iif( lOpen, "1", "0" ) )
      IF lOpen .AND. HB_ISBLOCK( ::bOnOpen )
         Eval( ::bOnOpen, Self )
      ELSEIF !lOpen .AND. HB_ISBLOCK( ::bOnClose )
         Eval( ::bOnClose, Self )
      ENDIF
   ENDIF
   RETURN ::lOpen

METHOD Open() CLASS HDDrawer
   RETURN ::SetOpen( .T. )

METHOD Close() CLASS HDDrawer
   RETURN ::SetOpen( .F. )

METHOD Toggle() CLASS HDDrawer
   RETURN ::SetOpen( !::lOpen )

METHOD Navigate( oTabs, nPage ) CLASS HDDrawer
   IF HB_ISOBJECT( oTabs ) .AND. __objHasMsg( oTabs, "GOPAGE" )
      IF oTabs:GoPage( nPage )
         ::Close()
         RETURN .T.
      ENDIF
   ENDIF
   RETURN .F.

METHOD NativeClosed() CLASS HDDrawer
   IF ::lOpen
      ::lOpen := .F.
      IF HB_ISBLOCK( ::bOnClose )
         Eval( ::bOnClose, Self )
      ENDIF
   ENDIF
   RETURN NIL


CLASS HDTextView INHERIT HDWidget

   DATA lVScroll INIT .F.
   DATA lHScroll INIT .F.

   METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, lVScroll, lHScroll )
   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, lVScroll, lHScroll ) CLASS HDTextView

   ::Super:New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont )
   ::lVScroll := lVScroll
   ::lHScroll := lHScroll

   RETURN Self

METHOD ToArray( arr ) CLASS HDTextView

   IF arr == Nil
      arr := {}
   ENDIF

   Aadd( arr, "txt:" + ::objname )
   IF !Empty( ::lVScroll )
      Aadd( arr, "vscroll:t" )
   ENDIF
   IF !Empty( ::lHScroll )
      Aadd( arr, "hscroll:t" )
   ENDIF

   RETURN ::Super:ToArray( arr )


CLASS HDButton INHERIT HDWidget

   DATA bClick

   METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, bClick )
   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, bClick ) CLASS HDButton

   ::Super:New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont )

   ::bClick := bClick

   RETURN Self

METHOD ToArray( arr ) CLASS HDButton

   IF arr == Nil
      arr := {}
   ENDIF

   Aadd( arr, "btn:" + ::objname )
   IF ::bClick != Nil
      Aadd( arr, "bcli:1" )
   ENDIF

   RETURN ::Super:ToArray( arr )


CLASS HDEdit INHERIT HDWidget

   DATA cHint, cInputType
   DATA lPass      INIT .F.
   DATA lReveal    INIT .F.
   DATA bKeyDown, bChange, nMaxLength

   METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, cHint, lPass, bKeyDown, cInputType, lReveal )
   METHOD GetValue()
   METHOD getCursorPos( n )
   METHOD setCursorPos( nPos )
   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, cHint, lPass, bKeyDown, cInputType, lReveal ) CLASS HDEdit

   ::Super:New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont )
   ::cHint := cHint
   ::cInputType := cInputType
   IF Valtype( lPass ) == "L"
      ::lPass := lPass
   ENDIF
   ::lReveal := lReveal == .T.
   ::bKeyDown := bKeyDown

   RETURN Self

METHOD GetValue() CLASS HDEdit
   RETURN ::getText()

METHOD getCursorPos( n ) CLASS HDEdit

   LOCAL nPos := Val( hd_calljava_s_s( Iif( Empty(n).OR.n==1,"getsels:","getsele:" ) + ::objname + ":" ) )

   RETURN nPos

METHOD setCursorPos( nPos ) CLASS HDEdit

   hd_calljava_s_v( "setsels:" + ::objname + ":" + Ltrim(Str(nPos)) )

   RETURN Nil

METHOD ToArray( arr ) CLASS HDEdit

   IF arr == Nil
      arr := {}
   ENDIF

   Aadd( arr, "edi:" + ::objname )
   IF ::cHint != Nil
      Aadd( arr, "hint:" + ::cHint )
   ENDIF
   IF HB_ISCHAR( ::cInputType )
      Aadd( arr, "input:" + Lower( ::cInputType ) )
   ENDIF
   IF ::lPass
      Aadd( arr, "pass:" )
      IF ::lReveal
         Aadd( arr, "reveal:" )
      ENDIF
   ENDIF
   IF ::bKeyDown != Nil
      Aadd( arr, "bkey:1" )
   ENDIF
   IF HB_ISBLOCK( ::bChange )
      AAdd( arr, "chg:1" )
   ENDIF
   IF HB_ISNUMERIC( ::nMaxLength )
      AAdd( arr, "maxlen:" + hb_ntos( ::nMaxLength ) )
   ENDIF

   RETURN ::Super:ToArray( arr )


CLASS HDCheckBox INHERIT HDWidget

   DATA lValue  INIT .F.
   DATA bChange

   METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, lInit )
   METHOD Value( lValue ) SETGET
   METHOD GetValue()
   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, lInit ) CLASS HDCheckBox

   ::Super:New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont )
   IF Valtype( lInit ) == "L"
      ::lValue := lInit
   ENDIF

   RETURN Self

METHOD Value( lValue ) CLASS HDCheckBox

   IF lValue != Nil
      IF ValType( lValue ) != "L"
         lValue := .F.
      ENDIF
      hd_calljava_s_v( "setval:" + ::objname + ":" + iif( lValue,"1","0" ) )
      RETURN ( ::lValue := lValue )
   ENDIF

   RETURN ( ::lValue := ( hd_calljava_s_s( "getval:" + ::objname + ":" ) == "1" ) )

METHOD GetValue() CLASS HDCheckBox

   RETURN ::Value()

METHOD ToArray( arr ) CLASS HDCheckBox

   IF arr == Nil
      arr := {}
   ENDIF

   Aadd( arr, "che:" + ::objname )
   IF ::lValue
      Aadd( arr, "v:1" )
   ENDIF
   IF HB_ISBLOCK( ::bChange )
      Aadd( arr, "chg:1" )
   ENDIF

   RETURN ::Super:ToArray( arr )

CLASS HDWebView INHERIT HDWidget

   DATA lZoom INIT .F.
   DATA lJS INIT .F.

   METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, lZoom, lJS )
   METHOD Navigate( cUrl )
   METHOD ShowLocation( nLatitude, nLongitude )
   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, lZoom, lJS ) CLASS HDWebView

   ::Super:New( cName, cText, nWidth, nHeight,, bcolor )
   ::lZoom := lZoom
   ::lJS := lJS

   RETURN Self

METHOD Navigate( cUrl ) CLASS HDWebView
   IF ValType( cUrl ) == "C"
      ::cText := cUrl
      hd_calljava_s_v( "weburl:" + ::objName + ":" + cUrl )
   ENDIF
   RETURN Self

METHOD ShowLocation( nLatitude, nLongitude ) CLASS HDWebView
   IF HB_ISNUMERIC( nLatitude ) .AND. HB_ISNUMERIC( nLongitude )
      IF Abs( nLatitude ) <= 90 .AND. Abs( nLongitude ) <= 180
         hd_calljava_s_v( "webpos:" + ::objName + ":" + hb_ntos( nLatitude ) + "," + hb_ntos( nLongitude ) )
      ENDIF
   ENDIF
   RETURN Self

METHOD ToArray( arr ) CLASS HDWebView

   IF arr == Nil
      arr := {}
   ENDIF

   Aadd( arr, "web:" + ::objname )
   IF !Empty( ::lZoom )
      Aadd( arr, "zoom:t" )
   ENDIF
   IF !Empty( ::lJS )
      Aadd( arr, "js:t" )
   ENDIF

   RETURN ::Super:ToArray( arr )

CLASS HDImageView INHERIT HDWidget

   DATA cUri

   METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, cUri )
   METHOD SetImage( cPath )
   METHOD ToArray( arr )

ENDCLASS

METHOD New( cName, cText, nWidth, nHeight, tcolor, bcolor, oFont, cUri ) CLASS HDImageView

   ::Super:New( cName,, nWidth, nHeight,, bcolor )

   ::cUri := cUri

   RETURN Self

METHOD SetImage( cPath ) CLASS HDImageView

   IF Valtype( cPath ) == "C"
      hd_calljava_s_v( "setimg:" + ::objname + ":" + cPath )
   ENDIF

   RETURN Nil

METHOD ToArray( arr ) CLASS HDImageView

   IF arr == Nil
      arr := {}
   ENDIF

   Aadd( arr, "img:" + ::objname )
   IF !Empty( ::cUri )
      Aadd( arr, "uri:" + ::cUri )
   ENDIF


   RETURN ::Super:ToArray( arr )

/* Native Android audio/video playback within the application view. */
CLASS HMediaPlayer INHERIT HDWidget
   DATA cUri, lControls, bEnd, bError
   METHOD New( cName, cUri, nWidth, nHeight, lControls, bEnd, bError )
   METHOD ToArray( arr )
   METHOD SetSource( cUri )
   METHOD Play()
   METHOD Pause()
   METHOD Stop()
   METHOD Seek( nMilliseconds )
   METHOD Position()
   METHOD Duration()
ENDCLASS

METHOD New( cName, cUri, nWidth, nHeight, lControls, bEnd, bError ) CLASS HMediaPlayer
   ::Super:New( cName,, nWidth, nHeight )
   ::cUri := hb_defaultValue( cUri, "" )
   ::lControls := hb_defaultValue( lControls, .T. )
   ::bEnd := bEnd
   ::bError := bError
   RETURN Self

METHOD ToArray( arr ) CLASS HMediaPlayer
   arr := { "media:" + ::objName, "uri:" + ::cUri, "controls:" + Iif( ::lControls, "1", "0" ) }
   IF HB_ISBLOCK( ::bEnd )
      AAdd( arr, "done:1" )
   ENDIF
   IF HB_ISBLOCK( ::bError )
      AAdd( arr, "err:1" )
   ENDIF
   RETURN ::Super:ToArray( arr )

METHOD SetSource( cUri ) CLASS HMediaPlayer
   ::cUri := hb_defaultValue( cUri, "" )
   hd_calljava_s_v( "mediasrc:" + ::objName + ":" + ::cUri )
   RETURN Self

METHOD Play() CLASS HMediaPlayer
   hd_calljava_s_v( "mediaact:" + ::objName + ":play" )
   RETURN Self

METHOD Pause() CLASS HMediaPlayer
   hd_calljava_s_v( "mediaact:" + ::objName + ":pause" )
   RETURN Self

METHOD Stop() CLASS HMediaPlayer
   hd_calljava_s_v( "mediaact:" + ::objName + ":stop" )
   RETURN Self

METHOD Seek( nMilliseconds ) CLASS HMediaPlayer
   hd_calljava_s_v( "mediaact:" + ::objName + ":" + hb_ntos( Max( 0, Int( nMilliseconds ) ) ) )
   RETURN Self

METHOD Position() CLASS HMediaPlayer
   RETURN Val( hd_calljava_s_s( "mediatime:" + ::objName + ":position" ) )

METHOD Duration() CLASS HMediaPlayer
   RETURN Val( hd_calljava_s_s( "mediatime:" + ::objName + ":duration" ) )
