# Manual do HDroidGUI

O HDroidGUI executa aplicações Harbour no Android por meio da interface Kotlin
e da ponte JNI. O projeto demonstra telas, controles, DBF local, acesso ao
LetoDBf e consultas SQLite executadas no servidor LetoDBf.

## Requisitos

| Componente | Versão ou uso |
| --- | --- |
| JDK | 17 |
| Android SDK | Plataforma 37 e Build Tools 37.0.0 |
| Android NDK | 30.0.16248370 |
| Android | 7.0 ou superior, API 24 |
| Ferramentas | Git, Bash, GNU Make, compilador C, tar e acesso à internet no primeiro build |
| Gradle | Use o wrapper `gradlew` do projeto |

Os caminhos usados pelo build nativo devem estar sem espaços. O build baixa
uma revisão fixa do fork Harbour, indicada em `scripts/harbour-revision.txt`,
e compila o compilador no computador.
A compilação do APK não exige um Harbour previamente instalado.

## Instalar um APK pronto

Baixe o APK em [Releases](https://github.com/ItamarLins/HDroidGUI/releases).
O APK já inclui DBFCDX e o cliente LetoDBf. Para acesso remoto, informe o
endereço do seu servidor no aplicativo. O DBF local funciona sem servidor.

## Linux

No Ubuntu ou Debian, instale os pré-requisitos do computador

```bash
sudo apt update
sudo apt install git build-essential openjdk-17-jdk curl unzip zip
git clone https://github.com/ItamarLins/HDroidGUI.git ~/dev/HDroidGUI
cd ~/dev/HDroidGUI
```

Instale o Android SDK pelo Android Studio ou pelas ferramentas de linha de
comando do Android. Com `sdkmanager` já instalado, ajuste o caminho abaixo.

```bash
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/30.0.16248370"
sdkmanager --sdk_root="$ANDROID_HOME" --licenses
sdkmanager --sdk_root="$ANDROID_HOME" "platforms;android-37" \
  "build-tools;37.0.0" "ndk;30.0.16248370" "platform-tools"
printf 'sdk.dir=%s\n' "$ANDROID_HOME" > local.properties
./gradlew :demo:assembleCompletaDebug
```

Se já houver `local.properties`, confira o `sdk.dir` antes de alterar.
O APK fica em `demo/build/outputs/apk/completa/debug/demo-completa-debug.apk`.
Para instalar em um aparelho com depuração USB autorizada

```bash
"$ANDROID_HOME/platform-tools/adb" devices
"$ANDROID_HOME/platform-tools/adb" install -r demo/build/outputs/apk/completa/debug/demo-completa-debug.apk
```

O aplicativo de demonstração contém as abas de controles, painel, menu,
DBF, bancos e TreeView. Para apenas o exemplo DBF, use
`./gradlew :demo:assembleDbfDebug`. A biblioteca AAR é gerada com
`./gradlew :hdroidgui:assembleRelease`.

## Windows

Use WSL 2 com Ubuntu para a compilação nativa. No PowerShell como
administrador, instale o WSL se ainda não estiver disponível

```powershell
wsl --install -d Ubuntu
```

No terminal Ubuntu do WSL, siga os passos Linux. Instale o JDK, compilador,
SDK e NDK para **Linux** dentro do WSL. Use uma pasta como `~/dev/HDroidGUI`,
preferencialmente no sistema de arquivos do WSL. O wrapper usa ferramentas
nativas do NDK para o sistema onde o build roda. O SDK Windows não substitui
o NDK Linux nesse processo.

Para instalar no telefone pelo Windows, copie o APK para uma pasta acessível
pelo Explorer e use o `adb` do Android SDK Windows.

```powershell
adb devices
adb install -r C:\caminho\demo-completa-debug.apk
```

A depuração USB e a autorização do computador devem estar ativas no Android.

## Criar uma aplicação

Consulte `demo/src/main/harbour/main.prg` e
`demo/build.gradle.kts` para a estrutura completa. Um formulário simples

```harbour
#include "hdroidgui.ch"

FUNCTION HDroidMain( lFirst )
   LOCAL oWin, oLayout, oInfo, oBtn
   HB_SYMBOL_UNUSED( lFirst )
   INIT WINDOW oWin TITLE "Produtos"
   BEGIN LAYOUT oLayout
      TEXTVIEW oInfo TEXT "Pronto"
      BUTTON oBtn TEXT "Consultar" ON CLICK {|| oInfo:SetText( "Consultando" ) }
   END LAYOUT oLayout
   ACTIVATE WINDOW oWin
   RETURN oWin
```

Para começar, copie o projeto e adapte o módulo `demo`. Edite
`demo/src/main/harbour/main.prg` e execute `./gradlew :demo:assembleCompletaDebug`.
O Gradle compila o PRG como `main.hrb` e o inclui nos assets do APK.
O arquivo `demo/build.gradle.kts` mostra as opções do compilador e os caminhos
de inclusão para módulos adicionais. Use `VALID`, `WHEN` e `ON CLICK` para as regras
Harbour. Consulte [Controles](controles-hdroidgui.md) para exemplos de
Browse, GET, estilos, painel, TreeView e formulários XML.

## SQLMIX e bancos SQL

O runtime inclui SQLMIX e SQLBASE em todas as arquiteturas. Para uma consulta,
informe o RDD explicitamente ou selecione-o com `rddSetDefault( "SQLMIX" )`.
O build padrão inclui SDDPG (PostgreSQL) e SDDMY (MariaDB/MySQL).
Os clientes nativos PostgreSQL 18.7 e MariaDB Connector/C 3.4.11 são
compilados para cada ABI Android com TLS. A primeira compilação baixa os
fontes fixados e verifica seus hashes SHA-256. São necessários `curl`,
`tar`, `python3`, `bison`, `flex`, `cmake`, `make`, Perl e o NDK
indicado no projeto. As licenças acompanham a biblioteca Android em
`assets/licenses/`.

Para compilar sem conectores externos, defina `HDROID_SQL_DRIVERS` como
uma cadeia vazia. Para selecionar apenas um, use `PG` ou `MY`.
O SDDOCI (Oracle via OCILIB) exige um SDK Android fornecido separadamente.

Para usar um SDK próprio, configure

```sh
export HDROID_SQL_DRIVERS=PG,MY,OCI
export HDROID_SQL_SDK=/caminho/sdk-sql-android
./gradlew :demo:assembleCompletaDebug
```

Cada diretório `$HDROID_SQL_SDK/<abi>/` deve conter `include/` e `lib/`.
Os cabeçalhos esperados são `libpq-fe.h`, `mysql.h` e `ocilib.h`.
As bibliotecas são `libpq.so`, `libmariadb.so` e `libocilib.so`,
respectivamente. Inclua em `lib/` as dependências compartilhadas Android
necessárias, com SONAME igual ao nome do arquivo `lib*.so`. O build empacota
essas bibliotecas no APK/AAR. O Oracle Instant Client comum para Linux
não funciona no Android.

Exemplo PostgreSQL, com credenciais obtidas pela aplicação

```harbour
#include "dbinfo.ch"
REQUEST SQLMIX

rddSetDefault( "SQLMIX" )
nConnection := rddInfo( RDDI_CONNECT, ;
   { "POSTGRESQL", cConnectionString }, "SQLMIX" )
IF nConnection > 0
   IF dbUseArea( .T., "SQLMIX", "SELECT id, nome FROM produtos", "PROD" )
      // Leia os campos com PROD->ID e PROD->NOME.
      PROD->( dbCloseArea() )
   ENDIF
   rddInfo( RDDI_DISCONNECT, nConnection, "SQLMIX" )
ENDIF
```

Para MariaDB use `{ "MYSQL", cHost, cUser, cPassword, cDatabase, nPort }`.
Para Oracle use `{ "OCILIB", cService, cUser, cPassword }`.
Consulte a documentação dos SDDs do Harbour para opções adicionais.
A aba Bancos do exemplo oferece verificação local do SQLMIX e o botão
**Testar PostgreSQL**. Informe host, banco, usuário e senha. O teste usa a
porta 5432, exige TLS e executa apenas `SELECT 1`. A senha é informada em
tempo de execução. Em caso de falha, a mensagem retornada pelo libpq aparece
na tela. `sslmode=require` cifra a conexão. Para verificar também a identidade
do servidor, use `sslmode=verify-full` e configure a CA no libpq.

## Verificação de conexão

```harbour
cResult := hd_ConnectionCheck( "DBFCDX", cDirectory )
cResult := hd_ConnectionCheck( "LETO", "//servidor:2812/", cFile )
```

O quarto argumento opcional de LETO é um alias SQLite exclusivo de teste.
A verificação local cria e remove um DBF temporário. A verificação SQLite
cria, consulta e remove uma tabela de teste. Use um destino de testes.
Também há suporte a `DBFNTX` para a verificação local.

## DBF local

O RDD DBFCDX está incluído. O arquivo deve ficar no armazenamento privado
do aplicativo, obtido por `hd_HomeDir()`. Para tabelas existentes,
informe a página de código real ao abrir. A interface usa UTF-8.

```harbour
hd_SetLocale( "pt-BR" )
cFile := hd_HomeDir() + "produtos.dbf"
IF ! File( cFile )
   dbCreate( cFile, { { "CODIGO", "C", 8, 0 }, ;
      { "NOME", "C", 40, 0 }, { "PRECO", "N", 12, 2 } }, "DBFCDX", NIL, NIL, NIL, "PTISO" )
ENDIF
IF dbUseArea( .T., "DBFCDX", cFile, "PROD", .T., .F., "PTISO" )
   // Use dbAppend(), RLock(), dbCommit() e dbUnlock() conforme a operação.
   PROD->( dbCloseArea() )
ENDIF
```

O [CRUD executável](../tests/crud_dbf.prg) cria, lê, altera e exclui
logicamente um registro. Ele recusa sobrescrever um DBF existente.
No computador com Harbour e `hbmk2`, execute em uma pasta vazia

```bash
hbmk2 /caminho/HDroidGUI/tests/crud_dbf.prg -gtstd -o/tmp/crud_dbf
mkdir -p /tmp/hdroid-crud-demo
cd /tmp/hdroid-crud-demo
/tmp/crud_dbf
```

No Windows, compile com `hbmk2 tests/crud_dbf.prg -gtwin` a partir da
raiz do projeto e execute o programa em uma pasta de testes.
A exclusão lógica usa `dbDelete()`; não executa `PACK`. Em uso compartilhado,
verifique os bloqueios e implemente tratamento de erros e concorrência.
A demonstração não implementa numeração única concorrente.

O exemplo visual está em
[browse_dbf.prg](../demo/src/dbf/harbour/browse_dbf.prg).
Na aba DBF local, toque em Preço, Validade ou Ativo para editar.
O Browse bloqueia o registro durante a gravação e libera o bloqueio
que adquiriu. Consulte [os controles](controles-hdroidgui.md#colunas-e-edição-com-sintaxe-hwgui)
para configurar EDITABLE, VALID, alinhamento e busca.

![Browse DBF](images/browse-dbf.png)
![Editor de preço](images/browse-edit.png)

## Aba Sobre

A demonstração mostra a versão do HDroidGUI, a revisão do Harbour,
a última entrada e o ID do ChangeLog, o compilador e os dados de
arquitetura e Android do dispositivo.

![Aba Sobre](images/about.png)

O [roadmap](hdroidgui-roadmap.md) registra os recursos implementados
e os pontos que permanecem em avaliação.

## LetoDBf remoto

O cliente RDD LetoDBf é incluído automaticamente no APK e no AAR, como
os demais RDDs disponíveis no HDroidGUI. Na primeira compilação, o build
baixa uma revisão fixa dos fontes.

```bash
./gradlew :demo:assembleCompletaDebug
```

Para testar o acesso remoto, configure um servidor LetoDBf acessível pela
rede ou VPN e informe seu endereço no aplicativo. O DBF local dispensa
servidor. Não é necessário instalar o cliente LetoDBf separadamente no Android
nem definir `LETO_SOURCE` para compilar o HDroidGUI.

### Instalar o servidor

No computador que guarda os dados, com Harbour, compilador C e dependências
do LetoDBf instalados, compile o servidor

```bash
git clone https://github.com/ItamarLins/LetoDBf.git ~/dev/LetoDBf
cd ~/dev/LetoDBf
hbmk2 letodb.hbp
```

Consulte o README do LetoDBf para configurar o servidor e as permissões.
Restrinja a porta à rede confiável ou use VPN. Evite expor o serviço
diretamente à internet.

## SQLite pelo LetoDBf

O SQLite é opcional e roda no servidor. O cliente Android usa a API
`leto_sqlt_*` através do LetoDBf. Para habilitar, instale SQLite 3.31 ou
superior com cabeçalhos e biblioteca de desenvolvimento no servidor.
No Ubuntu, o pacote de desenvolvimento é `libsqlite3-dev`.

```bash
cd ~/dev/LetoDBf
hbmk2 letodb.hbp -env:LETO_SQLITE=yes
```

No `letodb.ini` usado pelo servidor, configure um alias e um caminho absoluto
controlado pelo administrador

```ini
[SQLITE]
inventory = /srv/leto/sqlite/inventory.sqlite
```

Crie o diretório no servidor com permissões para o usuário do serviço e
reinicie o LetoDBf. O cliente recebe o alias `inventory`. Ele não escolhe
caminhos de arquivos no servidor. A criação requer permissão de escrita.

Exemplo Harbour após conectar ao servidor

```harbour
REQUEST LETO_CONNECT, LETO_DISCONNECT, LETO_SQLT_SUPPORTED
REQUEST LETO_SQLT_OPEN, LETO_SQLT_EXEC, LETO_SQLT_SELECT
REQUEST LETO_SQLT_COLUMN_INT, LETO_SQLT_CLOSE

// Em uma função, declare pDb como LOCAL.
IF leto_connect( "//192.168.0.125:2812/" ) >= 0
   IF leto_sqlt_supported()
      pDb := leto_sqlt_open( "inventory", 6 )
      IF ! Empty( pDb )
         IF leto_sqlt_exec( pDb, "CREATE TABLE IF NOT EXISTS exemplo (id INTEGER)" ) == 0
            IF leto_sqlt_select( pDb, "SELECT COUNT(*) FROM exemplo" ) == 1
               ? leto_sqlt_column_int( pDb, 1 )
            ENDIF
         ENDIF
         leto_sqlt_close( pDb )
      ENDIF
   ENDIF
   leto_disconnect()
ENDIF
```

O modo 1 abre somente para leitura, 2 para leitura e escrita e 6 permite
criar. Verifique os retornos de cada operação. As colunas começam em 1.
Para percorrer resultados, consulte `leto_sqlt_eof()` e
`leto_sqlt_nextrow()`. Feche o handle antes de desconectar.
Não concatene entradas livres de usuários em SQL. O servidor restringe
comandos como ATTACH, PRAGMA e carregamento de extensões.

Veja [conect_sqlite.prg](https://github.com/ItamarLins/LetoDBf/blob/master/tests/conect_sqlite.prg) no repositório
LetoDBf para um exemplo completo. O teste remoto do HDroidGUI cria e remove
uma tabela temporária de teste. Use um alias de testes.

```bash
# Na raiz do HDroidGUI, com a biblioteca cliente desktop compilada
LETO_LIBRARY="$HOME/dev/LetoDBf/lib/librddleto.a" \
  HD_TEST_LETO="//192.168.0.125:2812/" HD_TEST_SQLITE=inventory \
  ./scripts/test-databases.sh
```

Confira o nome real da biblioteca gerada pelo seu build. O exemplo visual
`Bancos` da demonstração permite testar DBF local e comunicação remota.
Não use um alias de produção nos testes de escrita.

## GPS e localização Android

[English guide](location-en.md)

`HDLocation` fornece posições do Android ao Harbour. A aplicação inicia
a sessão por uma ação do usuário e chama `Stop()` ao terminar. A primeira
solicitação abre a permissão de localização do Android.

```harbour
LOCAL oGPS, oInfo
TEXTVIEW oInfo TEXT "GPS parado"
LOCATION oGPS ON CHANGE {|o, hPos| oInfo:SetText( ;
   hb_ValToStr( hPos["latitude"] ) + ", " + hb_ValToStr( hPos["longitude"] ) ) } ;
   ON ERROR {|o, cErro| oInfo:SetText( cErro ) }
BUTTON oStart TEXT "Iniciar GPS" ON CLICK {|| oGPS:Start( 5000 ) }
BUTTON oStop TEXT "Parar GPS" ON CLICK {|| oGPS:Stop() }
```

Use `ON STATUS {|o, cStatus| ... }` para acompanhar mudanças de estado.
`GetStatus()` devolve o estado atual como texto.

| Estado | Significado |
| --- | --- |
| `stopped` | Serviço parado |
| `permission` | Aguardando permissão Android |
| `starting` | Iniciando serviço |
| `acquiring` | Serviço ativo, aguardando posição |
| `active` | Posição recebida |
| `error` | Falha na localização |

O callback de erro informa o motivo. `active` indica que uma posição
foi recebida nesta sessão. Confira `time_ms` para detectar posições antigas.

`Start( nInterval )` recebe milissegundos, com padrão de 10000 e mínimo de
1000. O intervalo é uma solicitação ao Android. O sistema pode entregar
posições em outra frequência. `GetPosition()` devolve a última posição
como hash ou NIL antes da primeira leitura. O callback recebe as chaves
`latitude`, `longitude`, `accuracy` (metros), `speed_mps` (m/s),
`bearing` (graus), `time_ms` (horário Unix em milissegundos) e
`provider`. Valores indisponíveis podem ser nulos.

Com permissão precisa e GPS habilitado, o serviço usa GPS. Se disponível,
o provedor de rede pode ser usado quando o GPS preciso não está disponível.
Enquanto o GPS procura sinal, não há troca automática por tempo limite.
O serviço em primeiro plano mantém a sessão com a tela apagada e exibe uma
notificação conforme as regras do Android. A sessão termina com `Stop()`
ou ao fechar a última atividade da aplicação. O serviço não reinicia
automaticamente após a morte do processo.

A classe entrega posições à aplicação. O envio autenticado ao servidor,
a autorização de entregas e o mapa devem ser implementados pela aplicação.
A aba **GPS** da demo mostra o início e a parada da captura.

## Mapa da posição

Crie um `WEBVIEW` e chame `ShowLocation( nLatitude, nLongitude )` ao receber
uma posição. As chamadas seguintes movem o marcador existente.

```harbour
WEBVIEW oMap SIZE -1,280 ZOOMTOOL JSCRIPT
// No callback ON CHANGE
oMap:ShowLocation( hPos["latitude"], hPos["longitude"] )
```

A aba GPS exibe o mapa do próprio dispositivo. O Leaflet acompanha a biblioteca
e os mapas do OpenStreetMap exigem internet. As solicitações de mapas informam
a região visualizada ao provedor. Para acompanhar outro dispositivo, a
aplicação deve enviar posições a um servidor autenticado e fornecer as
atualizações autorizadas à tela do observador.

## Problemas comuns

- **NDK incorreto** — confira `ANDROID_NDK_HOME` e a versão em `source.properties`.
- **SDK ausente** — confira `local.properties` e aceite as licenças.
- **LETO não encontrado** — confira se o APK foi gerado com uma versão atual do HDroidGUI. Verifique também o endereço e a disponibilidade do servidor.
- **SQLite indisponível** — confira o build do servidor e a seção `[SQLITE]`.
- **Texto com acentos incorretos** — confira a página de código original do DBF.
- **Aplicativo não inicia** — consulte `adb logcat -s AndroidRuntime Harbour`.

O build de produção exige assinatura própria. O APK debug serve para testes.

## Abas reordenáveis

Use `DRAGGABLE` para permitir pressionar e arrastar as abas. Sem essa
opção, a ordem permanece fixa. A página selecionada acompanha seu conteúdo.

```harbour
BEGIN TABS oTabs ITEMS { "Estoque", "Clientes", "Histórico" } VALUE 1 DRAGGABLE ;
   ON REORDER {|o, nFrom, nTo| SalvarOrdem(nFrom, nTo) }
   BEGIN LAYOUT oStock
      TEXTVIEW oTitle TEXT "Estoque"
   END LAYOUT oStock
   BEGIN LAYOUT oClients
      TEXTVIEW oClientTitle TEXT "Clientes"
   END LAYOUT oClients
   BEGIN LAYOUT oHistory
      TEXTVIEW oHistoryTitle TEXT "Histórico"
   END LAYOUT oHistory
END TABS oTabs
```

`ON REORDER` recebe as posições anterior e nova, começando em 1.
`ON CHANGE` continua recebendo a posição da página selecionada e é
executado quando essa posição muda. O aplicativo pode usar o evento de
reordenação para persistir a ordem.

Fontes dos clientes distribuídos
- PostgreSQL 18.7 — https://www.postgresql.org/ftp/source/v18.7/
- MariaDB Connector/C 3.4.11 — https://github.com/mariadb-corporation/mariadb-connector-c/tree/v3.4.11
Os scripts de build contêm os hashes e a adaptação do PostgreSQL para
Android anterior à API 26.
