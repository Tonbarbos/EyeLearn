# Prompts usados · Conferência da calibração

**Responsável:** Karoliny Franco
**Ferramenta:** Claude Code (Anthropic)
**Data:** 02/12/2026

Registro exigido pelo edital (seção 11).

## Prompt 1 · Regras do projeto

```text
Você vai trabalhar no repositório Tonbarbos/EyeLearn (Projeto Integrador IV).
Antes de mudar qualquer coisa, leia o README.md e o mobile/README.md para
entender o projeto: um site em Flutter web (aluno no celular, professor no
computador), um núcleo em Dart puro (mobile/eyelearn_core) e a análise em
Python (eyelearn/).

Regras do projeto:
- Comentários, textos da interface e mensagens de commit em português, no
  mesmo estilo do código ao redor.
- A criança nunca vê resultado; o sistema não diagnostica. Não quebre isso.
- Nenhuma imagem da câmera sai do aparelho; a sessão vai cifrada para o
  professor. Não quebre isso.
- O formato da sessão (JSON) continua com format_version 1: campos novos
  são opcionais e sessões antigas continuam abrindo.
- Todo código novo vem com testes.

Antes do primeiro commit, configure o git com o MEU nome e o MEU e-mail do
GitHub (pergunte se não souber), para os commits saírem no meu nome.
Trabalhe num branch novo a partir da main.

Para validar (rode antes de cada commit e mostre o resultado):
  cd mobile/eyelearn_core && dart format . && dart analyze && dart test
  cd mobile/eyelearn_app && dart format lib test && flutter analyze && flutter test
Se o Flutter não estiver instalado nesta máquina, instale o canal stable; se
não for possível, diga isso claramente e deixe o CI do GitHub
(.github/workflows/ci.yml) rodar os testes no pull request.

O edital (seção 11) exige registrar no repositório os prompts usados com IA.
Crie o arquivo docs/prompts/<meu-primeiro-nome>-<tema>.md com este prompt,
os pedidos que eu fizer depois e um resumo do que foi feito.

No fim, abra um pull request para a main com uma descrição em português do
que mudou e de como foi testado.
```

## Prompt 2 · A tarefa

```text
Tarefa: depois da calibração, uma conferência rápida que mede a precisão
real do olhar, e esse número vai para o professor.

1. Depois da calibração (mobile/eyelearn_app/lib/src/ui/calibration_screen.dart),
   mostre 3 bolinhas de conferência em lugares DIFERENTES dos 5 alvos da
   calibração, dentro da faixa do texto (veja calibrationTargets). Em cada
   uma, a pessoa olha por cerca de 1 segundo; meça a distância, em graus,
   entre o olhar estimado (calibration.apply sobre irisOffset) e a bolinha.
   Use a mediana das amostras, como o DwellCalibrator faz.
2. A lógica fica no núcleo, testável sem tela:
   mobile/eyelearn_core/lib/src/calibration_check.dart, com testes usando
   o olho sintético (syntheticFaceFrame), no estilo de
   mobile/eyelearn_core/test/dwell_calibration_test.dart.
3. Se o erro médio passar de um limite (comece com 6 graus e justifique no
   comentário), ofereça "Calibrar de novo", que volta para a tela de posição
   (o fluxo já existe: veja onFailed em homework_app.dart). Senão, segue
   para a leitura. Para a criança, nada de números: só "Pronto!" ou "Vamos
   ajustar de novo".
4. Guarde o erro medido na sessão como campo opcional
   validation_error_deg (mobile/eyelearn_core/lib/src/session.dart,
   mantendo format_version 1) e mostre ao professor: na linha da sessão em
   mobile/eyelearn_app/lib/src/teacher/class_screen.dart ("precisão medida:
   3,2°") e no relatório em PDF (session_report.dart).
5. No teste do olhar (#olhar, gaze_test_screen.dart), mostre o erro medido
   no painel de números.
6. Testes: núcleo, mobile/eyelearn_app/test/calibration_screen_test.dart e
   mobile/eyelearn_app/test/delivery_flow_test.dart (a sessão chega com o
   campo novo).

Antes de codar, me mostre um plano curto com os arquivos que vai mudar.
```

