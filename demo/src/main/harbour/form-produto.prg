FUNCTION FormProduto( hBindings )
   LOCAL hControls := {=>}, oParent := HDGUIObject():oDefaultParent, oLayout1, oTab2, oLayout3, oLayout4
   IF !HDFormHasBlock( hBindings, "nome", "value" )
      RETURN NIL
   ENDIF
   IF !HDFormHasBlock( hBindings, "preco", "value" )
      RETURN NIL
   ENDIF
   IF !HDFormHasBlock( hBindings, "ativo", "value" )
      RETURN NIL
   ENDIF
   IF !HDFormHasBlock( hBindings, "status", "value" )
      RETURN NIL
   ENDIF
   IF !HDFormHasBlock( hBindings, "mostrar", "click" )
      RETURN NIL
   ENDIF
   hControls["produto"] := HDLayout():New( "produto", .F., NIL, NIL, NIL, NIL )
   oLayout1 := hControls["produto"]
   hControls["produto"]:nPaddT := 16
   hControls["produto"]:nPaddR := 16
   hControls["produto"]:nPaddB := 16
   hControls["produto"]:nPaddL := 16
   hControls["titulo"] := HDTextView():New( "titulo", "Cadastro de produto", NIL, NIL, "#245080", NIL, NIL )
   hControls["titulo"]:tColor := "#245080"
   hControls["titulo"]:nMarginT := 0
   hControls["titulo"]:nMarginR := 0
   hControls["titulo"]:nMarginB := 12
   hControls["titulo"]:nMarginL := 0
   hControls["titulo"]:oFont := HDFont():New( 0, 1, 20 )
   hControls["oTab"] := HDControl():New( "tab", "oTab", NIL, { "Cadastro", "Situação" }, 1, HDFormBlock( hBindings, "oTab", "change" ) ):Begin()
   oTab2 := hControls["oTab"]
   hControls["tab1"] := HDLayout():New( "tab1", .F., NIL, NIL, NIL, NIL )
   oLayout3 := hControls["tab1"]
   hControls["nome"] := HDBoundEdit():New( "nome", HDFormBlock( hBindings, "nome", "value" ), "@!", HDFormBlock( hBindings, "nome", "when" ), HDFormBlock( hBindings, "nome", "valid" ), "Nome do produto", 300, NIL, .F., NIL )
   hControls["nome"]:nMarginT := 4
   hControls["nome"]:nMarginR := 0
   hControls["nome"]:nMarginB := 4
   hControls["nome"]:nMarginL := 0
   hControls["preco"] := HDBoundEdit():New( "preco", HDFormBlock( hBindings, "preco", "value" ), "@E 999,999.99", HDFormBlock( hBindings, "preco", "when" ), HDFormBlock( hBindings, "preco", "valid" ), "Preço", 300, NIL, .F., "decimal" )
   hControls["preco"]:nMarginT := 4
   hControls["preco"]:nMarginR := 0
   hControls["preco"]:nMarginB := 4
   hControls["preco"]:nMarginL := 0
   hControls["ativo"] := HDBoundCheck():New( "ativo", HDFormBlock( hBindings, "ativo", "value" ), "Produto ativo", HDFormBlock( hBindings, "ativo", "when" ), HDFormBlock( hBindings, "ativo", "valid" ) )
   HDGUIObject():oDefaultParent := oLayout3:oParent
   hControls["tab2"] := HDLayout():New( "tab2", .F., NIL, NIL, NIL, NIL )
   oLayout4 := hControls["tab2"]
   hControls["status"] := HDBoundSelect():New( "cmb", "status", HDFormBlock( hBindings, "status", "value" ), { "Rascunho", "Ativo" }, HDFormBlock( hBindings, "status", "when" ), HDFormBlock( hBindings, "status", "valid" ) )
   HDGUIObject():oDefaultParent := oLayout4:oParent
   oTab2:End()
   hControls["mostrar"] := HDButton():New( "mostrar", "Mostrar produto", NIL, NIL, NIL, NIL, NIL, HDFormBlock( hBindings, "mostrar", "click" ) )
   hControls["mostrar"]:nMarginT := 12
   hControls["mostrar"]:nMarginR := 0
   hControls["mostrar"]:nMarginB := 0
   hControls["mostrar"]:nMarginL := 0
   HDGUIObject():oDefaultParent := oLayout1:oParent
   HDGUIObject():oDefaultParent := oParent
   RETURN hControls
