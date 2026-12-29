# Controles do HDroidGUI e portabilidade da HwGUI

O HDroidGUI renderiza os controles no Android por meio de Kotlin. O código de
interface é escrito em Harbour e pode reaproveitar regras de negócio e acesso
a dados de projetos HwGUI. Na interface, substitua os comandos baseados em
coordenadas por layouts, margens e espaçamento. Os comandos com `@ x,y`
também são aceitos para facilitar a portabilidade. O Android posiciona os
controles na ordem do layout e ignora as coordenadas. Use as opções de
tamanho em dp. Os comandos próprios do HDroidGUI continuam disponíveis.

## Sintaxe de origem HwGUI

```harbour
@ 0,0 SAY "Quantidade" SIZE 120,24
@ 0,0 GET UPDOWN oQtd VAR nQtd RANGE 0,999 SIZE 120,40
@ 0,0 GET CHECKBOX oAtivo VAR lAtivo CAPTION "Ativo" WHEN {|| .T. }
@ 0,0 GET COMBOBOX oStatus VAR nStatus ITEMS { "Novo", "Concluído" }
@ 0,0 GET DATEPICKER oData VAR dData
@ 0,0 TAB oTab ITEMS { "Cadastro", "Detalhes" }
BEGIN PAGE "Cadastro" OF oTab
   @ 0,0 BUTTON oOk CAPTION "Confirmar" ON CLICK {|| .T. }
END PAGE OF oTab
BEGIN PAGE "Detalhes" OF oTab
   @ 0,0 SAY "Detalhes"
END PAGE OF oTab
```

A sintaxe coordenada oferece os controles comuns `SAY`, `GET`, `EDITBOX`,
`BUTTON`, `CHECKBOX`, `COMBOBOX`, `RADIOGROUP` com `RADIOBUTTON`,
`TREE`, `TAB`, `OWNERBUTTON`, `UPDOWN`, `TRACKBAR`, `PROGRESSBAR`,
`DATESELECT` e as variantes `GET` indicadas no cabeçalho. Para agrupamento visual, use
`BEGIN GROUPBOX` e `END GROUPBOX`. As opções de pintura, handles,
estilos WinAPI, callbacks de ciclo de vida e controles específicos do
desktop ainda não têm equivalência integral. Use as opções nativas do
HDroidGUI quando precisar desses recursos. `DATESELECT` usa o campo de
data com calendário do Android. A edição formatada usa o sistema de
`PICTURE` do HDroidGUI.


## Controles disponíveis

| Na HwGUI | No HDroidGUI | Diferenças ao portar |
| --- | --- | --- |
| Janela e diálogo | `INIT WINDOW`, `ACTIVITY`, `INIT DIALOG` | Use uma janela ou atividade para a tela e diálogos para interações modais. |
| Posicionamento e rolagem | `BEGIN LAYOUT`, `BEGIN PANEL`, `BEGIN SCROLL`, margens e espaçamento | Organize a tela em layouts verticais ou horizontais. |
| `SAY`, `GET`, `BUTTON` | `TEXTVIEW`, `GET`, `EDITBOX`, `BUTTON` | Use `GET oCampo VAR xValor` para vincular variáveis e aplicar `PICTURE`, `WHEN`, `VALID` e `:Refresh()`. O `EDITBOX` continua disponível para leitura e gravação por métodos. |
| `CHECKBOX`, `RADIOGROUP`, `COMBOBOX` | Os mesmos tipos de controle, mais `SWITCH` | `GET CHECKBOX`, `GET COMBOBOX` e `GET RADIOGROUP` vinculam variáveis e aceitam `WHEN`, `VALID` e `:Refresh()`. O valor de combo e radiogrupo é o índice a partir de 1. |
| `TAB` | `BEGIN TABS` com um layout por página | A seleção da aba usa índice a partir de 1. |
| `BROWSE` para DBF e array | `BROWSE DBF`, `BROWSE ARRAY` | Suporta cabeçalho, rodapé, rolagem horizontal e ações por toque. Uma API REST pode preencher o array. |
| `PROGRESSBAR`, `TRACKBAR`, `DATEPICKER` | `PROGRESSBAR`, `SLIDER`, `DATEPICKER`, `TIMEPICKER` | Data e hora usam diálogos nativos. No Harbour, os valores usam AAAA-MM-DD e HH:MM. |
| Imagem, WebView e menu | `IMAGEVIEW`, `WEBVIEW`, `MENU`, `MENUITEM` | Suporte básico de exibição e navegação. |
| Mensagens, temporizador e notificações | `hd_MsgInfo()`, `hd_MsgYesNo()`, `hd_MsgGet()`, `SET TIMER`, `INIT NOTIFICATION` | As funções de mensagem recebem um bloco de conclusão. |

