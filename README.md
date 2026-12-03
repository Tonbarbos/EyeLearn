# EyeLearn

Classificação de padrões de leitura a partir de rastreamento ocular por câmera comum.

Projeto acadêmico do curso de Ciência da Computação do Centro Universitário Espírito-Santense, desenvolvido para a disciplina de Projeto Integrador IV

> **Este sistema não faz diagnóstico.** Ele descreve o padrão de leitura observado e sugere adaptações pedagógicas ao professor. Qualquer avaliação clínica é responsabilidade de profissional habilitado.

## Como usar

Não precisa instalar nada: o EyeLearn é um site.

| Quem | Onde |
|---|---|
| **Professor** | **https://tonbarbos.github.io/EyeLearn/#professor**, no computador |
| **Aluno** | pelo link da turma que o professor manda, no celular (iPhone ou Android) |
| **Testar a câmera e o olhar** | **https://tonbarbos.github.io/EyeLearn/#olhar** |

A atividade é **dever de casa** (celular não entra na escola):

1. O professor abre o painel, cria a turma, a atividade e os alunos, e copia
   o **link da turma** para o grupo das famílias.
2. Em casa, a criança abre o link no celular, toca no próprio nome, digita o
   PIN, arruma a posição (o aplicativo diz o que corrigir: distância, celular
   em pé na altura do rosto, cabeça reta, luz, brilho nos óculos -- sem
   mostrar a câmera), olha para as bolinhas da calibração (cada uma só anda
   quando o olho vai até ela) e lê. A leitura
   começa sozinha; se a criança sair da posição da calibração, aparece um
   aviso, e o painel mostra quanto tempo ela ficou fora.
3. O celular mede o percurso do olhar (fixações, sacadas, regressões) e
   **envia a sessão sozinho ao professor**, cifrada para ele.
4. O professor abre a turma no painel: as sessões chegam sozinhas, e cada
   criança aparece comparada com a turma ou com a base ETDD70, com o mapa de
   onde o olhar ficou e um time-lapse da bolinha do olhar andando pela tela,
   sobre o próprio texto da tarefa
   (que dá para baixar em GIF). O time-lapse mostra também quando o olhar saiu
   do celular (bolinha vermelha na borda, apontando para onde foi) e quando o
   rosto saiu da câmera. Na aba Sessões, "Relatório (PDF)" gera o relatório
   de uma sessão, e "Relatório da turma (PDF)", o de todos os alunos (a
   gravação mais recente de cada um em cada tarefa), sem o time-lapse.

A criança não vê resultado nenhum: o aplicativo diz que ela terminou, e é tudo.

No primeiro acesso o navegador baixa cerca de 35 MB (o aplicativo, o MediaPipe
e o modelo do rosto), que ficam em cache: vale abrir o link no Wi-Fi. A câmera
funciona melhor com boa luz de frente para o rosto e o celular apoiado. Em
`#olhar` aparecem, ao vivo, os números da posição (tamanho do olho em pixels,
ângulos da cabeça, luz, brilho, inclinação do celular); os limites ficam em
`PositionLimits` (`mobile/eyelearn_core/lib/src/posture.dart`) e são
estimativas, a ajustar em aparelhos reais.

