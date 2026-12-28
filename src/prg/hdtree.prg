#include "hbclass.ch"

CLASS HDTree INHERIT HDWidget
   DATA aNodes INIT {}
   DATA nSelected INIT 0
   DATA lLive INIT .F.
   METHOD New( cName, nWidth, nHeight )
   METHOD AddNode( cCaption, bClick )
   METHOD SelectNode( nId )
   METHOD GetSelected()
   METHOD Select( oNode )
   METHOD Expand( oNode, lExpand )
   METHOD Clean()
   METHOD Refresh()
   METHOD DeleteNode( oNode )
   METHOD VisibleNodes()
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, nWidth, nHeight ) CLASS HDTree
   ::Super:New( cName, NIL, nWidth, nHeight )
   ::aNodes := {}
   RETURN Self

METHOD AddNode( cCaption, bClick ) CLASS HDTree
   LOCAL oNode := HTreeNode():New( Self, 0, cCaption, bClick )
   AAdd( ::aNodes, oNode )
   IF ::lLive
      ::Refresh()
   ENDIF
   RETURN oNode

METHOD SelectNode( nId ) CLASS HDTree
   LOCAL oNode
   IF nId >= 1 .AND. nId <= Len( ::aNodes )
      oNode := ::aNodes[ nId ]
      ::Select( oNode )
      IF HB_ISBLOCK( oNode:bClick )
         Eval( oNode:bClick, oNode )
      ENDIF
   ENDIF
   RETURN NIL

METHOD GetSelected() CLASS HDTree
   IF ::nSelected >= 1 .AND. ::nSelected <= Len( ::aNodes )
      RETURN ::aNodes[ ::nSelected ]
   ENDIF
   RETURN NIL

METHOD Select( oNode ) CLASS HDTree
   LOCAL nParent
   IF HB_ISOBJECT( oNode ) .AND. oNode:oTree == Self
      ::nSelected := oNode:nId
      nParent := oNode:nParent
      DO WHILE nParent > 0
         ::aNodes[ nParent ]:lExpanded := .T.
         nParent := ::aNodes[ nParent ]:nParent
      ENDDO
      ::Refresh()
   ENDIF
   RETURN Self

METHOD Expand( oNode, lExpand ) CLASS HDTree
   IF HB_ISOBJECT( oNode ) .AND. oNode:oTree == Self
      oNode:lExpanded := hb_defaultValue( lExpand, .T. )
      ::Refresh()
   ENDIF
   RETURN Self

METHOD Clean() CLASS HDTree
   ::aNodes := {}
   ::nSelected := 0
   ::Refresh()
   RETURN Self

METHOD Refresh() CLASS HDTree
   LOCAL aData := {}, oNode
   IF ::lLive
      FOR EACH oNode IN ::aNodes
         AAdd( aData, { oNode:cCaption, oNode:nParent, oNode:lExpanded } )
      NEXT
      hd_calljava_s_v( "setnodes:" + ::objName + ":" + hb_jsonEncode( aData ) )
      hd_calljava_s_v( "setval:" + ::objName + ":" + hb_ntos( ::nSelected ) )
   ENDIF
   RETURN Self

METHOD DeleteNode( oNode ) CLASS HDTree
   LOCAL aKeep := {}, aMap := Array( Len( ::aNodes ) ), nIndex, nParent, lRemove
   IF !HB_ISOBJECT( oNode ) .OR. oNode:oTree != Self
      RETURN Self
   ENDIF
   FOR nIndex := 1 TO Len( ::aNodes )
      nParent := nIndex
      lRemove := .F.
      DO WHILE nParent > 0
         IF nParent == oNode:nId
            lRemove := .T.
            EXIT
         ENDIF
         nParent := ::aNodes[ nParent ]:nParent
      ENDDO
      IF !lRemove
         AAdd( aKeep, ::aNodes[ nIndex ] )
         aMap[ nIndex ] := Len( aKeep )
      ENDIF
   NEXT
   ::nSelected := Iif( ::nSelected > 0, hb_defaultValue( aMap[ ::nSelected ], 0 ), 0 )
   FOR nIndex := 1 TO Len( aKeep )
      oNode := aKeep[ nIndex ]
      IF oNode:nParent > 0
         oNode:nParent := aMap[ oNode:nParent ]
      ENDIF
      oNode:nId := nIndex
   NEXT
   ::aNodes := aKeep
   ::Refresh()
   RETURN Self

