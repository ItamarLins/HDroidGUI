#ifdef HDROID_LETO
REQUEST LETO, LETO_CONNECT, LETO_DISCONNECT, LETO_SQLT_SUPPORTED
REQUEST LETO_DBDRIVER, LETO_NEEDRESYNC, LETO_FILEREAD
REQUEST LETO_SQLT_OPEN, LETO_SQLT_EXEC, LETO_SQLT_SELECT, LETO_SQLT_COLUMN_INT, LETO_SQLT_CLOSE
#endif

/* Smoke tests. Remote tests require a dedicated server and SQLite alias. */
FUNCTION hd_DbCheckLocal( cDir )
   LOCAL cFile := cDir + "hdtest_" + hb_ntos( hb_RandomInt( 100000, 999999 ) ) + ".dbf"
   LOCAL cResult := "", oError

   IF Select( "HDTEST" ) != 0
      RETURN "DBF: alias de teste em uso"
   ENDIF
   IF File( cFile )
      RETURN "DBF: arquivo de teste já existe"
   ENDIF
   BEGIN SEQUENCE WITH {|e| Break( e ) }
      hd_DbCreate( cFile, { { "ID", "N", 8, 0 }, { "NAME", "C", 30, 0 } }, "DBFCDX", "PTISO" )
      IF !hd_DbUseArea( .T., "DBFCDX", cFile, "HDTEST", .F., .F., "PTISO" )
         Break( "falha ao abrir" )
      ENDIF
      HDTEST->( dbAppend() )
      HDTEST->ID := 1
      HDTEST->NAME := "ação"
      HDTEST->( dbCommit() )
      HDTEST->( dbCloseArea() )
      IF !hd_DbUseArea( .T., "DBFCDX", cFile, "HDTEST", .F., .T., "PTISO" )
         Break( "falha ao reabrir" )
      ENDIF
      IF HDTEST->ID == 1 .AND. AllTrim( HDTEST->NAME ) == "ação"
         cResult := "DBF: OK"
      ELSE
         cResult := "DBF: leitura divergente"
      ENDIF
   RECOVER USING oError
      cResult := "DBF: " + iif( HB_ISCHAR( oError ), oError, "erro de banco" )
   END SEQUENCE
   IF Select( "HDTEST" ) != 0
      HDTEST->( dbCloseArea() )
   ENDIF
   FErase( cFile )
   RETURN cResult

/* cServer is //host:port/. No remote files are created by this probe. */
FUNCTION hd_DbCheckRemote( cServer, cSqlAlias, cRemoteFile )
   LOCAL cResult := "", oError, pDb := NIL, lConnected := .F., cOldRDD := rddSetDefault()
   LOCAL cTable := "hdtest_" + hb_ntos( hb_RandomInt( 100000, 999999 ) ), lCreated := .F.

   IF Select( "HDREMOTE" ) != 0
      RETURN "LETO: alias de teste em uso"
   ENDIF
   IF !hb_IsFunction( "LETO_CONNECT" )
      RETURN "LETO: cliente não incluído no build"
   ENDIF
   BEGIN SEQUENCE WITH {|e| Break( e ) }
      IF hb_ExecFromArray( "LETO_CONNECT", { cServer, NIL, NIL, 5000, 0, .F. } ) < 0
         Break( "falha na conexão" )
      ENDIF
      lConnected := .T.
      cResult := "LETO: conexão OK"
      IF !Empty( cRemoteFile )
         IF !hd_DbUseArea( .T., "LETO", cServer + cRemoteFile, "HDREMOTE", .T., .T., "PTISO" )
            Break( "falha ao abrir DBF remoto" )
         ENDIF
         cResult += Chr( 10 ) + "DBF remoto: " + hb_ntos( HDREMOTE->( LastRec() ) ) + " registros"
         HDREMOTE->( dbCloseArea() )
      ENDIF
      IF !Empty( cSqlAlias )
         IF !hb_IsFunction( "LETO_SQLT_SUPPORTED" )
            Break( "cliente sem SQLite remoto" )
         ENDIF
         IF !hb_ExecFromArray( "LETO_SQLT_SUPPORTED", {} )
            Break( "servidor sem SQLite" )
         ENDIF
         pDb := hb_ExecFromArray( "LETO_SQLT_OPEN", { cSqlAlias, 2 } )
         IF Empty( pDb )
            Break( "alias SQLite indisponível" )
         ENDIF
         IF hb_ExecFromArray( "LETO_SQLT_EXEC", { pDb, "CREATE TABLE " + cTable + " (id INTEGER)" } ) != 0
            Break( "falha ao criar tabela de teste" )
         ENDIF
         lCreated := .T.
         IF hb_ExecFromArray( "LETO_SQLT_EXEC", { pDb, "INSERT INTO " + cTable + " VALUES (42)" } ) != 0
            Break( "falha ao inserir" )
         ENDIF
         IF hb_ExecFromArray( "LETO_SQLT_SELECT", { pDb, "SELECT id FROM " + cTable } ) != 1
            Break( "falha na consulta" )
         ENDIF
         IF hb_ExecFromArray( "LETO_SQLT_COLUMN_INT", { pDb, 1 } ) != 42
            Break( "leitura SQLite divergente" )
         ENDIF
         cResult += Chr( 10 ) + "SQLite remoto: OK"
      ENDIF
   RECOVER USING oError
      cResult += Iif( Empty( cResult ), "", Chr( 10 ) ) + "Erro: " + ;
         iif( HB_ISCHAR( oError ), oError, "erro de comunicação" )
   END SEQUENCE
   IF Select( "HDREMOTE" ) != 0
      HDREMOTE->( dbCloseArea() )
   ENDIF
   IF !Empty( pDb )
      IF lCreated
         hb_ExecFromArray( "LETO_SQLT_EXEC", { pDb, "DROP TABLE " + cTable } )
      ENDIF
      hb_ExecFromArray( "LETO_SQLT_CLOSE", { pDb } )
   ENDIF
   IF lConnected
      hb_ExecFromArray( "LETO_DISCONNECT", {} )
      rddSetDefault( cOldRDD )
   ENDIF
   RETURN cResult