## Recursos já disponíveis e pontos a avaliar

O Browse oferece edição de texto, números, datas e valores lógicos,
navegação, busca incremental, filtros, colunas alinhadas, separadores,
ícones por célula e callbacks. A edição DBF usa bloqueio do registro.
A demo DBF mostra preço, validade e ativo editáveis.

![Browse DBF no Android](images/browse-dbf.png)
![Editor de preço no Android](images/browse-edit.png)

Há controles para botões com ícone, barras de ações, listas, checklist,
árvore, gráficos, divisores e entrada numérica com incremento. A leitura
GTIN/QR está demonstrada no aplicativo de exemplo.

A equivalência completa com o GRID desktop, incluindo seleção múltipla e
redimensionamento interativo de colunas, e os controles específicos WinAPI
como RICHEDIT, REBAR e PAGER permanecem pontos a avaliar conforme a aplicação.
Consulte o [roadmap](hdroidgui-roadmap.md) para o estado das prioridades.

### GET para controles de seleção

Checkbox, combo e radiogrupo vinculam a variável ao estado do controle. `WHEN`
é avaliado antes de aceitar uma mudança, `VALID` recebe o novo valor e o
controle; quando a validação retorna `.F.`, o valor anterior é restaurado.
`Refresh()` mostra alterações feitas pelo código. Combo e radiogrupo usam o
índice da opção, começando em 1:

```harbour
LOCAL lAtivo := .F., oAtivo, lPodeEditar := .T., lPermiteInativo := .F.
LOCAL nStatus := 1, oStatus, nVisibilidade := 1, oVisibilidade
GET CHECKBOX oAtivo VAR lAtivo TEXT "Produto ativo" ;
   WHEN {|lOld, oGet| lPodeEditar } VALID {|lNew, oGet| lNew .OR. lPermiteInativo }
GET COMBOBOX oStatus VAR nStatus ITEMS { "Rascunho", "Ativo", "Bloqueado" } ;
   WHEN {|nOld, oGet| lPodeEditar } VALID {|nNew, oGet| nNew > 1 }
GET RADIOGROUP oVisibilidade VAR nVisibilidade ITEMS { "Público", "Privado" } ;
   VALID {|nNew, oGet| nNew == 1 }
```

## Fontes e exemplos

- [Comandos do HDroidGUI](../src/include/hdroidgui.ch)
- [Comandos dos controles adicionais](../src/include/hdcontrols.ch)
- [Browse com DBF local](../demo/src/dbf/harbour/browse_dbf.prg)
- [Browse com API HTTPS](../demo/src/rest/harbour/browse_rest.prg)
- [Login e estoque do SCI Android](../demo/src/sci/harbour/main.prg)

## Ações com ícones

`OWNERBUTTON` aceita texto, ícone, dica, estado habilitado e ação.
`BEGIN TOOLBAR` organiza os controles horizontalmente, com rolagem quando necessário.

```harbour
BEGIN TOOLBAR oAcoes
   OWNERBUTTON oIncluir TEXT "Incluir" ICON "add" TOOLTIP "Incluir produto" ;
      ON CLICK {|| IncluirProduto() }
   OWNERBUTTON oExcluir TEXT "Excluir" ICON "delete" ;
      ENABLED .F. ON CLICK {|| ExcluirProduto() }
END TOOLBAR oAcoes
oExcluir:SetEnabled( .T. )
```

Os ícones incluídos são `add`, `edit`, `delete`, `save`, `search` e `back`.
Para usar um recurso Android próprio, informe `ICON "$$nome_do_recurso"`.

