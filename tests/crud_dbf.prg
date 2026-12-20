/* CRUD demonstrativo DBFCDX. Executar em uma pasta de testes.
 * Recusa sobrescrever arquivos existentes. A exclusão é lógica.
 */
#include "set.ch"
REQUEST DBFCDX
REQUEST HB_CODEPAGE_PTISO
REQUEST HB_LANG_PT

PROCEDURE Main()
   LOCAL cFile := "crud_demo.dbf", bOldError, oError
   LOCAL lOpened := .F.
   hb_cdpSelect( "UTF8" )
   hb_langSelect( "PT" )
   SET DELETED ON
   IF File( cFile )
      ? "O arquivo já existe. Execute em uma pasta de testes vazia."
      RETURN
   ENDIF
   bOldError := ErrorBlock( {|e| Break( e ) } )
   BEGIN SEQUENCE
      dbCreate( cFile, { { "CODIGO", "C", 8, 0 }, ;
         { "NOME", "C", 40, 0 }, { "PRECO", "N", 12, 2 } }, "DBFCDX", .T., "PROD", , "PTISO" )
      lOpened := Used()
      IF ! lOpened
         Break( "Falha ao criar o DBF" )
      ENDIF
      // Create
      dbAppend()
      IF NetErr()
         Break( "Falha ao incluir" )
      ENDIF
      PROD->CODIGO := "001"
      PROD->NOME := "Argamassa"
      PROD->PRECO := 39.72
      dbCommit()
      dbUnlock()

      // Read
      dbGoTop()
      IF ! Eof()
         ? "Leitura", AllTrim( PROD->CODIGO ), AllTrim( PROD->NOME ), PROD->PRECO
      ENDIF

      // Update
      LOCATE FOR AllTrim( PROD->CODIGO ) == "001"
      IF Found() .AND. RLock()
         PROD->PRECO := 42.50
         dbCommit()
         dbUnlock()
      ELSE
         Break( "Registro não localizado ou bloqueado" )
      ENDIF

      // Delete
      LOCATE FOR AllTrim( PROD->CODIGO ) == "001"
      IF Found() .AND. RLock()
         dbDelete()
         dbCommit()
         dbUnlock()
      ELSE
         Break( "Registro não localizado ou bloqueado" )
      ENDIF
      dbGoTop()
      ? "Exclusão lógica confirmada:", Eof()
   RECOVER USING oError
      ? "Falha no CRUD. Verifique o DBF e as permissões."
      ErrorLevel( 1 )
   END SEQUENCE
   IF lOpened .AND. Select( "PROD" ) > 0
      PROD->( dbCloseArea() )
   ENDIF
   ErrorBlock( bOldError )
   RETURN
