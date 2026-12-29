/*
 * HDroidGUI - Harbour for Android GUI framework
 * 
 */
#include "hdroidgui.ch"

MEMVAR hrbHandle

STATIC bLocalNetwork

FUNCTION event_Menu( cName )

   LOCAL oWnd := Atail( HDWindow():aWindows ), id := Val(Substr(cName,2))

   IF Valtype( oWnd:aMenu ) == "A" .AND. id > 0 .AND. id <= Len( oWnd:aMenu )
      Eval( oWnd:aMenu[id,3] )
   ENDIF

   RETURN Nil

FUNCTION event_BtnClick( cName )

   LOCAL oWnd := Atail( HDWindow():aWindows ), oItem

   IF ":" $ cName
      RETURN event_TreeClick( cName )
   ENDIF
   oItem := oWnd:FindByName( cName )
   IF oItem != NIL .AND. __ObjHasMsg( oItem, "BSUBMIT" ) .AND. HB_ISBLOCK( oItem:bSubmit )
      RETURN Eval( oItem:bSubmit, oItem, oItem:GetValue() )
   ENDIF
   IF __ObjHasMsg( oWnd, "ONBTNCLICK" )
      RETURN oWnd:onBtnClick( cName )
   ELSE
      oItem := oWnd:FindByName( cName )
      IF !Empty( oItem ) .AND. __ObjHasMsg( oItem, "BCLICK" ) .AND. !Empty( oItem:bClick )
         RETURN Eval( oItem:bClick )
      ENDIF    
   ENDIF

   RETURN ""

FUNCTION event_KeyDown( cName )

   LOCAL oItem
   LOCAL nPos := At( ":", cName ), nKey := Val( Substr( cName, nPos+1 ) )

   cName := Left( cName, nPos-1 )
   oItem := Atail( HDWindow():aWindows ):FindByName( cName )

   IF Empty( oItem ) .OR. !__ObjHasMsg( oItem, "BKEYDOWN" ) .OR. Empty( oItem:bKeyDown )
      RETURN "0"
   ENDIF

   RETURN Eval( oItem:bKeyDown, nKey )

FUNCTION event_Timer( cName )

   RETURN HDTimer():TimerFunc( cName )

FUNCTION event_Back()

   LOCAL oWnd := hd_getCurrWindow(), bBack := oWnd:bBack

   IF !Empty( bBack )
      Eval( bBack )
      RETURN "0"
   ENDIF

   RETURN "1"

