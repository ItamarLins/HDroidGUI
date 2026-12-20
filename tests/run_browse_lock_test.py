"""Teste de bloqueio DBF entre processos. Requer hbmk2 no PATH."""
import pathlib
import subprocess
import tempfile

root = pathlib.Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as directory:
    tmp = pathlib.Path(directory)
    exe = tmp / "browse-lock-test"
    subprocess.run(["hbmk2", str(root / "tests/browse_dbf_lock_test.prg"),
                    str(root / "src/prg/hdbrowse.prg"), str(root / "src/prg/hdlocale.prg"),
                    "-o" + str(exe), "-gtstd"], cwd=tmp, check=True)
    dbf = str(tmp / "test.dbf")
    subprocess.run([exe, "create", dbf], check=True, timeout=10)
    holder = subprocess.Popen([exe, "hold", dbf], stdout=subprocess.PIPE, text=True)
    try:
        if holder.stdout.readline().strip() != "LOCKED":
            raise RuntimeError("Falha ao bloquear o registro")
        subprocess.run([exe, "blocked", dbf], check=True, timeout=10)
    finally:
        pathlib.Path(dbf + ".release").touch()
        holder.wait(timeout=20)
    if holder.returncode != 0:
        raise RuntimeError("Processo de bloqueio terminou com erro")
    subprocess.run([exe, "save", dbf], check=True, timeout=10)
    subprocess.run([exe, "owned", dbf], check=True, timeout=10)
    print("Bloqueio concorrente e edição após liberação: OK")