O passo a passo do painel está em [Painel do professor](#painel-do-professor).
O resto deste documento é para quem quer entender ou mexer no código.

## Bases de dados

Não coletamos dados de crianças. O treino e a avaliação usam apenas bases públicas já anonimizadas.

| Base | Conteúdo | Acesso |
|---|---|---|
| [ETDD70](https://doi.org/10.5281/zenodo.13332134) | 70 estudantes de 9–10 anos (35 com dislexia), 3 tarefas de leitura | Zenodo, aberta para pesquisa |

É a única base de treino e avaliação. Resultado principal, com validação
cruzada por participante:

| | Acurácia | AUC |
|---|---|---|
| Texto com sentido, sinal do rastreador de bancada | 85,1% | 0,95 |
| Mesmo texto, degradado a 30 Hz com 2° de erro (o do aplicativo) | 77,7% | 0,86 |

Mesmo no melhor caso, numa escola com 10% de prevalência, de cada 10 crianças
apontadas só 4 teriam dislexia -- por isso o sistema não diagnostica. Tabelas,
curva de degradação e discussão em
[`relatorio/BASES-DE-DADOS.md`](relatorio/BASES-DE-DADOS.md) e
[`relatorio/resultados/`](relatorio/resultados/). Para reproduzir:

```bash
python scripts/run_etdd70.py --etdd70 PASTA_DO_DATA_ZIP --labels dyslexia_class_label.csv
```

## Onde cada parte roda

| Parte | Plataforma | Tecnologia |
|---|---|---|
| Atividade do aluno | navegador do celular (iPhone e Android); app Android opcional | Flutter + MediaPipe, tudo no aparelho |
| Painel do professor | navegador do computador, no mesmo site | Flutter web; dados cifrados no próprio navegador |
| Treino e experimentos | computador | Python, scikit-learn |

O site é publicado no GitHub Pages por `.github/workflows/pages.yml`, a cada
envio à `main`. É estático: a turma vai dentro do link, e a sessão vai do
celular ao painel por uma caixa de entrega no Supabase, cifrada para o
professor (ver [Envio automático](#envio-automático-a-caixa-de-entrega-supabase)).

## Estrutura

```
eyelearn/
  trace.py                     percurso do olhar: tempo em segundos, coordenadas em graus
  signal/preprocess.py         descarte de piscadas, conversão de unidades, suavização
  signal/events.py             detecção de fixações e sacadas (I-VT e I-DT)
  features/reading.py          características de leitura
  degradation/degrade.py       subamostragem e ruído espacial
  data/etdd70.py               leitura da base
  models/validation.py         validação cruzada com separação por sujeito
  models/train.py              modelos e métricas
  pipeline.py                  do sinal bruto à matriz de características
  experiments/                 curva de degradação
  export/                      modelo portátil e vetores de ouro para o celular
  session.py                   importa as sessões do celular, compara a turma
  storage/                     banco SQLite do painel: professores, turmas, alunos, sessões
  panel/                       versão anterior do painel, para computador (PyQt6)
  synthetic.py                 percursos sintéticos com estrutura conhecida
tests/                         suíte de testes
scripts/                       geração dos ativos embarcados
mobile/
  eyelearn_core/               núcleo em Dart puro, testável sem Flutter
  eyelearn_app/                aplicativo Flutter: atividade do aluno e painel do professor
relatorio/                     relatório do Projeto Integrador IV
```

O aplicativo tem documentação própria em [`mobile/README.md`](mobile/README.md).

## Para desenvolver: rodar o código

Só é preciso para treinar os modelos, rodar os experimentos ou mexer no
aplicativo. Para usar o EyeLearn, veja [Como usar](#como-usar).


```bash
python -m pip install -e ".[test]"
python -m pytest
```

A base não vem no repositório. Baixe o ETDD70 do Zenodo, extraia e aponte o
caminho:

```python
from eyelearn.data.etdd70 import load_etdd70
from eyelearn.experiments.degradation_curve import run_degradation_curve

dataset = load_etdd70("caminho/para/data", labels="caminho/para/dyslexia_class_label.csv")
curva = run_degradation_curve(dataset.filter_by_quality().traces)
print(curva)
```

A geometria do aparato do ETDD70 está em `ETDD70_GEOMETRY`; a largura física
da tela não é publicada pelos autores e é uma suposição documentada no
próprio módulo.

## Testes

A suíte não depende do ETDD70 — a base não é redistribuível e a integração
contínua não faz download. No lugar dela, `eyelearn/synthetic.py` gera
percursos cuja quantidade de fixações, sacadas e regressões é conhecida por
construção, o que dá ao detector de eventos o oráculo que o dado real não
oferece.

| Arquivo | O que verifica |
|---|---|
| `test_preprocess.py` | descarte de amostras, suavização, velocidade |
| `test_events.py` | I-VT e I-DT contra o gabarito sintético |
| `test_features.py` | aritmética das características |
| `test_degradation.py` | subamostragem e ruído |
| `test_data.py` | contrato de leitura da base |
| `test_validation.py` | separação por sujeito, e a inflação que o vazamento causa |
| `test_models.py` | métricas, matriz de confusão, valor preditivo positivo |
| `test_properties.py` | invariantes sob entrada arbitrária (Hypothesis) |
| `test_metamorphic.py` | relações entre entrada e saída transformadas |
| `test_experiment.py` | estrutura e aritmética da curva de degradação |
| `test_export.py` | o modelo portátil reproduz o scikit-learn |
| `test_session.py` | importação das sessões e comparação intraturma |
| `test_panel.py` | gráfico do painel, e que ele descreve sem diagnosticar |
| `test_storage.py` | banco: senha e PIN, bloqueio, migrações, isolamento entre professores, exclusão |
| `test_panel_accounts.py` | telas de login e de cadastro (precisa de PyQt6) |

```bash
python -m pytest --cov --cov-report=term-missing   # cobertura
mutmut run && mutmut results                       # escore de mutação
```

O núcleo do aplicativo tem suíte própria, em Dart puro, que inclui o **teste
diferencial** contra o Python: o pipeline existe nas duas linguagens, e a
divergência entre elas não apareceria como erro, apenas como predição
diferente.

```bash
cd mobile/eyelearn_core && dart test
python scripts/build_mobile_assets.py --check      # ativos em dia
```

## Painel do professor

Abra **https://tonbarbos.github.io/EyeLearn/#professor** no computador. Na
primeira vez, o painel pede seu nome e uma senha. Depois, numa tela só:

1. **Nova turma**: só o nome.
2. **Atividade**: um toque na leitura (sílabas, texto ou palavras
   inventadas). Abre hoje; o prazo é de 3, 7 ou 14 dias.
3. **Alunos**: digite o nome e Enter. Cada aluno recebe um **PIN sorteado**,
   que aparece na lista; "Sortear outro PIN" troca o de um aluno, e
   "Cartões de PIN (PDF)" gera um cartão recortável por aluno (nome, PIN e
   link da turma) para entregar às famílias. Mudar o PIN muda o link da
   turma: copie o link de novo. Para testar sem anotar PINs, ligue o **Modo de
   teste** da turma (PIN **1234** para todos); ele vem desligado em turma
   nova.
4. **Link**: já aparece pronto; "Copiar o link" e mandar no grupo das
   famílias. Quem abre o link entra direto na turma; a criança escolhe o nome
   e digita o PIN. Se a turma mudar depois de copiado (aluno ou atividade
   novos), o painel avisa para copiar e mandar de novo.
5. **As sessões chegam sozinhas**: quando a criança termina, o aparelho
   envia a sessão à caixa de entrega da turma, e o painel busca ao abrir a
   turma (ou em **Sessões > Buscar entregas**). Sem internet na hora, o
   aparelho guarda e envia na próxima vez que o aplicativo abrir. Arquivos
   `.json` mandados à mão ainda podem ser importados.
6. Em **Leitura da turma**, cada criança aparece comparada **com a turma**
   (a partir de três gravações) ou **com a base ETDD70** (desde a primeira),
   por característica, com as sugestões de adaptação. Junto vai o **mapa do
   olhar**: a tela do celular com as linhas do texto e onde o olhar ficou,
   numa grade grossa de 12 x 16 (só tempo por região, sem o percurso). Também
   por `scripts/compare_session.py`.

**Onde ficam os dados.** Não há servidor nem conta online. Tudo do professor
fica num *cofre*: um arquivo cifrado com a senha dele (AES-256-GCM, chave
PBKDF2-SHA256 com 200 mil iterações, calculada pelo WebCrypto do navegador),
guardado no armazenamento do site, no próprio navegador
(`lib/src/teacher/`, `mobile/eyelearn_core/lib/src/teacher_vault.dart`).
Duas consequências que o painel explica antes de criar o cofre:

- **Não há como recuperar a senha.** Ninguém além do professor a conhece.
- **O navegador pode apagar os dados do site** (limpeza de histórico, outro
  computador). Por isso o painel pede a **cópia de segurança**: o mesmo cofre
  cifrado, num arquivo, para guardar fora do computador. Ela abre em
  qualquer navegador, com a mesma senha, por "Restaurar uma cópia de
  segurança". O painel lembra quando a cópia está velha.

**O link leva a turma dentro dele**, depois do `#` (`#p=<turma>`) -- parte
do endereço que o navegador não envia ao servidor. O site que serve o
aplicativo (GitHub Pages) nunca vê nome de aluno. O pacote é compacto (texto
com separadores, PIN numa etiqueta de 4 bytes; ver `Roster.fromCompact`):
cerca de 210 caracteres para 3 alunos e 1.100 para 30, contra 800 e 4.200 do
formato cifrado anterior.

O link **não é cifrado, de propósito**: para quem o abre entrar sem digitar
código, a chave teria de ir no próprio link, e aí a cifra não protegeria
nada. Quem tiver o link -- inclusive um encaminhado para fora do grupo -- vê
os nomes de exibição ("Ana S."), e um link enviado **não pode ser
desativado**: ele leva a turma inteira e não consulta servidor nenhum. Nome
completo, data de nascimento e sessões nunca vão no link. Links antigos,
cifrados (`#t=`), continuam abrindo com o código.

**Antes de usar com alunos de verdade**, deixe o **Modo de teste** da turma
desligado (é o padrão de turma nova): com todos os PINs iguais a 1234
(`debugStudentPin` em `teacher_vault.dart`), uma criança entra no nome da
colega. Cofres criados antes dessa opção abrem com o modo de teste **ligado**,
para o PIN de quem já usa não mudar; desligue o modo na turma para sortear os
PINs. O PIN fica em claro só dentro do cofre cifrado do professor (e na cópia
de segurança), para o painel mostrá-lo e imprimir os cartões; no link vai
apenas a etiqueta do PIN, nunca o PIN.

O painel é a porta em Dart do painel Python. Os testes conferem os dois lados
contra os mesmos arquivos: o link gerado no navegador sai igual, byte a byte,
ao que o Python gera com o mesmo sal e nonce, e a comparação com a turma dá os
mesmos escores (`mobile/eyelearn_core/test/teacher_vault_test.dart`,
`class_comparison_test.dart`).

### Versão anterior: painel para computador (PyQt6)

O primeiro painel, em PyQt6 com banco SQLite, continua no repositório
(`eyelearn/panel`, `eyelearn/storage`). Faz o mesmo que o painel web, mas
precisa de Python instalado no computador da escola, e foi isso que o painel
web resolveu. As regras (PIN, códigos, formato do link, comparação) são as
mesmas nos dois.

```bash
pip install -e ".[panel]"
python -m eyelearn.panel
```

O banco é um arquivo SQLite na pasta de dados do usuário
(`%APPDATA%\EyeLearn\eyelearn.db` no Windows, `~/.local/share/eyelearn/` no
Linux); `--db ARQUIVO` usa outro.

Para experimentar com uma turma fictícia já cadastrada (login `demo`, senha
`demonstracao`):

```bash
python scripts/make_demo_class.py --out /tmp/turma --db /tmp/demo.db
python -m eyelearn.panel --db /tmp/demo.db
python -m eyelearn.panel /tmp/turma          # ou só as sessões, sem banco nem login
```

### Banco de dados da versão anterior

O esquema (`eyelearn/storage/schema.py`) parte do banco do projeto anterior,
EyeLearn-Apollo, que usava MySQL com as tabelas `Alunos`, `Sessoes` e
`Diagnosticos`. O que mudou e por quê:

| Antes (MySQL) | Agora (SQLite) | Motivo |
|---|---|---|
| servidor MySQL, senha no código | um arquivo, sem servidor | nada trafega pela rede; nada a configurar na escola |
| sem login: o aluno escolhia o nome numa lista, o professor entrava direto | professor com usuário e senha; aluno com link e código da turma, nome e PIN | um professor não vê os alunos de outro; uma criança não grava sessão no nome da colega |
| tabela `Diagnosticos` ("Possível TDAH", "Possível Dislexia") | não existe | o sistema não diagnostica, e o banco não tem onde gravar rótulo |
| `genero` | não existe | nenhuma parte do pipeline usa (LGPD, art. 6º, III) |
| escola, série e turma repetidas em cada aluno | tabela `turmas` | "5A" e "5º A" viravam duas turmas |
| pontuação, erros, caminho do mapa de calor | JSON da sessão, como veio do celular | as medidas agora são as do percurso do olhar |

Senha e PIN são gravados como hash com sal (scrypt e PBKDF2-SHA256); depois de
cinco erros seguidos, o login fica bloqueado por um minuto, e o bloqueio dobra a
cada repetição. O PIN de quatro dígitos tem dez mil combinações e não resiste a
quem tiver o arquivo do banco: quem o protege é o bloqueio na tela, e o arquivo
ficar no computador do professor.

### O que o painel mostra, e o que ele recusa mostrar

- **Escore z por característica**, não a pontuação do modelo. A comparação é
  contra a turma da criança, não contra um modelo clínico: o modelo foi
  treinado numa base tcheca, e "lê mais devagar que a maioria dos colegas" é
  acionável pelo professor enquanto "pontuação 0,62" não é.
- **Sugestões de adaptação pedagógica**, nunca um rótulo de condição. Não há no
  painel nenhuma tela, campo ou frase que atribua diagnóstico, e
  `tests/test_panel.py` trata isso como requisito verificável.
- **Gravações de qualidade ruim aparecem marcadas**, não escondidas. Uma sessão
  que some sem explicação levaria o professor a repetir a atividade sem saber
  por quê.
- **Âmbar e violeta no gráfico, não verde e vermelho.** Estar acima da média em
  duração de fixação é uma observação, não um defeito; o semáforo diria o
  contrário. O par passa nos critérios de contraste e de separação para
  daltonismo (ΔE 33 em protanopia), e quem sai da faixa da turma ganha contorno
  — destaque que sobrevive à impressão em preto.

## Tecnologias

**Treino e experimentos**

- **Python 3.11**, **NumPy**, **Pandas**, **Scikit-learn**
- **Pytest**, **Hypothesis**, **Mutmut** — testes

**Aplicativo do aluno (navegador do celular)**

- **Flutter** e **Dart** — interface e núcleo de processamento, compilados para web
- **MediaPipe Face Landmarker** (Apache 2.0) — pontos do rosto e centro da íris, no aparelho, em WebAssembly
- **AES-256-GCM** (pointycastle no Dart, cryptography no Python) — a turma cifrada no link
- Inferência local a partir de um artefato JSON exportado do scikit-learn, sem
  TensorFlow Lite e sem dependência nativa de aprendizado de máquina

**Painel do professor (navegador do computador)**

- **Flutter** e **Dart**, compilados para web, no mesmo site do aplicativo do aluno
- **WebCrypto** (PBKDF2) e **AES-256-GCM** — o cofre do professor, cifrado com a senha dele
- Versão anterior: **PyQt6** e **Matplotlib** (`eyelearn/panel`)

### Envio automático: a caixa de entrega (Supabase)

A sessão vai do celular ao painel por uma tabela no Supabase
(`supabase/entregas.sql`), **cifrada para o professor**: o painel tem um par
de chaves P-256 no cofre, a pública vai no link da turma, e o aparelho cifra
cada sessão com ECDH + AES-256-GCM (`mobile/eyelearn_core/lib/src/delivery.dart`).
A tabela guarda só a turma (o identificador público), a hora e o bloco
cifrado; nem o Supabase nem quem tiver a chave pública do projeto lê o
conteúdo.

Para ligar (uma vez):

1. Crie uma conta em https://supabase.com e um projeto (plano gratuito).
2. No projeto, **SQL Editor > New query**: cole `supabase/entregas.sql` e
   clique em **Run**.
3. Copie a **URL do projeto** (`https://<id>.supabase.co`; botão
   **Connect** no topo do projeto, ou **Settings > Data API**) e a **chave
   publicável** (**Settings > API Keys > Publishable key**, `sb_publishable_...`;
   em projeto antigo, a chave **anon** da aba *Legacy*). Nunca a secreta.
4. No GitHub, em **Settings > Secrets and variables > Actions > Variables**,
   crie as variáveis `SUPABASE_URL` e `SUPABASE_ANON_KEY` com esses valores.
5. Publique de novo (qualquer PR aprovado na `main`, ou **Actions >
   publicar aplicativo web > Run workflow**).

Sem as variáveis, o site sai sem envio automático, e a sessão vai por arquivo
como antes. Links gerados antes do envio automático não têm a chave do
professor: gere o link de novo no painel.

## Privacidade

Os quadros da câmera são processados na memória do próprio aparelho e descartados logo após a extração das coordenadas do olhar. Nenhuma imagem de rosto é gravada ou enviada pela rede. No navegador, o MediaPipe roda no aparelho (WebAssembly) e é servido pelo próprio site, sem CDN de terceiros; o site entrega só o aplicativo e não recebe nada de volta. A sessão sai do aparelho como arquivo, por ação de um adulto.

A sessão não carrega nome de criança, apenas um código pseudônimo. Também não carrega o percurso bruto do olhar: só as características agregadas, que é o que o painel precisa.

O nome completo e a data de nascimento ficam só no cofre do professor, no navegador dele, cifrados com a senha que só ele conhece. O link da turma leva, cifrados, o primeiro nome com a inicial do sobrenome ("Ana S."), o código e o PIN em forma de hash -- é o mínimo para a criança se reconhecer na tela. Quem tem o link e o código (as famílias do grupo) consegue ver esses nomes de exibição, como já vê no grupo da turma. Apagar um aluno no painel apaga junto todas as sessões dele (LGPD, art. 18, VI).

Imagem facial é dado biométrico e, portanto, dado pessoal sensível segundo a [Lei Geral de Proteção de Dados](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm).

## Equipe

Ana Luiza Menelli Taylor · Danton Barbosa Torres Amorim · Felipe Valério Rocha · Karoliny Vicente Franco

Orientação: prof. Howard Cruz Roatti


GPL-3.0