FUNCTION cb_Browse( cCmd )
   
   LOCAL nPos := hb_At( ":",cCmd,5 ), sq, nRow, i
   LOCAL oItem := Atail( HDWindow():aWindows ):FindByName( Substr( cCmd, 5, nPos-5 ) )

   IF Empty( oItem ) .AND. Len(HDWindow():aWindows) > 1
      oItem := HDWindow():aWindows[Len(HDWindow():aWindows)-1]:FindByName( Substr( cCmd, 5, nPos-5 ) )
   ENDIF
   IF !Empty( oItem )
      IF ( sq := Left( cCmd,3 ) ) == "row"
         RETURN oItem:GetRow( Val( Substr( cCmd, nPos+1 ) ) + 1 )
      ELSEIF sq == "cou"
         RETURN LTrim( Str( oItem:RowCount() ) )
      ELSEIF sq == "col"
         RETURN hb_ntos( oItem:SetColumn( Val( Substr( cCmd, nPos+1 ) ) ) )
      ELSEIF sq == "nav"
         sq := Substr( cCmd, nPos+1 )
         RETURN hb_ntos( oItem:Navigate( hb_TokenGet( sq, 1, ":" ), Val( hb_TokenGet( sq, 2, ":" ) ), Val( hb_TokenGet( sq, 3, ":" ) ) ) )
      ELSEIF sq == "src"
         RETURN hb_ntos( oItem:Search( Substr( cCmd, nPos+1 ) ) )
      ELSEIF sq == "pos"
         sq := Substr( cCmd, nPos+1 )
         oItem:GoTo( Val( sq ) + 1 )
         IF HB_ISBLOCK( oItem:bPosChange )
            Eval( oItem:bPosChange, oItem )
         ENDIF
         RETURN "1"
      ELSEIF sq == "rck"
         sq := Substr( cCmd, nPos+1 )
         nRow := Val( hb_TokenGet( sq, 1, ":" ) ) + 1
         oItem:GoTo( nRow )
         IF HB_ISBLOCK( oItem:bRClick )
            Eval( oItem:bRClick, oItem, nRow, Val( hb_TokenGet( sq, 2, ":" ) ) + 1 )
         ENDIF
         RETURN "1"
      ELSEIF sq == "sty"
         sq := Substr( cCmd, nPos+1 )
         RETURN oItem:CellStyles( Val( hb_TokenGet( sq, 1, ":" ) ) + 1, hb_TokenGet( sq, 2, ":" ) == "1" )
      ELSEIF sq == "hdr" .OR. sq == "opt" .OR. sq == "key"
         sq := Substr( cCmd, nPos+1 )
         nRow := Val( hb_TokenGet( sq, 1, ":" ) )
         i := Val( hb_TokenGet( sq, 2, ":" ) )
         IF sq == NIL .OR. i < 1 .OR. i > Len( oItem:aColumns )
            RETURN ""
         ENDIF
         IF Left( cCmd, 3 ) == "hdr"
            IF HB_ISBLOCK( oItem:aColumns[i]:bHeadClick )
               Eval( oItem:aColumns[i]:bHeadClick, oItem, i, 0, 0 )
            ENDIF
            RETURN "1"
         ENDIF
         IF nRow < 1 .OR. nRow > oItem:RowCount()
            RETURN ""
         ENDIF
         oItem:GoTo( nRow )
         IF Left( cCmd, 3 ) == "opt"
            RETURN hb_jsonEncode( hb_defaultValue( oItem:aColumns[i]:aList, {} ) )
         ENDIF
         IF HB_ISBLOCK( oItem:aColumns[i]:bKeyDown )
            RETURN Iif( Eval( oItem:aColumns[i]:bKeyDown, oItem, Val( hb_TokenGet( sq, 3, ":" ) ), i ) == .T., "1", "0" )
         ENDIF
         RETURN "0"
      ELSEIF sq == "edi"
         sq := Substr( cCmd, nPos+1 )
         RETURN oItem:EditInfo( Val( hb_TokenGet( sq, 1, ":" ) ), Val( hb_TokenGet( sq, 2, ":" ) ) )
      ELSEIF sq == "put"
         sq := Substr( cCmd, nPos+1 )
         IF hb_jsonDecode( sq, @sq ) > 0 .AND. HB_ISARRAY( sq ) .AND. Len( sq ) == 3
            RETURN Iif( oItem:EditValue( sq[1], sq[2], sq[3] ), "1", "0" )
         ENDIF
         RETURN "0"
      ELSEIF sq == "sel"
         oItem:GoTo( Val( Substr( cCmd, nPos+1 ) ) + 1 )
         RETURN "1"
      ELSEIF sq == "cli"
         oItem:GoTo( nRow := ( Val( Substr( cCmd, nPos+1 ) ) + 1 ) )
         RETURN Iif( !Empty(oItem:bClick), Eval( oItem:bClick, oItem, nRow ), "0" )
      ELSEIF sq == "lng"
         oItem:GoTo( nRow := ( Val( Substr( cCmd, nPos+1 ) ) + 1 ) )
         RETURN Iif( !Empty(oItem:bLong), Eval( oItem:bLong, oItem, nRow ), "0" )
      ELSEIF sq == "che"
         sq := Substr( cCmd, nPos+1 )
         nPos := At( ":", sq )
         nRow := ( Val(sq) + 1 )
         IF Empty(oItem:bCheck)
            FOR i := 1 TO Len(oItem:aColumns)
               IF oItem:aColumns[i]:lBool
                  Eval( oItem:aColumns[i]:block, oItem:aColumns[i], i, nRow, (Substr(sq,nPos+1,1)=="1") )
                  RETURN ""
               ENDIF
            NEXT
         ENDIF
         RETURN Eval( oItem:bCheck, oItem, nRow, (Substr(sq,nPos+1,1)=="1") )
      ENDIF
   ENDIF

   RETURN ""

FUNCTION cb_Style( cId )

   RETURN HDStyle():toString( Val(cId) )

FUNCTION cb_Photo( cPath, b )

   STATIC block

   IF Valtype(b) == "B"
      block := b
   ELSEIF Valtype(cPath) == "C" .AND. Valtype(block) == "B"
      Eval( block, cPath )
   ENDIF

   RETURN "0"

FUNCTION hd_takePhoto( cDir, cName, block )

   IF Valtype(block) == "B"
      cb_Photo( , block )
   ENDIF
   hd_calljava_s_v( "photo:" + Iif( Empty(cDir),"",cDir ) + ":" + Iif( Empty(cName),"",cName ) + ":" )

   RETURN Nil

