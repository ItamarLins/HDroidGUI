#include "hbclass.ch"

REQUEST DBFCDX

CLASS HDGUIObject
ENDCLASS

CLASS HDWidget INHERIT HDGUIObject
   DATA objName, oFont
   METHOD New( cName, cText, nWidth, nHeight, tColor, bColor, oFont )
   METHOD ToArray( arr )
ENDCLASS

METHOD New( cName, cText, nWidth, nHeight, tColor, bColor, oFont ) CLASS HDWidget
   HB_SYMBOL_UNUSED( cText )
   HB_SYMBOL_UNUSED( nWidth )
   HB_SYMBOL_UNUSED( nHeight )
   HB_SYMBOL_UNUSED( tColor )
   HB_SYMBOL_UNUSED( bColor )
   ::objName := cName
   ::oFont := oFont
   RETURN Self

METHOD ToArray( arr ) CLASS HDWidget
   RETURN arr

FUNCTION hd_calljava_s_v( cCommand )
   HB_SYMBOL_UNUSED( cCommand )
   RETURN NIL

FUNCTION hd_ColorN2C( nColor )
   HB_SYMBOL_UNUSED( nColor )
   RETURN "#000000"

CLASS TestFont
   DATA typeface INIT 2
   DATA style INIT 1
   DATA height INIT 18
ENDCLASS