STATIC FUNCTION TreeVisible( aNodes, nParent, aResult )
   LOCAL oNode
   FOR EACH oNode IN aNodes
      IF oNode:nParent == nParent
         AAdd( aResult, oNode )
         IF oNode:lExpanded
            TreeVisible( aNodes, oNode:nId, aResult )
         ENDIF
      ENDIF
   NEXT
   RETURN aResult

METHOD VisibleNodes() CLASS HDTree
   RETURN TreeVisible( ::aNodes, 0, {} )

METHOD ToArray( arr ) CLASS HDTree
   LOCAL aData := {}, oNode
   ::lLive := .T.
   arr := { "tre:" + ::objName }
   FOR EACH oNode IN ::aNodes
      AAdd( aData, { oNode:cCaption, oNode:nParent, oNode:lExpanded } )
   NEXT
   AAdd( arr, "nodes:" + hb_jsonEncode( aData ) )
   AAdd( arr, "v:" + hb_ntos( ::nSelected ) )
   RETURN ::Super:ToArray( arr )

CLASS HDTreeNode
   DATA oTree, nId, nParent, cCaption, bClick
   DATA lExpanded INIT .F.
   METHOD New( oTree, nParent, cCaption, bClick )
   METHOD AddNode( cCaption, bClick )
   METHOD Delete()
   METHOD GetText()
   METHOD SetText( cCaption )
   METHOD getNodeIndex()
   METHOD PrevNode()
   METHOD NextNode()
ENDCLASS

METHOD New( oTree, nParent, cCaption, bClick ) CLASS HDTreeNode
   ::oTree := oTree
   ::nId := Len( oTree:aNodes ) + 1
   ::nParent := nParent
   ::cCaption := cCaption
   ::bClick := bClick
   RETURN Self

METHOD AddNode( cCaption, bClick ) CLASS HDTreeNode
   LOCAL oNode := HTreeNode():New( ::oTree, ::nId, cCaption, bClick )
   AAdd( ::oTree:aNodes, oNode )
   IF ::oTree:lLive
      ::oTree:Refresh()
   ENDIF
   RETURN oNode

METHOD Delete() CLASS HDTreeNode
   RETURN ::oTree:DeleteNode( Self )

METHOD GetText() CLASS HDTreeNode
   RETURN ::cCaption

METHOD SetText( cCaption ) CLASS HDTreeNode
   ::cCaption := cCaption
   ::oTree:Refresh()
   RETURN Self

METHOD getNodeIndex() CLASS HDTreeNode
   LOCAL oNode, nIndex := 0
   FOR EACH oNode IN ::oTree:aNodes
      IF oNode:nParent == ::nParent
         nIndex++
         IF oNode == Self
            RETURN nIndex
         ENDIF
      ENDIF
   NEXT
   RETURN 0

METHOD PrevNode() CLASS HDTreeNode
   LOCAL aNodes := ::oTree:VisibleNodes(), nIndex := AScan( aNodes, {|o| o == Self } )
   IF nIndex > 1
      RETURN aNodes[ nIndex - 1 ]
   ENDIF
   RETURN NIL

METHOD NextNode() CLASS HDTreeNode
   LOCAL aNodes := ::oTree:VisibleNodes(), nIndex := AScan( aNodes, {|o| o == Self } )
   IF nIndex > 0 .AND. nIndex < Len( aNodes )
      RETURN aNodes[ nIndex + 1 ]
   ENDIF
   RETURN NIL

CLASS HTree INHERIT HDTree
ENDCLASS

CLASS HTreeNode INHERIT HDTreeNode
ENDCLASS

FUNCTION event_TreeExpand( cCommand )
   LOCAL oWindow := hd_getCurrWindow(), oTree, nId
   IF oWindow != NIL
      oTree := oWindow:FindByName( hb_TokenGet( cCommand, 1, ":" ) )
      nId := Val( hb_TokenGet( cCommand, 2, ":" ) )
      IF oTree != NIL .AND. __objHasMsg( oTree, "ANODES" ) .AND. nId >= 1 .AND. nId <= Len( oTree:aNodes )
         oTree:aNodes[ nId ]:lExpanded := hb_TokenGet( cCommand, 3, ":" ) == "1"
      ENDIF
   ENDIF
   RETURN ""
