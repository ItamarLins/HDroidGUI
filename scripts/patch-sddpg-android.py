#!/usr/bin/env python3
"""Preserve libpq connection errors before SDDPG releases the connection."""
from pathlib import Path
import sys

path = Path(sys.argv[1])
source = path.read_text()
old = """   if( status != CONNECTION_OK )
   {
      /* TODO: error */
      PQfinish( pConn );
      return HB_FAILURE;
   }"""
new = """   if( status != CONNECTION_OK )
   {
      hb_rddsqlSetError( 1, PQerrorMessage( pConn ), NULL, NULL, 0 );
      PQfinish( pConn );
      return HB_FAILURE;
   }"""
if new not in source:
    if source.count(old) != 1:
        raise SystemExit("Versão inesperada do SDDPG; revise o patch de diagnóstico.")
    path.write_text(source.replace(old, new))