Os SVG de origem ficam em `icons/`. O conversor `scripts/svg-to-vector.py`
gera XML VectorDrawable para inclusão em `hdroidgui/src/main/res/drawable/`.
Aceita caminhos simples, cores sólidas, traço e atributos de estilo inline.
Grupos, transformações, gradientes e folhas CSS externas ficam fora do conversor.
O Android carrega o XML compilado como recurso.

Para SVG em tempo de execução, use `IMAGEVIEW` ou `:SetImage()` com um
arquivo local ou URI `content:` de tipo `image/svg+xml`. Caminhos relativos
são resolvidos no armazenamento privado do aplicativo. A demo copia
`levels.svg` dos assets com `hd_cpFromAsset()` e o exibe na aba Sobre.

```harbour
IMAGEVIEW oImagem URI "levels.svg" SIZE 240,120
oImagem:SetImage( "outro.svg" )
```

O carregamento aceita até 2 MiB de XML UTF-8 e rejeita DTD e entidades.
O SVG é renderizado com AndroidSVG em bitmap de até 1024 pixels por lado
máximo. Para ícones estáticos, VectorDrawable continua disponível.
Ao distribuir o AAR diretamente, inclua a dependência
`com.caverock:androidsvg-aar:1.4` no aplicativo.


## Formulários XML e CSS

O conversor `scripts/xml-to-prg.py` gera código Harbour a partir do XML e do
CSS durante o desenvolvimento. O aplicativo compila o PRG gerado. Não há
interpretador de código Harbour em XML nem leitura desses arquivos em execução.

O exemplo completo está em `demo/src/main/forms/` e na aba XML e CSS da demo.
Para regenerar o PRG:

```bash
python3 scripts/xml-to-prg.py demo/src/main/forms/produto.xml \
  demo/src/main/harbour/form-produto.prg --css demo/src/main/forms/produto.css
```

O XML descreve controles e IDs. O PRG fornece os blocos `value`, `when`,
`valid` e `click` em um hash por ID. `value` é obrigatório nos controles
vinculados e recebe os argumentos de leitura e gravação. `when` e `valid`
são opcionais e seguem as regras dos GETs existentes. `click` é obrigatório
nos botões. O retorno da função gerada é um hash de objetos para chamar
`Refresh()`, `SetText()` e outros métodos.

Exemplo de vínculo no PRG:

```harbour
hBindings["nome"] := { "value" => {|x, lWrite| ;
   Iif( x != NIL .OR. hb_defaultValue( lWrite, .F. ), cNome := x, cNome ) }, ;
   "when" => {|| lEditar }, "valid" => {|x| !Empty( x ) } }
hControls := FormProduto( hBindings )
```

São aceitos `form`, `layout`, `text`, `get`, `checkbox`, `combobox`,
`radiogroup`, `option` e `button`. Layouts aceitam orientação vertical ou
horizontal. GET aceita picture, hint, inputtype e password.

O CSS aceita seletores simples de elemento, classe e ID, além de `style`
no XML. As propriedades aceitas são width, height, color, background-color,
margin, padding, font-family, font-size, font-weight e font-style. As cores
usam #RRGGBB, as fontes aceitam default, sans-serif, serif e monospace.
Margin e padding aceitam uma ou quatro medidas na ordem superior, direita,
inferior, esquerda. As medidas são convertidas para unidades do HDroidGUI,
sem reproduzir o motor de layout de um navegador.

### Importação da HwGUI

O conversor reconhece `part class="form"` e converte partes simples label,
editbox e button. Organiza os controles em linhas pela posição original.
Usa varName ou Name como ID quando disponível. Sem esses nomes, gera um ID.
Os métodos embutidos no XML são sinalizados na saída e precisam ser ligados
a blocos no PRG. Formulários com classes ou estruturas não suportadas geram
erro. A geometria de desktop não é preservada integralmente.

```bash
python3 scripts/xml-to-prg.py formulario-hwgui.xml formulario.prg
```

### Abas em XML

```xml
<tabs id="oTab" value="1">
  <page id="tab1" title="Cadastro">
    <get id="nome" hint="Nome" />
  </page>
  <page id="tab2" title="Estoque">
    <text id="qtd" text="Quantidade" />
  </page>
</tabs>
```

Cada page gera um layout acessível em `hControls["tab1"]`. O objeto de abas
fica em `hControls["oTab"]`. O índice inicial começa em 1. Para receber a
mudança de página, registre o bloco opcional `change` no PRG.