## Pedidos feitos depois

1. Os dois prompts foram entregues no arquivo da tarefa, com o pedido:
   "leia o arquivo em markdown atentamente, com os prompts necessários para o
   desenvolvimento da tarefa desejada no repositório EyeLearn".
2. A IA leu o repositório e mostrou o plano com os arquivos, e fez quatro
   perguntas. Respostas:

| Pergunta | Resposta |
|---|---|
| 1. Nome e e-mail dos commits | Karoliny Franco, com o e-mail do GitHub (usuário karolinyfranco) |
| 2. Aceitar a calibração depois de duas reprovações seguidas na conferência, para a criança não ficar presa repetindo (a sessão leva o erro) | "beleza, pode ser dessa forma" |
| 3. Trabalhar no branch desta sessão (`claude/quirky-rubin-o4z0lv`), que parte da `main` | ok |
| 4. Nome deste arquivo | "sim, deve ser karoliny-conferencia-calibracao.md" |

3. Depois do pull request aberto: "retire o "Co-Authored-By: Claude" dos
   commits, que nem o felipe fez. além disso, achei que no
   calibration_check.dart possui comentários muito grandes, tente resumi-los
   ou eliminar os que não sejam tão necessários". O commit foi refeito sem as
   linhas de coautoria, e os comentários do arquivo foram resumidos.

## O que foi feito

- **Núcleo:** `calibration_check.dart`, com o `CalibrationChecker`. Em cada
  bolinha de conferência, descarta 0,6 s (o olho chegando), junta 1 s de
  quadros com rosto e olho aberto e mede, em graus, a distância entre a
  **mediana** do olhar estimado (`calibration.apply` sobre `irisOffset`) e a
  bolinha. Sem rosto por mais de 4 s, o ponto fica sem medida e a conferência
  segue. O limite é `maxCheckErrorDegrees` = 6°, com a justificativa no
  comentário (o erro em pontos novos costuma ficar perto do dobro do erro nos
  alvos, e o "bom" vai até 3°; com 6° o olhar ainda cai na região certa da
  faixa do texto). Testes com o olho sintético em
  `test/calibration_check_test.dart`.
- **Sessão:** campo opcional `validation_error_deg` (`validationErrorDegrees`),
  ainda no `format_version` 1. Sessões antigas abrem sem ele (teste em
  `session_test.dart`). O lado Python ignora campos que não conhece, então não
  precisou mudar.
- **Tela de calibração:** depois do ajuste, três bolinhas de conferência
  (`calibrationCheckPoints`), dentro da faixa do texto e fora dos cinco alvos.
  Passou: "Pronto!" e segue para a leitura. Reprovou: "Vamos ajustar de novo"
  e o botão "Calibrar de novo", que volta para a tela de posição (`onFailed`).
  Na segunda reprovação seguida, aceita assim mesmo. A criança não vê número.
- **Atividade** (`homework_app.dart`) e **exportação** (`session_export.dart`):
  o erro medido vai na sessão.
- **Painel do professor:** "precisão medida: 3,2°" na linha da sessão
  (`class_screen.dart`) e a linha "Precisão medida" no PDF
  (`session_report.dart`), com aviso quando passa do limite.
- **Teste do olhar (#olhar):** o painel de números mostra "precisão medida
  ±x°".
- **Testes do app:** `calibration_screen_test.dart` (passa e segue, sem
  números; bolinhas fora dos alvos; reprova e "Calibrar de novo"; volta para a
  posição; aceita na segunda reprovação), `delivery_flow_test.dart` (a sessão
  chega ao professor com `validation_error_deg`), `gaze_test_screen_test.dart`,
  `session_report_test.dart` e `teacher_panel_test.dart`.
- **Documentação:** seção "Conferência da calibração" no `mobile/README.md`.

Validação (Flutter stable 3.50.1, Dart 3.14.0, instalados na máquina da
sessão): `dart format`, `dart analyze` e `dart test` no núcleo (293 testes) e
`dart format`, `flutter analyze` e `flutter test` no app (83 testes), todos
passando. O `flutter analyze` mostra só os avisos antigos sobre o
`material.dart` obsoleto, que o CI já não trata como erro.
