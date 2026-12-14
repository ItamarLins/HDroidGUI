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
| `CHECKBOX`, `RADIOGROUP`, `COMBOBOX` | Os mesmos tipos de controle, mais `SWITCH` | Combo, grupo de opções e interruptor têm `ON CHANGE`. A vinculação dos controles de seleção ainda requer código do aplicativo. |
| `TAB` | `BEGIN TABS` com um layout por página | A seleção da aba usa índice a partir de 1. |
| `BROWSE` para DBF e array | `BROWSE DBF`, `BROWSE ARRAY` | Suporta cabeçalho, rodapé, rolagem horizontal e ações por toque. Uma API REST pode preencher o array. |
| `PROGRESSBAR`, `TRACKBAR`, `DATEPICKER` | `PROGRESSBAR`, `SLIDER`, `DATEPICKER`, `TIMEPICKER` | Data e hora usam diálogos nativos. No Harbour, os valores usam AAAA-MM-DD e HH:MM. |
| Imagem, WebView e menu | `IMAGEVIEW`, `WEBVIEW`, `MENU`, `MENUITEM` | Suporte básico de exibição e navegação. |
| Mensagens, temporizador e notificações | `hd_MsgInfo()`, `hd_MsgYesNo()`, `hd_MsgGet()`, `SET TIMER`, `INIT NOTIFICATION` | As funções de mensagem recebem um bloco de conclusão. |

## Lacunas em relação à HwGUI GTK4 e WinAPI

- **Formulários `GET`** — o campo de texto editável já tem vinculação e
  validação. Ainda faltam comandos vinculados específicos para
  `GET CHECKBOX`, `GET COMBOBOX` e `GET RADIOGROUP`.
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

Para telas comerciais, os próximos passos podem ser vincular os controles
de seleção, adicionar botões com ícone e oferecer ações por linha no Browse. A leitura pela
câmera existe no SCI Android como integração do aplicativo e pode servir
de ponto de partida para um controle reutilizável.

## Fontes e exemplos

- [Comandos do HDroidGUI](../src/include/hdroidgui.ch)
- [Comandos dos controles adicionais](../src/include/hdcontrols.ch)
- [Browse com DBF local](../demo/src/dbf/harbour/browse_dbf.prg)
- [Browse com API HTTPS](../demo/src/rest/harbour/browse_rest.prg)
- [Login e estoque do SCI Android](../demo/src/sci/harbour/main.prg)