FUNCTION hd_callPhone( cNumber )

   IF Valtype( cNumber ) == "C"
      hd_calljava_s_v( "tel:" + cNumber + ":" )
   ENDIF

   RETURN Nil

FUNCTION hd_WrLog( cMessage )
   RETURN hd_calljava_s_v( cMessage, "hlog" )

FUNCTION hd_Toast( cMessage )
   RETURN hd_calljava_s_v( cMessage, "toast" )

FUNCTION hd_cpFromAsset( cFileIn, cFileOut )
   RETURN hd_calljava_s_v( "cpasset:" + cFileIn + ":" + cFileOut + ":" )

FUNCTION hd_getSysDir( cType )
   RETURN hd_calljava_s_s( Iif( Empty(cType),"ext",cType ), "getSysDir" )

FUNCTION hd_RequestLocalNetwork( bResult )

   IF !HB_ISBLOCK( bResult ) .OR. bLocalNetwork != NIL
      RETURN .F.
   ENDIF

   bLocalNetwork := bResult
   hd_calljava_s_v( "", "requestLocalNetwork" )

   RETURN .T.

FUNCTION cb_LocalNetwork( cResult )

   LOCAL bResult := bLocalNetwork

   bLocalNetwork := NIL
   IF HB_ISBLOCK( bResult )
      Eval( bResult, cResult == "1" )
   ENDIF

   RETURN ""

FUNCTION hd_LockOrient()
   RETURN hd_calljava_s_v( "lock:" )

FUNCTION hd_UnLockOrient()
   RETURN hd_calljava_s_v( "unlock:" )

FUNCTION hd_ColorN2C( nColor )

   LOCAL s := "#", n1, n2, i

   FOR i := 0 to 2
      n1 := hb_BitAnd( hb_BitShift( nColor,-i*8-4 ), 15 )
      n2 := hb_BitAnd( hb_BitShift( nColor,-i*8 ), 15 )
      s += Chr( Iif(n1<10,n1+48,n1+55) ) + Chr( Iif(n2<10,n2+48,n2+55) )
   NEXT

   RETURN s

FUNCTION hd_Version( n )

   IF !Empty( n )
      IF n == 1
         RETURN HDROIDGUI_VERSION
      ELSEIF n == 2
         RETURN HDROIDGUI_BUILD
      ENDIF
   ENDIF

   RETURN "HDroidGUI " + HDROIDGUI_VERSION + " Build " + Ltrim(Str(HDROIDGUI_BUILD))

FUNCTION hd_getScreenSize()

   LOCAL s := hd_calljava_s_s( "getscrsiz:" )
   LOCAL i, arr := hb_aTokens( s, "/" )

   FOR i := 1 TO Len( arr )
      arr[i] := Val( arr[i] )
   NEXT

   RETURN arr

FUNCTION hd_setMargins( oWidget, ml, mt, mr, mb )

   IF PCount() == 2
      mt := mr := mb := ml
   ENDIF
   IF PCount() == 3
      mr := ml
      mb := mt
   ENDIF
   oWidget:nMarginL := ml
   oWidget:nMarginT := mt
   oWidget:nMarginR := mr
   oWidget:nMarginB := mb

   RETURN Nil

FUNCTION hd_setPadding( oWidget, pl, pt, pr, pb )

   IF PCount() == 2
      pt := pr := pb := pl
   ENDIF
   IF PCount() == 3
      pr := pl
      pb := pt
   ENDIF
   oWidget:nPaddL := pl
   oWidget:nPaddT := pt
   oWidget:nPaddR := pr
   oWidget:nPaddB := pb

   RETURN Nil

FUNCTION hd_MsgInfo( cMessage, bExit )

   LOCAL oDlg, oBtn

   INIT DIALOG oDlg TITLE cMessage ON EXIT bExit

   BUTTON oBtn TEXT "Ok"

   ACTIVATE DIALOG oDlg

   RETURN Nil

FUNCTION hd_MsgYesNo( cMessage, bExit )

   LOCAL oDlg, oBtnYes, oBtnNo

   INIT DIALOG oDlg TITLE cMessage ON EXIT bExit

   BUTTON oBtnYes TEXT "Yes"
   BUTTON oBtnNo TEXT "No"

   ACTIVATE DIALOG oDlg

   RETURN Nil

