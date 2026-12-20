/* Integração de formulários gerados com blocos Harbour. */
FUNCTION HDFormBlock( hBindings, cId, cKey )
   LOCAL hItem
   IF !HB_ISHASH( hBindings ) .OR. !hb_HHasKey( hBindings, cId )
      RETURN NIL
   ENDIF
   hItem := hBindings[ cId ]
   IF !HB_ISHASH( hItem ) .OR. !hb_HHasKey( hItem, cKey )
      RETURN NIL
   ENDIF
   RETURN hItem[ cKey ]

FUNCTION HDFormHasBlock( hBindings, cId, cKey )
   LOCAL lOk := HB_ISBLOCK( HDFormBlock( hBindings, cId, cKey ) )
   IF !lOk
      hd_WrLog( "Formulário XML: bloco ausente para " + cId + "." + cKey )
   ENDIF
   RETURN lOk
