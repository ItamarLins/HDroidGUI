# Controles do HDroidGUI e portabilidade da HwGUI

O HDroidGUI renderiza os controles no Android por meio de Kotlin. O código de
interface é escrito em Harbour e pode reaproveitar regras de negócio e acesso
a dados de projetos HwGUI. Na interface, substitua os comandos baseados em
coordenadas por layouts, margens e espaçamento.

## Controles disponíveis

| Na HwGUI | No HDroidGUI | Diferenças ao portar |
| --- | --- | --- |
| Janela e diálogo | `INIT WINDOW`, `ACTIVITY`, `INIT DIALOG` | Use uma janela ou atividade para a tela e diálogos para interações modais. |
| Posicionamento e rolagem | `BEGIN LAYOUT`, `BEGIN SCROLL`, margens e espaçamento | Organize a tela em layouts verticais ou horizontais. |
| `SAY`, `GET`, `BUTTON` | `TEXTVIEW`, `GET`, `EDITBOX`, `BUTTON` | Use `GET oCampo VAR xValor` para vincular variáveis e aplicar `PICTURE`, `WHEN`, `VALID` e `:Refresh()`. O `EDITBOX` continua disponível para leitura e gravação por métodos. |
| `CHECKBOX`, `RADIOGROUP`, `COMBOBOX` | Os mesmos tipos de controle, mais `SWITCH` | `GET CHECKBOX`, `GET COMBOBOX` e `GET RADIOGROUP` vinculam variáveis e aceitam `WHEN`, `VALID` e `:Refresh()`. O valor de combo e radiogrupo é o índice a partir de 1. |
| `TAB` | `BEGIN TABS` com um layout por página | A seleção da aba usa índice a partir de 1. |
| `BROWSE` para DBF e array | `BROWSE DBF`, `BROWSE ARRAY` | Suporta cabeçalho, rodapé, rolagem horizontal e ações por toque. Uma API REST pode preencher o array. |
| `PROGRESSBAR`, `TRACKBAR`, `DATEPICKER` | `PROGRESSBAR`, `SLIDER`, `DATEPICKER`, `TIMEPICKER` | Data e hora usam diálogos nativos. No Harbour, os valores usam AAAA-MM-DD e HH:MM. |
| Imagem, WebView e menu | `IMAGEVIEW`, `WEBVIEW`, `MENU`, `MENUITEM` | Suporte básico de exibição e navegação. |
| Mensagens, temporizador e notificações | `hd_MsgInfo()`, `hd_MsgYesNo()`, `hd_MsgGet()`, `SET TIMER`, `INIT NOTIFICATION` | As funções de mensagem recebem um bloco de conclusão. |

## Lacunas em relação à HwGUI GTK4 e WinAPI

- **`OWNERBUTTON` e `TOOLBAR`** — botão com ícone e texto, estados de foco,
  pressionado e desabilitado, e barras de ações reutilizáveis.
- **Browse editável e `GRID`** — edição de células, redimensionamento
  interativo das colunas e seleção múltipla.
- **Controles de seleção e quantidade** — `LISTBOX`, `CHECKLIST`, `TREE` e
  `UPDOWN` com botões para aumentar e diminuir a quantidade.
- **Controles de organização visual** — calendário mensal persistente
  (`MONTHCALENDAR`), painéis, barra de status, `SPLITTER` e gráficos.
- **Recursos específicos da WinAPI** — `RICHEDIT`, `REBAR`, `PAGER` e
  `GET IPADDRESS` precisam de equivalentes Android conforme o uso.

Para telas comerciais, os próximos passos incluem adicionar botões com ícone
e oferecer ações por linha no Browse. A leitura pela câmera existe no SCI
Android como integração do aplicativo e pode servir de ponto de partida para
um controle reutilizável.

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
