#include "hbclass.ch"

CLASS HDTree INHERIT HDWidget
   DATA aNodes INIT {}
   DATA nSelected INIT 0
   METHOD New( cName, nWidth, nHeight )
   METHOD AddNode( cCaption, bClick )
   METHOD SelectNode( nId )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, nWidth, nHeight ) CLASS HDTree
   ::Super:New( cName, NIL, nWidth, nHeight )
   ::aNodes := {}
   RETURN Self

METHOD AddNode( cCaption, bClick ) CLASS HDTree
   LOCAL oNode := HDTreeNode():New( Self, 0, cCaption, bClick )
   AAdd( ::aNodes, oNode )
   RETURN oNode

METHOD SelectNode( nId ) CLASS HDTree
   LOCAL oNode
   IF nId >= 1 .AND. nId <= Len( ::aNodes )
      ::nSelected := nId
      oNode := ::aNodes[nId]
      IF HB_ISBLOCK( oNode:bClick )
         Eval( oNode:bClick, oNode )
      ENDIF
   ENDIF
   RETURN NIL

METHOD ToArray( arr ) CLASS HDTree
   LOCAL aData := {}, oNode
   arr := { "tre:" + ::objName }
   FOR EACH oNode IN ::aNodes
      AAdd( aData, { oNode:cCaption, oNode:nParent } )
   NEXT
   AAdd( arr, "nodes:" + hb_jsonEncode( aData ) )
   RETURN ::Super:ToArray( arr )

CLASS HDTreeNode
   DATA oTree, nId, nParent, cCaption, bClick
   METHOD New( oTree, nParent, cCaption, bClick )
   METHOD AddNode( cCaption, bClick )
ENDCLASS

METHOD New( oTree, nParent, cCaption, bClick ) CLASS HDTreeNode
   ::oTree := oTree
   ::nId := Len( oTree:aNodes ) + 1
   ::nParent := nParent
   ::cCaption := cCaption
   ::bClick := bClick
   RETURN Self

METHOD AddNode( cCaption, bClick ) CLASS HDTreeNode
   LOCAL oNode := HDTreeNode():New( ::oTree, ::nId, cCaption, bClick )
   AAdd( ::oTree:aNodes, oNode )
   RETURN oNode
