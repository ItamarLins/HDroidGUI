REQUEST DBFCDX

PROCEDURE Main()
   LOCAL cServer := hb_GetEnv( "HD_TEST_LETO" )
   LOCAL cFile := hb_GetEnv( "HD_TEST_DBF" )
   LOCAL cAlias := hb_GetEnv( "HD_TEST_SQLITE" )
   LOCAL cResult, nFailures := 0

   hb_cdpSelect( "UTF8" )
   cResult := hd_DbCheckLocal( hb_DirTemp() )
   OutStd( cResult + hb_eol() )
   IF cResult != "DBF: OK"
      nFailures++
   ENDIF
   IF !Empty( cServer )
      cResult := hd_DbCheckRemote( cServer, cAlias, cFile )
      OutStd( cResult + hb_eol() )
      IF !( "LETO: conexão OK" $ cResult ) .OR. "Erro:" $ cResult
         nFailures++
      ENDIF
      IF !Empty( cAlias ) .AND. !( "SQLite remoto: OK" $ cResult )
         nFailures++
      ENDIF
   ELSE
      OutStd( "LETO e SQLite remoto: ignorados (HD_TEST_LETO não definido)" + hb_eol() )
   ENDIF
   ErrorLevel( Iif( nFailures > 0, 1, 0 ) )
   RETURN