FUNCTION hd_MsgGet( cMessage, cText, cHint, bExit )

   LOCAL oDlg, oEdit1, oBtn

   INIT DIALOG oDlg TITLE cMessage ON EXIT bExit

   EDITBOX oEdit1
   IF cText != Nil
      oEdit1:cText := cText
   ENDIF
   IF cHint != Nil
      oEdit1:cHint := cHint
   ENDIF
   BUTTON oBtn TEXT "Ok"

   ACTIVATE DIALOG oDlg

   RETURN Nil

FUNCTION hd_Progress( symfunc, cTitle, cMess, bNext, aData )

   LOCAL oTimer
   LOCAL bTimer := {||
      IF !oTimer:cargo
         oTimer:End()
         hd_calljava_s_v( "pdend:" )
         IF bNext != Nil
            Eval( bNext )
         ENDIF
      ENDIF
      Return Nil
   }

   IF !Empty( symfunc ) .AND. Valtype( symfunc ) $ "SB"
      SET TIMER oTimer VALUE 300 ACTION bTimer
      oTimer:cargo := .T.

      hb_threadDetach( hb_threadStart( symfunc, oTimer, aData ) )
      hd_calljava_s_v( "pdstart:" + Iif(Empty(cTitle),"Progress",cTitle)+":" + Iif(Empty(cMess),"Wait",cMess) + ":" )
   ENDIF

   RETURN Nil

FUNCTION hd_ThreadClosed( oTimer )

   oTimer:cargo := .F.

   RETURN Nil

FUNCTION hd_getCurrWindow()

   RETURN Atail( HDWindow():aWindows )


FUNCTION hd_HrbLoad( cName )

   LOCAL cVarHandle := "HRBHANDLE"
   LOCAL sRet := ""
   LOCAL bOldError

   IF !__mvExist( "HRBHANDLE" )
      PUBLIC hrbHandle
   ENDIF

   IF Empty( hrbHandle )
      bOldError := ErrorBlock( { |e|break( e ) } )
      BEGIN SEQUENCE
         hrbHandle := hb_hrbLoad( 4, hd_HomeDir() + cName )
         sRet := "0"
      RECOVER
         FErase( hd_HomeDir() + cName )
         sRet := "1"
      END SEQUENCE
      ErrorBlock( bOldError )
   ENDIF

   RETURN sRet

FUNCTION hd_Main( cAppType )

   LOCAL hf, oWnd, sMainFunc := "HDROIDMAIN"
   //LOCAL bOldError
   STATIC lFirst := .T.

   IF lFirst
      ErrorBlock( {|oError|DefError(oError)} )
   ENDIF
   HDWindow():lMain := .T.
   IF cAppType == "1"
      IF !Empty( hf := hb_hrbGetFunsym( hrbHandle, sMainFunc ) )
         //bOldError := ErrorBlock( { |e|break( e ) } )
         BEGIN SEQUENCE
            oWnd := Do( hf, lFirst )
         END SEQUENCE
         //ErrorBlock( bOldError )
      ELSE
         RETURN ""
      ENDIF
   ELSEIF cAppType == "2"
      IF Type( sMainFunc+"()" ) == "U"
         RETURN ""
      ELSE
         //bOldError := ErrorBlock( { |e|break( e ) } )
         BEGIN SEQUENCE
            oWnd := &(sMainFunc+"("+Iif(lFirst,".t.",".f.")+")")
         END SEQUENCE
         //ErrorBlock( bOldError )
      ENDIF
   ENDIF
   lFirst := .F.
   HDWindow():lMain := .F.

   RETURN ""

FUNCTION hd_InitWindow( cId )

   LOCAL aWindows := HDWindow():aWindows, i, aBack

   IF !Empty( cId )
      FOR i := Len( aWindows ) TO 1 STEP -1
         IF aWindows[i]:id == cId
            aWindows[i]:Init()
            EXIT
         ENDIF
      NEXT
      IF i == 0
         aBack := HDWindow():aBackupW
         FOR i := Len( aBack ) TO 1 STEP -1
            IF aBack[i]:id == cId
               AAdd( aWindows, aBack[i] )
               ADel( aBack, i )
               ASize( HDWindow():aBackupW, Len(HDWindow():aBackupW)-1 )
               Atail( aWindows ):Init()
            ENDIF
         NEXT
      ENDIF
   ENDIF

   RETURN "1"

FUNCTION hd_CloseAct( cId )

   IF !Empty( HDWindow():aWindows )
      HDWindow():Close( cId )
   ENDIF

   RETURN "1"

