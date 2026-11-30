# Indicadores de impacto: o que é contado, como e por quê

Texto de apoio para a natureza extensionista e a análise de impacto do edital
(seção 5 e checkpoint C3). Os números saem da aba **Indicadores** do painel do
professor; o cálculo está em
`mobile/eyelearn_core/lib/src/class_indicators.dart`.

## O que estes números são, e o que não são

Contam **participação e qualidade da gravação**. Não usam a pontuação do
modelo nem as características da leitura, e por isso não dizem nada sobre o
desempenho de uma criança: não são diagnóstico. **Só o professor os vê**; o
aplicativo do aluno não mostra nenhum.

São calculados no navegador do professor, com as sessões que já estão no
cofre. Nada novo é coletado, o formato da sessão não mudou e as sessões
antigas entram na conta.

## Os indicadores

| Indicador | Como é calculado |
|---|---|
| **Participação** | alunos com pelo menos uma sessão / alunos da turma |
| **Entregas** | por atividade: alunos com pelo menos uma sessão dela / alunos da turma |
| **No prazo** | por atividade: alunos que terminaram a leitura até o prazo / alunos que entregaram |
| **Captura boa** | sessões com 75% ou mais de amostras válidas e 10 Hz ou mais / todas as sessões |
| **Calibração aproximada** | sessões com erro de calibração acima de 3° / sessões que mediram o erro |
| **Quadros por segundo** | média da taxa de amostragem de todas as sessões |
| **Tempo de leitura** | por tarefa: média da última gravação boa de cada aluno |

### Participação

Cada aluno conta uma vez, por mais que leia, e vale qualquer sessão, mesmo de
captura ruim: a criança participou.

**Por que mede impacto.** Diz à *escola* se o projeto chegou às crianças, e não
só a algumas. Ao *professor*, quantas faltam. Quanto às *famílias*, o dever é
feito em casa, no celular do responsável: cada participante é uma família que
abriu o link e acompanhou a atividade.

### Entregas e prazo

O prazo é o da atividade, 23:59:59 do último dia no fuso do professor. A
entrega conta pelo **fim da leitura** (início mais duração), no relógio do
celular da criança: a sessão não guarda quando chegou ao professor, e quem leu
a tempo e ficou sem internet entregou no prazo. Quem repete a atividade conta
uma vez, e no prazo se alguma leitura estiver. Atividade apagada sai da conta.

**Por que mede impacto.** Ao *professor*, mostra se o dever cabe na rotina e se
o prazo de 3, 7 ou 14 dias é realista. À *escola*, se a atividade se sustenta
ao longo do tempo: a comparação entre a primeira e a última mostra se a
adesão se mantém. Das *famílias*, diz se o uso em casa é viável.

### Qualidade da captura

Os pisos são os de `Session.hasUsableQuality`, os mesmos que o painel já usa
para marcar a sessão. A calibração aproximada só é contada entre as sessões
que mediram o erro: as antigas não trazem a medida, e contá-las como boas
melhoraria o número sem motivo.

**Por que mede impacto.** Uma leitura só ajuda o *professor* se a gravação
prestar. Porcentagem baixa pede orientação às *famílias* (luz, posição do
celular), e não outra atividade. Para a *escola*, é um indício de se os
celulares que a comunidade já tem bastam, sem compra de equipamento.

### Tempo de leitura

Só gravações boas, e a mais recente de cada aluno, como na comparação da
turma: quem repete não pesa mais que os outros. As tarefas não se misturam.

**Por que mede impacto.** Ajuda o *professor* a dimensionar o dever e a dizer às
*famílias* quanto tempo ele toma. À *escola*, mostra que o tempo de tela
pedido é curto. **Não é meta**: ler mais rápido não é ler melhor, e a média
não serve para comparar crianças nem turmas.

## A exportação em CSV

"Exportar indicadores (CSV)" baixa um arquivo com uma linha por número:

| Coluna | Conteúdo |
|---|---|
| `grupo` | `turma`, `leitura`, `atividade` ou `aluno` |
| `codigo` | código da atividade ou do aluno; vazio nos demais |
| `tarefa` | `syllables`, `text` ou `pseudotext`, quando se aplica |
| `indicador` | o nome do número |
| `valor`, `total`, `percentual` | o número; total e percentual, quando há |

O separador é ponto e vírgula e o decimal é vírgula, como o Excel em português
espera. **Não há nome** de aluno, de turma ou de escola, nem no nome do
arquivo. O código é um pseudônimo, e não anonimização: o professor consegue
ligá-lo ao aluno no painel. Para publicar, bastam as linhas que não são do
grupo `aluno`, e turma muito pequena pede cuidado mesmo assim.

## Limitações

- O aplicativo não deixa começar atividade encerrada. Por isso quase toda
  entrega sai "no prazo"; o que separa as turmas é **quantos entregaram**, e os
  dois números devem ser lidos juntos.
- O horário é o do celular da criança; relógio errado desloca a entrega.
- Aluno apagado leva as sessões dele, e a turma passa a ser só a atual.
- Os números descrevem o uso. Não provam melhora na leitura, que pediria
  acompanhamento e grupo de comparação.