```harbour
hBindings["oTab"] := { "change" => {|oTab, nPagina| MinhaAcao( nPagina ) } }
```

Os controles de cada página mantêm seus vínculos usuais. IDs devem ser
únicos em todo o formulário.

### Abas de formulários HwGUI

O importador também reconhece `part class="page"`, a propriedade `Tabs`
com títulos simples separados por vírgula e filhos `PageSheet` numerados
a partir de 1. Cada página vira um layout HDroidGUI. Controles internos seguem
as mesmas limitações da importação de formulários simples. `ownerbutton` vira
botão de texto e exige vínculo `click` no PRG. Recursos gráficos da HwGUI
não são importados.

O exemplo `utils/designer/samples/test_bmp.xml` da HwGUI usa essa estrutura,
mas contém também menu, browse, tree e calendário ainda não importados.
O conversor informa a classe não suportada e interrompe a conversão.

## Navegação de BROWSE com DBF

`GoTo(n)` usa índices de linha a partir de 1. `Refresh()` reconstrói o
filtro e procura preservar o registro corrente quando ele ainda pertence
ao resultado. `RefreshRow(n)` invalida a linha em cache.

Filtros por expressão Harbour percorrem o DBF para montar a lista de
registros. Em bases grandes, essa operação pode custar tempo e memória,
especialmente pela rede.

Para executar o teste de navegação com DBFCDX no computador:

```bash
hbmk2 tests/browse_dbf_test.prg src/prg/hdbrowse.prg src/prg/hdlocale.prg -o/tmp/test-browse
/tmp/test-browse
```

## Busca incremental no BROWSE

Ative antes de mostrar a tela, após criar o browse.

```harbour
oBrowse:EnableSearch( 2, NIL, "Buscar descrição..." )
```

O primeiro argumento é a coluna, contando a partir de 1. A busca padrão
compara o início do texto sem diferenciar maiúsculas e minúsculas conforme
a página de código Harbour. A primeira ocorrência é selecionada.
Sem resultado, o registro corrente é preservado.

A busca padrão percorre as linhas. Para DBFs grandes ou remotos, forneça um
bloco que retorne a posição da linha ou zero quando não encontrar. O bloco
recebe o browse e o prefixo em maiúsculas. Exemplo para um DBF sem filtro
adicional, com a ordem ativa criada por `Upper(DESCRICAO)`.

```harbour
oBrowse:EnableSearch( 2, {|o, cPrefixo| BuscarProduto( cPrefixo ) }, "Buscar descrição..." )

STATIC FUNCTION BuscarProduto( cPrefixo )
   IF PRODUTOS->( dbSeek( cPrefixo ) )
      RETURN PRODUTOS->( OrdKeyNo() )
   ENDIF
   RETURN 0
```

A posição retornada deve corresponder à linha exibida. Com filtro próprio
do browse, converta a posição do índice para a linha filtrada. A busca é
executada no fluxo da interface, após 250 ms sem digitação. Evite varreduras
pela rede no bloco de busca.

Ao confirmar pelo botão de busca do teclado, a linha encontrada é ativada
se o browse tiver um bloco de clique. Sem bloco, a linha permanece selecionada.
Quando não há correspondência, o campo informa que nenhum resultado foi encontrado.

### Separadores do BROWSE

As propriedades seguem o HBrowse do HwGUI. Configure antes de exibir a tela.

```harbour
oBrowse:lDispSep := .T.
oBrowse:sepColor := 0x605040
oBrowse:sepColorHdr := 0x907050
```

O padrão exibe separadores horizontais e verticais. `lDispSep := .F.`
oculta os separadores. As cores numéricas usam a ordem RGB do Harbour
(RED no byte menos significativo). Também são aceitas cores como `"#405060"`.

### Colunas e edição com sintaxe HwGUI

