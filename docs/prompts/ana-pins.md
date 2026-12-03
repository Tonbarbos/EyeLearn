# Registro de prompts · PINs de verdade (Ana)

**Tarefa:** Tarefa 1 · PINs de verdade (sair do modo de teste), do Projeto
Integrador IV (EyeLearn).
**Ferramenta de IA:** Claude (conversa no claude.ai, sem acesso ao Claude
Code), com leitura do repositório `Tonbarbos/EyeLearn`.

## Prompts

1. Os dois prompts do arquivo `tarefa-1-pins-de-verdade.md` (regras do projeto
   e a tarefa: modo de teste por turma, PIN sorteado visível, botão "Sortear
   outro PIN", cartões de PIN em PDF, aviso de que o link muda, README e
   testes).
2. Pedido adicional: como eu ainda estou aprendendo Git e GitHub, explicar o
   passo a passo do commit e entregar o código da tarefa.

## Resumo do que foi feito

- `teacher_vault.dart`: `VaultClass.testMode` (desligado em turma nova; cofre
  antigo sem o campo abre ligado), `VaultStudent.pin` (PIN em claro, só dentro
  do cofre cifrado), `pinOf`, `setTestMode`; `addStudent` sorteia o PIN, ou usa
  1234 se a turma está em modo de teste; `resetPin` guarda o novo PIN.
- `class_screen.dart` (passo "Alunos"): chave do modo de teste, PIN visível
  por aluno, botão "Sortear outro PIN", botão "Cartões de PIN (PDF)" e aviso
  para copiar o link de novo.
- `pin_cards.dart` (novo): PDF com um cartão recortável por aluno.
- README (passo "Alunos" e "Antes de usar com alunos de verdade") e testes
  (`teacher_vault_test.dart`, `teacher_panel_test.dart`,
  `student_login_test.dart`, `pin_cards_test.dart`).
