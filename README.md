# HDroidGUI

![Marca HDroidGUI](docs/images/hdroidgui-logo.svg)

Interface Android em Kotlin para aplicações Harbour. O projeto compila e empacota
a ponte JNI e o runtime do fork Harbour que antes vinha do libharbour4a.
Os fontes PRG, os comandos de `hdroidgui.ch` e o ponto de entrada
`HDroidMain()` continuam disponíveis para os aplicativos Harbour.

[Architecture and Android overview — credits to Alexander Kresin](docs/architecture-and-android.md)

[API reference and Android examples](docs/api-reference.md)

[Manual de instalação, compilação e bancos de dados](docs/manual.md)

[Controles do HDroidGUI e portabilidade da HwGUI GTK4/WinAPI](docs/controles-hdroidgui.md)

[Roadmap e estado dos recursos](docs/hdroidgui-roadmap.md)

[GPS e localização Android — PT-BR](docs/manual.md#gps-e-localização-android) · [English guide](docs/location-en.md)

## Compilar

Use JDK 17, Git, GNU Make e um compilador C de ambiente (GCC no Linux ou
Clang no macOS). No Windows, execute o build nativo no WSL com o NDK Linux.
Instale a plataforma Android 17 (API 37) e o NDK 30.0.16248370 pelo SDK
Manager. Defina `ANDROID_HOME` para o SDK ou use `local.properties` no
Android Studio. Para indicar um NDK fora da pasta padrão do SDK, use
`ANDROID_NDK_HOME`.

```sh
./gradlew :hdroidgui:assembleRelease :demo:assembleDebug
```

O APK de demonstração fica em `demo/build/outputs/apk/completa/debug/demo-completa-debug.apk`.
A biblioteca AAR fica em `hdroidgui/build/outputs/aar/`. O Android mínimo é
7.0 (API 24). A biblioteca inclui arm64-v8a, armeabi-v7a, x86_64 e x86.
Para compilar apenas a arquitetura do aparelho usado no teste, passe
`-PhdroidAbis=arm64-v8a`.

O build baixa a revisão do [fork Harbour](https://github.com/ItamarLins/harbour-core)
fixada em `scripts/harbour-revision.txt`. Para usar um checkout
local dessa mesma revisão, defina `HARBOUR_SOURCE`. O script `./ndkbuild.sh`
gera as bibliotecas nativas em `hdroidgui/build/harbour/jniLibs-*/`.
Para limitar o paralelismo nativo, use `JOBS`. Os módulos TIP e cliente
NETIO usam os fontes da mesma versão do Harbour. O suporte a SSL no TIP
depende do HBSSL. O build inclui o cliente RDD LetoDBf no AAR e nos APKs e baixa uma revisão
fixa dos fontes na primeira compilação. O aplicativo já contém o cliente.
Para acesso remoto, configure apenas o servidor LetoDBf.

## Usar em um aplicativo

O gerador em `utils/newproject.prg` e os makefiles em `jni/` e `static/`
pertencem ao build antigo. Use o módulo Gradle `:demo` como modelo para
novos aplicativos.

O módulo `:demo` mostra como estender `HDActivity`, compilar um PRG para
`main.hrb` e empacotá-lo em `assets`. Use o compilador Harbour do fork
produzido no build também para gerar os módulos HRB do aplicativo.

Os novos comandos estão incluídos por `hdroidgui.ch`:

| Comando | Valor retornado por `GetValue()` |
| --- | --- |
| `COMBOBOX ... ITEMS ...`, `RADIOGROUP ... ITEMS ...` | Índice a partir de 1, ou 0 sem seleção |
| `SWITCH ...` | Valor lógico |
| `SLIDER ... MAX ...`, `PROGRESSBAR ... MAX ...` | Inteiro |
| `DATEPICKER ...` | Data no formato AAAA-MM-DD |
| `TIMEPICKER ...` | Hora no formato HH:MM |
| `BEGIN TABS ... ITEMS ...` / `END TABS ...` | Índice da aba a partir de 1 |
| `BEGIN SCROLL ...` / `END SCROLL ...` | Área de rolagem com um layout filho |

O `EDITBOX` aceita `INPUTTYPE` com `"email"`, `"number"`, `"decimal"`,
`"phone"` ou `"multi"`.

Nos controles que aceitam `ON CHANGE`, o bloco recebe o controle e o valor.
As guias recebem um layout por título. Os caminhos devolvidos por
`hd_getSysDir()` ficam no armazenamento do aplicativo.

```harbour
COMBOBOX oModo ITEMS { "Balcão", "Entrega" } VALUE 1 ;
   ON CHANGE { |o, n| hd_Toast( hb_ntos( n ) ) }
SLIDER oVolume MAX 100 VALUE 25
```

### Acesso à rede local

Se o seu aplicativo Android 17 usar servidores na LAN, declare
`android.permission.ACCESS_LOCAL_NETWORK` no manifesto do aplicativo.
Chame `hd_RequestLocalNetwork( {|lLiberado| ... } )` a partir de uma ação
do usuário e abra a conexão dentro do bloco quando `lLiberado` for
verdadeiro. O sistema mostra o pedido quando necessário.

## Exemplos de Browse

O Browse atual suporta edição de células em arrays e DBFs, busca incremental,
alinhamento, validação e bloqueio de registros DBF. Na demo, abra **DBF local**
e toque em um preço, data ou campo lógico para editar.

![Browse DBF](docs/images/browse-dbf.png)
![Edição de preço](docs/images/browse-edit.png)

A aba **Sobre** exibe a versão do HDroidGUI, a revisão e o ChangeLog do
Harbour, o compilador, a arquitetura e a versão do Android.

![Sobre](docs/images/about.png)


- [DBF local](demo/src/dbf/harbour/main.prg) cria e abre um DBF com quatro
  produtos. Gere o APK com `./gradlew :demo:assembleDbfDebug`.
- [API HTTPS](demo/src/rest/harbour/main.prg) consulta a URL configurada,
  inicialmente preenchida com DummyJSON. Aceita uma lista de produtos ou
  um objeto com `items` ou `products`. Gere o APK com
  `./gradlew :demo:assembleRestDebug`.

Os dois APKs têm identificadores próprios e podem ser instalados lado a
lado com a demo completa. O Android mínimo é 7.0.

## Campos GET

A aba **GET** da demo completa mostra variável vinculada, máscara, condição
de entrada (`WHEN`), validação de saída (`VALID`) e `:Refresh()`. Gere a
demo com `./gradlew :demo:assembleCompletaDebug`.

```harbour
LOCAL cCodigo := "123456", oCodigo

GET oCodigo VAR cCodigo PICTURE "@R 999-999" INPUTTYPE "number" ;
   WHEN {|| .T. } VALID {|cValor| Len( AllTrim( cValor ) ) == 6 }
```

O campo apresenta a máscara ao sair da edição. Durante a edição, aceita os
caracteres do valor e valida as posições da máscara antes de gravar. Com
`@R`, o exemplo exibe `123-456` e vincula `123456`. O bloco `VALID`
recebe o valor convertido e o controle. Se retornar `.F.`, o campo
mantém o foco e restaura o valor anterior na variável. Para exibir uma
mudança feita diretamente na variável, chame `oCodigo:Refresh()`.


## Testes de bancos no Android

No demo, abra a aba **Bancos**. O teste de DBF local cria, grava, reabre e
remove uma tabela temporária em PTISO, com texto UTF-8 na aplicação.

Para testar o LetoDBf, informe o servidor no formato
`//192.168.0.125:2812/`. O cliente já acompanha o APK.
O campo DBF remoto é opcional e abre a tabela somente para leitura.
O alias SQLite também é opcional e exige um servidor LetoDBf com a extensão
SQLT habilitada. Configure um alias exclusivo de testes no servidor.
O teste cria uma tabela de nome aleatório nesse banco, grava, consulta e
tenta removê-la ao terminar. Use uma base descartável.

O teste de conexão é síncrono e pode aguardar o timeout de rede.

Para repetir os testes no computador com Harbour instalado

```sh
./scripts/test-databases.sh
```

Para executar os testes no computador com LetoDBf e SQLite remoto, informe
a biblioteca desktop `librddleto.a` e um servidor de testes. Os APKs já incluem
o cliente Android.

```sh
LETO_LIBRARY=/caminho/librddleto.a \
HD_TEST_LETO=//192.168.0.125:2812/ \
HD_TEST_DBF=produtos.dbf \
HD_TEST_SQLITE=alias_de_testes \
./scripts/test-databases.sh
```

Os campos DBF remoto e SQLite são opcionais. O script retorna código 1
se um teste executado falhar. O alias SQLite deve apontar para uma base
descartável, pois o teste cria uma tabela temporária e a remove ao terminar.
