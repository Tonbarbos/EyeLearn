# Prompts usados · Indicadores de impacto

**Responsável:** Felipe Valério Rocha
**Ferramenta:** Claude Code (Anthropic)
**Data:** 30/11/2026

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
Tarefa: criar uma aba "Indicadores" no painel do professor, com os números
de participação e qualidade da turma, e uma exportação em CSV.

1. Crie no núcleo (mobile/eyelearn_core/lib/src/class_indicators.dart,
   exportado em lib/eyelearn_core.dart) uma função pura que recebe a turma
   (alunos, atividades com prazo, sessões) e devolve:
   - participação: alunos com pelo menos uma sessão / total de alunos;
   - entregas por atividade: quantos alunos entregaram, e quantos dentro do
     prazo (o prazo está em VaultActivity, em teacher_vault.dart);
   - qualidade: % de sessões com captura boa (Session.hasUsableQuality), %
     com calibração aproximada (Session.approximateCalibration) e média de
     quadros por segundo;
   - leitura: tempo médio de leitura por tarefa.
   Teste em mobile/eyelearn_core/test/class_indicators_test.dart.
2. No app, crie mobile/eyelearn_app/lib/src/teacher/indicators_view.dart
   com a aba, em cartões grandes e frases simples ("18 de 25 alunos já
   leram"), funcionando bem na largura de celular (390 px). Ligue a aba em
   mobile/eyelearn_app/lib/src/teacher/class_screen.dart, junto de
   "Turma", "Leitura da turma" e "Sessões".
3. Botão "Exportar indicadores (CSV)" que baixa um CSV só com números e
   códigos de aluno, SEM nomes (use TeacherPlatform.saveBytes ou saveFile).
4. Escreva relatorio/INDICADORES.md explicando cada indicador, como é
   calculado e por que ele mede impacto na comunidade (escola, professor,
   famílias), no tom do relatorio/BASES-DE-DADOS.md.
5. Inclua um teste de widget em mobile/eyelearn_app/test/teacher_panel_test.dart
   que abre a aba e confere os números de uma turma de exemplo.

Não mostre nada disso para a criança. Antes de codar, me mostre um plano
curto com os arquivos que vai mudar.
```

## Pedidos feitos depois

1. Os dois prompts foram entregues no arquivo da tarefa, com o pedido:
   "siga o tutorial e nao use co auditoria em commits, devem ser no meu nome.
   confirme duvidas antes de comcear".
2. A IA leu o repositório, mostrou o plano com os arquivos e fez dez
   perguntas, cada uma com um padrão proposto. Respostas:

| Pergunta | Resposta |
|---|---|
| 1. Baixar o Flutter stable 3.50.1 | ok |
| 2. Pasta do clone | ok |
| 3. E-mail dos commits | usar o meu Gmail (a proposta era o endereço noreply do GitHub) |
| 4. Commits só no meu nome, uso de IA registrado aqui | ok |
| 5. Branch `felipe-indicadores` e pull request | ok |
| 6. "No prazo" pelo fim da leitura | ok |
| 7. Quem repete conta uma vez | ok |
| 8. Sessão sem medida de calibração fora do percentual | ok |
| 9. Tempo: última gravação boa de cada aluno | ok |
| 10. CSV com `;`, vírgula decimal e sem nomes | ok |

3. A IA perguntou se podia ajustar o `flutter analyze` do CI. Resposta, com os
   arquivos das tarefas 1 e 3 em anexo: "contanto que nao interfira nas tarefas
   acima, pode".

4. A IA perguntou se corrigia também as datas fixas dos testes Python, que
   paravam o CI. Resposta: "Sim, corrigir".

## O que foi feito

- **Núcleo:** `class_indicators.dart`, função pura com participação, entregas,
  qualidade, tempo de leitura e CSV, e os testes.
- **Painel do professor:** aba "Indicadores" (`indicators_view.dart`), ligada em
  `class_screen.dart`, com a exportação.
- **Testes de widget:** os números de uma turma de exemplo, o CSV sem nomes, a
  largura de celular (390 px) e a turma sem sessões.
- **Documentação:** `relatorio/INDICADORES.md`.

As telas do aluno e o formato da sessão (versão 1) não mudaram.

Achado no caminho: o CI da `main` já falhava na conferência de formatação, em
`dwell_calibration_test.dart`. O `dart format .` pedido no prompt corrigiu o
arquivo, sem mudar o teste.

- **CI:** `flutter analyze --no-fatal-infos` em `ci.yml`. O Flutter 3.50.1 marcou
  o `material.dart` como obsoleto e parava todo pull request; erros e alertas
  continuam parando. As tarefas 1 e 3 não mexem nesse arquivo.
- **Testes Python:** três testes de `test_storage.py` e `test_panel_accounts.py`
  dependiam de 20/10/2026 ainda não ter passado há mais de 14 dias. Dois
  falhavam, e o do tamanho do link passava sem atividade nenhuma nele. Só os
  testes mudaram.