PROCEDURE Main()
   LOCAL cFile := hb_DirTemp() + "hd-browse-" + hb_ntos( Int( Seconds() * 1000 ) ) + ".dbf"
   LOCAL oBrowse, aRow, n, nFailures := 0, aData := { { 12, SToD( "20261220" ), .T. } }

   SET DATE FORMAT TO "dd/mm/yyyy"
   SET EPOCH TO 1936
   Check( DToS( hd_ParseDate( "010226" ) ) == "20260201", "short date epoch", @nFailures )
   Check( DToS( hd_ParseDate( "01022026" ) ) == "20260201", "full date", @nFailures )
   Check( DToS( hd_ParseDate( "01/02/25" ) ) == "20250201", "short formatted date", @nFailures )
   Check( DToS( hd_ParseDate( "01/02/36" ) ) == "19360201", "epoch boundary", @nFailures )
   Check( hd_ParseDate( "310226" ) == NIL, "invalid short date", @nFailures )
   oBrowse := HDBrwArray():New( "ARRAY", aData )
   oBrowse:AddColumn( HDColumn():New( {|x| Iif( x == NIL, aData[1,1], aData[1,1] := x ) }, 80, "Valor" ) )
   oBrowse:AddColumn( HDColumn():New( {|x, o, nCol| Iif( x == NIL, o:data[o:nCurrent,1] + nCol, 0 ) }, 80, "Contexto" ) )
   hb_jsonDecode( oBrowse:GetRow( 1 ), @aRow )
   Check( aRow[2] == 14, "readonly block context", @nFailures )
   oBrowse:aColumns[1]:lEditable := .T.
   Check( oBrowse:EditValue( 1, 1, "25" ) .AND. aData[1,1] == 25, "array edit", @nFailures )

   oBrowse:AddColumn( HDColumn():New( {|x| Iif( x == NIL, aData[1,2], aData[1,2] := x ) }, 80, "Data" ) )
   oBrowse:AddColumn( HDColumn():New( {|x| Iif( x == NIL, aData[1,3], aData[1,3] := x ) }, 80, "Ativo" ) )
   oBrowse:aColumns[3]:lEditable := .T.
   oBrowse:aColumns[4]:lEditable := .T.
   Check( oBrowse:EditValue( 1, 3, "21/12/26" ) .AND. aData[1,2] == CToD( "21/12/2026" ), "date edit", @nFailures )
   Check( !oBrowse:EditValue( 1, 3, "31/02/2026" ), "invalid date", @nFailures )
   Check( oBrowse:EditValue( 1, 4, "F" ) .AND. !aData[1,3], "logical false", @nFailures )
   Check( oBrowse:EditValue( 1, 4, "T" ) .AND. aData[1,3], "logical true", @nFailures )
   Check( hd_ParseNumber( "1.234,56" ) == 1234.56, "pt number", @nFailures )
   Check( hd_ParseNumber( "1,234.56" ) == 1234.56, "en number", @nFailures )
   Check( hd_ParseNumber( "12.34,56" ) == NIL, "invalid grouping", @nFailures )
   hd_SetLocale( "pt-BR" )
   Check( hd_FormatNumber( 1234.56, 2, .T. ) == "1.234,56", "Brazilian currency", @nFailures )
   Check( hd_FormatNumber( 80, 3, .F. ) == "80,000", "quantity display", @nFailures )
   Check( hd_ParseNumber( "80,000" ) == 80, "quantity input", @nFailures )
   Check( hd_ParseNumber( "80.000" ) == 80000, "Brazilian grouping", @nFailures )
   Check( hd_PictureNumber( 80, "@E 999,999,990.000" ) == 80, "quantity precision", @nFailures )
   Check( hd_PictureNumber( 80.125, "@E 999,999,990.000" ) == 80.125, "quantity decimals", @nFailures )
   hd_SetLocale( "" )
   oBrowse:aColumns[1]:cPicture := "999.99"
   Check( oBrowse:EditValue( 1, 1, "12,345" ) .AND. aData[1,1] == 12.35, "picture rounding", @nFailures )
   Check( !oBrowse:EditValue( 1, 1, "12345" ), "picture overflow", @nFailures )

   dbCreate( cFile, { { "ID", "N", 8, 0 }, { "NAME", "C", 30, 0 } }, "DBFCDX" )
   dbUseArea( .T., "DBFCDX", cFile, "TST", .F., .F. )
   FOR n := 1 TO 6000
      dbAppend()
      TST->ID := n
      TST->NAME := "Produto " + hb_ntos( n )
   NEXT
   dbCommit()
   INDEX ON TST->ID TAG ID
   oBrowse := HDBrwDbf():New( "TEST", "TST" )
   oBrowse:AddColumn( HDColumn():New( {|| TST->ID }, 80, "ID" ) )
   oBrowse:oFontHead := TestFont()
   aRow := oBrowse:ToArray()
   Check( AScan( aRow, {|x| HB_ISCHAR( x ) .AND. x == "hdf:2/1/18" } ) > 0, "header font", @nFailures )
   Check( oBrowse:RowCount() == 6000, "indexed count", @nFailures )
   oBrowse:GoTo( 5999 )
   Check( TST->ID == 5999, "indexed goto", @nFailures )
   oBrowse:EnableSearch( 1 )
   Check( oBrowse:Search( "599" ) == 599 .AND. TST->ID == 599, "prefix search", @nFailures )
   Check( oBrowse:Search( "missing" ) == 0 .AND. TST->ID == 599, "search restore", @nFailures )
   oBrowse:EnableSearch( 1, {|o, c| Iif( c == "6000", 6000, 0 ) } )
   Check( oBrowse:Search( "6000" ) == 6000 .AND. TST->ID == 6000, "custom search", @nFailures )
   oBrowse:GetRow( 2 )
   oBrowse:GetRow( 5000 )
   oBrowse:GetRow( 3 )
   oBrowse:GoTo( 5999 )
   Check( TST->ID == 5999, "return to selected", @nFailures )
   oBrowse := HDBrwDbf():New( "FILTER", "TST" )
   oBrowse:AddColumn( HDColumn():New( {|| TST->ID }, 80, "ID" ) )
   oBrowse:Rebuild( "ID % 2 == 0" )
   Check( oBrowse:RowCount() == 3000, "filtered count", @nFailures )
   oBrowse:EnableSearch( 1 )
   Check( oBrowse:Search( "20" ) == 10 .AND. TST->ID == 20, "filtered search", @nFailures )
   oBrowse:GoTo( 100 )
   Check( TST->ID == 200, "filtered goto", @nFailures )
   hb_jsonDecode( oBrowse:GetRow( 100 ), @aRow )
   Check( HB_ISARRAY( aRow ) .AND. aRow[1] == 200, "filtered row", @nFailures )
   TST->( dbGoTo( 200 ) )
   TST->ID := 201
   dbCommit()
   oBrowse:Refresh()
   Check( oBrowse:RowCount() == 2999, "filtered refresh", @nFailures )
   oBrowse:GoTo( 100 )
   Check( TST->ID == 202, "filtered refreshed goto", @nFailures )
   Check( oBrowse:GoTo( 0 ) == 0, "invalid row", @nFailures )
   dbCreate( cFile + ".other.dbf", { { "ID", "N", 8, 0 } }, "DBFCDX" )
   dbUseArea( .T., "DBFCDX", cFile + ".other.dbf", "OTHER", .F., .F. )
   dbAppend()
   OTHER->ID := 7
   OTHER->( dbCommit() )
   OTHER->( dbUnlock() )
   oBrowse:Rebuild( "ID % 2 == 0" )
   Check( oBrowse:RowCount() == 2999, "filter with another area active", @nFailures )
   oBrowse:GetRow( 100 )
   Check( Select() == Select( "OTHER" ), "preserve active area", @nFailures )
   oBrowse := HDBrwDbf():New( "UNINDEXED", "OTHER" )
   oBrowse:AddColumn( HDColumn():New( {|| OTHER->ID }, 80, "ID" ) )
   Check( oBrowse:RowCount() == 1, "unindexed count", @nFailures )
   oBrowse:GoTo( 1 )
   Check( OTHER->ID == 7, "unindexed goto", @nFailures )
   oBrowse:GetRow( 1 )
   OTHER->ID := 8
   oBrowse:RefreshRow( 1 )
   hb_jsonDecode( oBrowse:GetRow( 1 ), @aRow )
   Check( HB_ISARRAY( aRow ) .AND. aRow[1] == 8, "refresh row cache", @nFailures )
   oBrowse:AddColumn( HDColumn():New( {|x| TestId( x ) }, 80, "Editar" ) )
   oBrowse:aColumns[2]:lEditable := .T.
   oBrowse:aColumns[2]:bValid := {|x| x > 0 }
   Check( hb_jsonDecode( oBrowse:EditInfo( 1, 2 ), @aRow ) > 0 .AND. aRow[2] == "N", "edit info", @nFailures )
   Check( !oBrowse:EditValue( 1, 2, "-1" ) .AND. OTHER->ID == 8, "reject invalid edit", @nFailures )
   Check( oBrowse:EditValue( 1, 2, "42" ) .AND. OTHER->ID == 42, "save edit", @nFailures )
   hb_jsonDecode( oBrowse:GetRow( 1 ), @aRow )
   Check( aRow[2] == 42, "edited cache", @nFailures )
   dbSelectArea( "OTHER" )
   oBrowse:AddColumn( HDColumn():New( FieldBlock( "ID" ), 80, "FieldBlock" ) )
   oBrowse:aColumns[3]:lEditable := .T.
   Check( oBrowse:EditValue( 1, 3, "43" ) .AND. OTHER->ID == 43, "FieldBlock edit", @nFailures )
   oBrowse:aColumns[3]:lEditable := .F.
   hb_jsonDecode( oBrowse:GetRow( 1, .T. ), @aRow )
   Check( OTHER->ID == 43 .AND. aRow[3] == 43, "readonly FieldBlock", @nFailures )
   Check( Len( OTHER->( dbRLockList() ) ) == 0, "record unlocked after edit", @nFailures )
   OTHER->( dbCloseArea() )
   FErase( cFile + ".other.dbf" )
   dbSelectArea( "TST" )
   dbCloseArea()
   FErase( cFile )
   FErase( StrTran( cFile, ".dbf", ".cdx" ) )
   OutStd( "Failures: " + hb_ntos( nFailures ) + hb_eol() )
   ErrorLevel( Iif( nFailures > 0, 1, 0 ) )
   RETURN

STATIC PROCEDURE Check( lOk, cTest, nFailures )
   IF !lOk
      nFailures ++
      OutStd( "FAIL: " + cTest + hb_eol() )
   ELSE
      OutStd( "OK: " + cTest + hb_eol() )
   ENDIF
   RETURN

STATIC FUNCTION TestId( x )
   IF x == NIL
      RETURN OTHER->ID
   ENDIF
   OTHER->ID := x
   RETURN .T.