```harbour
@ 3,80 BROWSE oBrw DATABASE OF oDlg SIZE 720,480 FONT oBrwFont ;
   STYLE WS_VSCROLL + WS_HSCROLL ;
   ON POSCHANGE {|| UpGetEstoque(oDlg) } ;
   ON RIGHTCLICK {|o,nLine,nCol| ClickEsquerdo(o,nLine,nCol,oBrw) }

ADD COLUMN {|| EST->CODIGO } TO oBrw HEADER "Código" LENGTH 12 ;
   JUSTIFY LINE DT_LEFT JUSTIFY HEAD DT_CENTER
ADD COLUMN FieldBlock( "PRECO" ) TO oBrw HEADER "Preço" LENGTH 12 ;
   EDITABLE JUSTIFY LINE DT_RIGHT JUSTIFY HEAD DT_CENTER ;
   PICTURE "@E 999,999.99" VALID {|x| x >= 0 }
ADD COLUMN FieldBlock( "VALIDADE" ) TO oBrw HEADER "Validade" LENGTH 12 ;
   EDITABLE JUSTIFY LINE DT_CENTER JUSTIFY HEAD DT_CENTER
ADD COLUMN FieldBlock( "ATIVO" ) TO oBrw HEADER "Ativo" LENGTH 6 ;
   EDITABLE JUSTIFY LINE DT_CENTER JUSTIFY HEAD DT_CENTER
oBrw:aColumns[1]:bColorBlock := {|o,n,c| { 0xFFFFFF, 0x303030, 0xFFFFFF, 0x805020 } }
oBrw:aColumns[1]:aBitmaps := { { {|v,sel| !Empty(v) }, "$$hd_action_save" } }
```

O BROWSE DATABASE usa o alias selecionado. No Android, o layout determina a
posição e o tamanho em dp. As coordenadas e os estilos WinAPI são aceitos
como referência e não controlam a janela. O clique direito corresponde ao
toque prolongado na célula. Toque em uma célula EDITABLE para abrir a edição.

O bloco editável recebe `NIL` na leitura e o novo valor na escrita.
A classe Browse gerencia o bloqueio do registro DBF durante a gravação. Use
`FieldBlock( "PRECO" )` para a coluna editável. A classe bloqueia o registro
na gravação, confirma a alteração e libera o bloqueio que adquiriu. A edição aceita texto, números, datas e valores lógicos.
VALID e WHEN recebem o valor, o browse e a coluna. A demo DBF contém um exemplo
de gravação com bloqueio.

As imagens aceitam nomes de recursos Android com prefixo `$$` ou caminhos
locais. Objetos HBitmap nativos de GTK4/WinAPI não são transferidos ao Android.

A borda externa do BROWSE usa `sepColor`. Para ocultá-la, defina
`oBrowse:lNoBorder := .T.` antes de exibir a tela.

### Idioma e páginas de código

O Android inicia o Harbour em UTF-8 e seleciona o idioma pela configuração
regional do dispositivo. Para forçar pt-BR na aplicação, use
`hd_SetLocale( "pt-BR" )`. O BROWSE mostra números com vírgula em português
e aceita vírgula ou ponto na edição. `JUSTIFY LINE DT_RIGHT` alinha o valor
à direita e `JUSTIFY HEAD DT_CENTER` centraliza o cabeçalho.

Escolha a página da tabela conforme os bytes existentes. A escolha não depende
do idioma do Android. Passe a mesma página ao criar e ao abrir o arquivo.

```harbour
hd_SetLocale( "pt-BR" )
// A interface permanece UTF-8. Escolha PTISO, PT850 ou outra página registrada.
dbCreate( "produtos.dbf", { { "NOME", "C", 40, 0 } }, "DBFCDX", NIL, NIL, NIL, "PTISO" )
IF dbUseArea( .T., "DBFCDX", "produtos.dbf", "PROD", .T., .F., "PTISO" )
   PROD->( dbAppend() )
   PROD->NOME := "Ação"
   PROD->( dbCloseArea() )
ENDIF
```

As funções usam o parâmetro de página de código do RDD. O Harbour converte
os campos entre a página da VM e a da tabela. A página precisa corresponder ao
arquivo existente. Abrir com outra página pode produzir texto incorreto.
Confira a página efetiva com `dbInfo( DBI_CODEPAGE )` de `dbinfo.ch`.