#include "error.ch"
STATIC FUNCTION DefError( oError )

   LOCAL cMessage, cDOSError, n

   // By default, division by zero results in zero
   IF oError:genCode == EG_ZERODIV .AND. oError:canSubstitute
      RETURN 0
   ENDIF

   // By default, retry on RDD lock error failure */
   IF oError:genCode == EG_LOCK .AND. oError:canRetry
      RETURN .T.
   ENDIF

   // Set NetErr() of there was a database open error
   IF oError:genCode == EG_OPEN .AND. oError:osCode == 32 .AND. oError:canDefault
      NetErr( .T. )
      RETURN .F.
   ENDIF

   // Set NetErr() if there was a lock error on dbAppend()
   IF oError:genCode == EG_APPENDLOCK .AND. oError:canDefault
      NetErr( .T. )
      RETURN .F.
   ENDIF

   cMessage := hb_ValToStr( oError:subsystem ) + "/" + hb_ValToStr( oError:subCode ) + ;
      " " + hb_ValToStr( oError:description ) + " " + hb_ValToStr( oError:operation )
   IF ! Empty( oError:osCode )
      cDOSError := hb_StrFormat( "(DOS Error %1$d)", oError:osCode )
   ENDIF

   IF cDOSError != NIL
      cMessage += " " + cDOSError
   ENDIF

   n := 1
   DO WHILE ! Empty( ProcName( ++n ) )
      cMessage += Chr( 13 ) + Chr( 10 ) + "Called from " + ProcFile( n ) + "->" + ProcName( n ) + "(" + AllTrim( Str( ProcLine( n ++ ) ) ) + ")"
   ENDDO

   hd_wrlog( cMessage )
   hd_Toast( "Harbour error" )
   BREAK(oError)

   RETURN .F.

FUNCTION event_PanelToggle( cName )
   LOCAL oWnd := Atail( HDWindow():aWindows ), oPanel
   IF oWnd != NIL
      oPanel := oWnd:FindByName( cName )
      IF oPanel != NIL .AND. __objHasMsg( oPanel, "TOGGLECOLLAPSE" )
         oPanel:ToggleCollapse()
      ENDIF
   ENDIF
   RETURN ""

FUNCTION event_DrawerToggle( cName )
   LOCAL oWnd := Atail( HDWindow():aWindows ), oDrawer
   IF oWnd != NIL
      oDrawer := oWnd:FindByName( cName )
      IF oDrawer != NIL .AND. __objHasMsg( oDrawer, "TOGGLE" )
         oDrawer:Toggle()
      ENDIF
   ENDIF
   RETURN ""

FUNCTION event_DrawerClosed( cName )
   LOCAL oWnd := Atail( HDWindow():aWindows ), oDrawer
   IF oWnd != NIL
      oDrawer := oWnd:FindByName( cName )
      IF oDrawer != NIL .AND. __objHasMsg( oDrawer, "NATIVECLOSED" )
         oDrawer:NativeClosed()
      ENDIF
   ENDIF
   RETURN ""

FUNCTION event_TreeClick( cCommand )
   LOCAL nPos := At( ":", cCommand ), oTree
   IF nPos > 0
      oTree := hd_getCurrWindow():FindByName( Left( cCommand, nPos - 1 ) )
      IF oTree != NIL .AND. __objHasMsg( oTree, "SELECTNODE" )
         oTree:SelectNode( Val( Substr( cCommand, nPos + 1 ) ) )
      ENDIF
   ENDIF
   RETURN ""

FUNCTION event_MediaDone( cName )
   LOCAL oWindow := hd_getCurrWindow(), oItem
   IF oWindow != NIL
      oItem := oWindow:FindByName( cName )
      IF oItem != NIL .AND. __objHasMsg( oItem, "BEND" ) .AND. HB_ISBLOCK( oItem:bEnd )
         Eval( oItem:bEnd, oItem )
      ENDIF
   ENDIF
   RETURN ""

FUNCTION event_MediaError( cCommand )
   LOCAL oWindow := hd_getCurrWindow(), oItem
   IF oWindow != NIL
      oItem := oWindow:FindByName( hb_TokenGet( cCommand, 1, ":" ) )
      IF oItem != NIL .AND. __objHasMsg( oItem, "BERROR" ) .AND. HB_ISBLOCK( oItem:bError )
         Eval( oItem:bError, oItem, Val( hb_TokenGet( cCommand, 2, ":" ) ), ;
            Val( hb_TokenGet( cCommand, 3, ":" ) ) )
      ENDIF
   ENDIF
   RETURN ""