`DBFCDX`, `DBFNTX`, `DBFFPT`, `DBFDBT` e as páginas `UTF8`,
`UTF8EX`, `PTISO` e `PT850` são solicitados na biblioteca. O build
inclui SQLMIX, SDDPG e SDDMY com clientes Android para PostgreSQL e
MariaDB/MySQL. SDDOCI requer SDK externo compatível. Consulte o
[manual de bancos](manual.md#sqlmix-e-bancos-sql). O cliente LetoDBf
é incluído por padrão e `LETO_SOURCE` pode selecionar outro checkout.

Teste da codificação em disco

```bash
hbmk2 tests/locale_dbf_test.prg src/prg/hdlocale.prg -o/tmp/test-locale-dbf
/tmp/test-locale-dbf
```

## Panel

`BEGIN PANEL` agrupa controles em uma área com borda e legenda opcionais.
Por padrão, os controles ficam na vertical. Use `HORIZONTAL` para uma linha
de controles e `NOBORDER` para ocultar a borda.

```harbour
BEGIN PANEL oDados CAPTION "Dados" SIZE -1, -2 BORDERCOLOR "#6485A6"
   SET oDados PADDING LEFT 12 TOP 10 RIGHT 12 BOTTOM 10
   EDITBOX oNome HINT "Nome"
END PANEL oDados
```

O Panel aceita `BACKCOLOR`, `TEXTCOLOR`, `FONT`, margens e padding.
É possível aninhar painéis e layouts.

## Painel lateral recolhível

Use `BEGIN LEFT PANEL` dentro de um layout horizontal. O painel reserva
`WIDTH` unidades quando expandido e mantém um botão de 40 unidades quando
recolhido. O conteúdo ao lado pode usar largura zero para ocupar o espaço restante.

```harbour
BEGIN LAYOUT oLinha HORIZONTAL SIZE -1, -1
   BEGIN LEFT PANEL oMenu WIDTH 220 CAPTION "Menu"
      BUTTON oInicio TEXT "Início" ON CLICK {|| AbrirInicio() }
   END LEFT PANEL oMenu
   BEGIN LAYOUT oConteudo SIZE 0, -1
      TEXTVIEW oTitulo TEXT "Página inicial"
   END LAYOUT oConteudo
END LAYOUT oLinha

oMenu:bOnCollapse := {|| AvisarRecolhimento() }
oMenu:bOnExpand := {|| AvisarExpansao() }
oMenu:ToggleCollapse()
```

`SetCollapsed(.T.)` recolhe e `SetCollapsed(.F.)` expande.
Use `COLLAPSED` na declaração para iniciar recolhido. No Android, o botão
controla a expansão por toque. Para mouse ou caneta com hover, use
`oMenu:SetAutoCollapse(.T.)`. Ao sair do painel, ele recolhe após 800 ms.
Ao entrar novamente, expande. Em telas sensíveis ao toque, use o botão.

## Menu de navegação com hambúrguer

`BEGIN DRAWER` adiciona o botão ☰ e um menu lateral sobre a tela.
O menu usa o tema da Activity Android. No demo, o tema acompanha o modo claro
ou escuro do sistema. Toque fora do menu, use o botão de fechar ou volte
para dispensá-lo.

```harbour
BEGIN LAYOUT oTela SIZE -1, -1
   BEGIN DRAWER oMenu WIDTH 248 CAPTION "Navegação"
      BUTTON oClientes TEXT "Clientes" ON CLICK {|| oMenu:Close(), AbrirClientes() }
   END DRAWER oMenu
   TEXTVIEW oTitulo TEXT "Painel principal"
END LAYOUT oTela
```

O primeiro drawer do layout é exibido no início. Os demais controles ficam
na área principal. `Open()`, `Close()`, `Toggle()` e `SetOpen()` permitem
controlar o menu pelo Harbour.

## Painéis e botões com estilos

`INIT STYLE` define cores sólidas ou gradientes e a cor do texto.
Use `HSTYLE` em `BEGIN PANEL` e `HSTYLES` em `OWNERBUTTON`.
Os três estilos do botão representam os estados normal, pressionado e focado.
No Android, o foco pode ser obtido por teclado ou controle direcional.

```harbour
INIT STYLE oNormal COLORS 0x805020, 0x603810 ORIENT 1 TEXTCOLOR 0xffffff
INIT STYLE oPressed COLORS 0x502808 ORIENT 1 TEXTCOLOR 0xffffff
INIT STYLE oFocused COLORS 0xa07038 ORIENT 1 TEXTCOLOR 0xffffff

BEGIN PANEL oTopo HORIZONTAL HSTYLE oNormal
   OWNERBUTTON oData TEXT "Data" HSTYLES oNormal, oPressed, oFocused ;
      ON CLICK {|| hd_Toast( Dtoc( Date() ) ) }
END PANEL oTopo
```

Também é possível atribuir `oControle:oStyle` diretamente. Os valores
numéricos de cor seguem a convenção do Harbour. As cores explícitas têm
prioridade sobre o tema do Android.

### Contrato dos blocos do Browse

O Browse chama os blocos com `{ | xValor, oBrowse, nCol | ... }`.
Na leitura, `xValor` é `NIL`. Na gravação, contém o novo valor.
`FieldBlock( "PRECO" )` funciona diretamente em colunas DBF.
O Browse bloqueia o registro durante a gravação e libera o bloqueio
que adquiriu. Bloqueios já existentes são preservados.

Para repetir o teste de concorrência local, execute `python3 tests/run_browse_lock_test.py`
com `hbmk2` disponível no PATH. O teste usa um DBF temporário.

### Tipos de edição

O Browse edita texto, números, datas e valores lógicos conforme o tipo
retornado pelo bloco. Datas usam o formato ativo de `SET DATE FORMAT`.
Valores lógicos são apresentados como caixa de seleção no editor.
Para números, `PICTURE` controla a precisão e rejeita valores que não cabem
na máscara. Entradas como `1.234,56` e `1,234.56` são aceitas.
Um único separador é interpretado como decimal.

### Datas no GET e Browse

Datas aceitam `010226`, `01/02/26`, `01022026` e `01/02/2026`.
O calendário nativo também pode preencher o campo. Enter ou Tab confirma
a edição no Browse e avança no GET. O ano curto respeita o `SET EPOCH` ativo.

```harbour
SET DATE FORMAT TO "dd/mm/yy"
SET EPOCH TO Year( Date() ) - 90
SET CENTURY OFF
```

A configuração do EPOCH pertence à aplicação Harbour.

### GET STEP e GROUPBOX

```harbour
LOCAL nQuantidade := 12, oQuantidade, oGrupo
BEGIN GROUPBOX oGrupo CAPTION "Quantidade" SIZE -1, -2
   GET STEP oQuantidade VAR nQuantidade STEP 1 MIN 0 MAX 999 ;
      PICTURE "999" VALID {|n| n >= 0 }
END GROUPBOX oGrupo
```

Os botões ajustam o valor pelo passo configurado e respeitam os limites.
O GET executa `WHEN` e `VALID` e oferece `:Refresh()`.
O GROUPBOX organiza os controles em um painel com título e borda.

### Sintaxe HwGUI para UPDOWN e DATESELECT

```harbour
LOCAL upd := 12, d1 := Date()
@ 20,170 GET UPDOWN upd RANGE 0,80 SIZE 50,30
@ 160,170 GET DATESELECT d1 SIZE 110,20
```

Também é possível obter os objetos com `GET UPDOWN oUpd VAR upd` e
`GET DATESELECT oDate VAR d1`. As coordenadas são determinadas pelo layout
Android. O tamanho informado é usado como dimensão do controle.

## Rolagem horizontal e vertical

As declarações `@ x,y` preservam a sintaxe HwGUI. O layout Android organiza
os controles e o valor de `SIZE` é medido em dp. Para formulários largos,
use um layout dentro de `BEGIN SCROLL oScroll BOTH`.

```harbour
BEGIN SCROLL oScroll BOTH
   BEGIN LAYOUT oForm
      BEGIN LAYOUT oLinha HORIZONTAL
         @ 0,0 SAY "Código" SIZE 120,40
         @ 0,130 GET oCodigo VAR cCodigo SIZE 300,40
         @ 0,440 BUTTON oOk CAPTION "Confirmar" SIZE 140,40 ON CLICK {|| .T. }
      END LAYOUT oLinha
   END LAYOUT oForm
END SCROLL oScroll
```

`BEGIN SCROLL oScroll` continua vertical. Use `HORIZONTAL` para rolar
apenas na horizontal ou `BOTH` para ambos os eixos. Inclua um layout como
filho da rolagem. Os controles precisam ocupar espaço além da área visível
para que a rolagem apareça.


## HCheckList e HListBox

Os controles usam índices a partir de 1. A lista de marcação aceita
`{ descrição, marcado, valor }` por item. A lista simples aceita textos
ou pares `{ descrição, valor }`. Os valores permanecem no Harbour.

```harbour
CHECKLIST oChecks ITEMS { { "Loja", .T., 1 }, { "Depósito", .F., 2 } } ;
   SIZE -1, 200 ON CHANGE {|o, aIndices| /* tratar seleção */ }

LISTBOX oList ITEMS { { "Loja", 1 }, { "Depósito", 2 } } SIZE -1, 200

// Após a interação
aValores := oChecks:GetCheckedValues()
nSelecionado := oList:GetValue()
```

HCheckList oferece SetItems(), AddItem(), DeleteItem(), Clear(),
GetCount(), IsChecked(), SetChecked(), GetChecked(), GetCheckedItems()
e GetCheckedValues(). HListBox oferece também AddItems(), SetItem(),
GetValue() e SetValue().


## HTab e HTree

As abas criadas com BEGIN TABS ou com a sintaxe de TAB usam HTab.
SetTab(), GetActivePage(), MovePage(), DeletePage(), SetTabDisabled()
e SetDraggable() usam índices a partir de 1. Page(n) devolve um
HTabPage com Disable(), Enable() e IsDisabled().

HTree mantém AddNode() e SelectNode() e oferece GetSelected(), Select(),
Expand(), Clean() e Refresh(). Os nós oferecem AddNode(), Delete(),
GetText(), SetText(), getNodeIndex(), PrevNode() e NextNode().
A navegação percorre os nós visíveis na ordem da árvore.


## HChart e HSplitter

HChart desenha gráficos nativos de barras, linhas e pizza. Cada linha
dos dados contém um rótulo e um ou mais valores. Linhas adicionais de
valores representam séries no gráfico de linhas. As cores são números
RGB no formato 0xRRGGBB.

```harbour
CHART oChart TYPE CHART_LINE DATA { { "Jan", 10, 12 }, { "Fev", 15, 9 } } ;
   TITLE "Vendas" SIZE -1, 220
oChart:SetData( { { "Mar", 18, 11 }, { "Abr", 20, 14 } } )
```

HChart oferece SetData(), SetColors(), SetType(), SetTitle() e Refresh().

HSplitter deve ficar entre dois filhos de um layout linear. Em um layout
horizontal, o divisor vertical redimensiona a largura dos vizinhos.
Para um layout vertical, use HORIZONTAL. Defina os tamanhos iniciais
dos painéis para que possam compartilhar o espaço disponível.

```harbour
BEGIN LAYOUT oRow HORIZONTAL SIZE -1, -1
   BEGIN LAYOUT oLeft SIZE 0, -1
      TEXTVIEW oLabel TEXT "Esquerda"
   END LAYOUT oLeft
   SPLITTER oSplit SIZE 8, -1 MIN 48
   BEGIN LAYOUT oRight SIZE 0, -1
      TEXTVIEW oLabel2 TEXT "Direita"
   END LAYOUT oRight
END LAYOUT oRow
```

## Audio and video

`HMediaPlayer` uses Android VideoView and MediaController. It supports local
paths, content URIs and HTTPS sources. Relative paths are resolved in private
application storage. Copy bundled assets with `hd_cpFromAsset()` first.
Playback is scoped to the visible activity and pauses when it stops.

```harbour
MEDIAPLAYER oMedia SOURCE "clip.mp4" SIZE -1,240 CONTROLS .T. ;
   ON END {|o| oStatus:SetText( "Finished" ) } ;
   ON ERROR {|o, nWhat, nExtra| oStatus:SetText( "Playback error" ) }
oMedia:Play()
oMedia:Pause()
oMedia:Seek( 1500 )
oMedia:Stop()
```

`:SetSource()` changes the source. `:Position()` and `:Duration()` return
milliseconds. Supported codecs depend on the device. The demo's **Mídia**
tab includes a local test video. HTTP cleartext access depends on the
application's Android network security policy.
