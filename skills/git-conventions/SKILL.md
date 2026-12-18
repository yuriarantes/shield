---
name: git-conventions
description: >
  Convenções git: Conventional Commits, mensagem via HEREDOC, Co-Authored-By,
  limites de linha, staging seletivo (nunca git add -A), proibição de
  --no-verify e force push em main, branches e PRs. Use antes de qualquer
  commit, criação de branch, push ou abertura de PR.
---

# Git Conventions — JSM

## 1. Regra de ouro: nunca commite sem autorização

Só commite quando o usuário pedir explicitamente ("commita", "faz o commit").
Se ele não pediu, mostre a mensagem planejada e pare. Um pedido explícito de
commit já é a autorização: não pergunte de novo.

---

## 2. Conventional Commits — formato obrigatório

```
<tipo>(<escopo opcional>): <resumo imperativo em até 72 caracteres>

<corpo opcional — explique o PORQUÊ, não o quê. Linhas de até 100 caracteres.>
- bullet para mudança 1
- bullet para mudança 2

Co-Authored-By: Claude <Modelo> <noreply@anthropic.com>
```

### Tipos válidos

| Tipo | Quando usar |
|------|-------------|
| `feat` | Nova funcionalidade |
| `fix` | Correção de bug |
| `refactor` | Refatoração sem mudança de comportamento |
| `chore` | Build, deps, tooling, configuração |
| `docs` | Documentação apenas |
| `test` | Adição ou correção de testes |
| `perf` | Melhoria de performance |
| `ci` | Mudanças em CI/CD |

### Breaking change: sufixo `!`

```
feat!: remove legacy authentication endpoint
```

### Regras do subject line

- Modo imperativo: "add", "fix", "remove" — não "added", "fixed", "removed"
- Máximo 72 caracteres
- Sem ponto final
- Escopo opcional mas recomendado: `feat(dispatch): add WhatsApp support`

### Regras do body

- Apenas quando o porquê é não-óbvio
- Linhas de até 100 caracteres — commitlint rejeita linhas mais longas
- Use bullets para múltiplas mudanças; quebre bullets longos em linhas menores

### `Co-Authored-By` obrigatório

Sempre inclua o trailer ao final, com o nome do modelo que está rodando
(ex.: `Claude Opus 5.5`, `Claude Sonnet 5.5`). Não copie um nome de modelo
fixo de exemplos antigos.

```
Co-Authored-By: Claude <Modelo> <noreply@anthropic.com>
```

### Uso de HEREDOC para evitar problemas de escaping

```bash
git commit -m "$(cat <<'EOF'
feat(payment): add bulk payment processing with outbox events

- implement PaymentManager.bulk_create_with_events
- ensure Published objects are created within the same transaction

Co-Authored-By: Claude <Modelo> <noreply@anthropic.com>
EOF
)"
```

---

## 3. Branches: convenções de nomenclatura

Nunca commite diretamente em `main` ou `master` — crie uma branch antes.

```bash
git checkout -b feat/migrate-employee-invite-sms
git checkout -b fix/n-plus-one-campaign-queryset
git checkout -b refactor/extract-payment-service
git checkout -b docs/update-stomp-flow-diagram
```

| Prefixo | Quando usar |
|---------|-------------|
| `feat/` | Nova funcionalidade |
| `fix/` | Correção de bug |
| `refactor/` | Refatoração |
| `docs/` | Documentação |
| `chore/` | Manutenção, deps |

---

## 4. Staging: sempre explícito, nunca glob

```bash
# ✅ correto — arquivos nomeados explicitamente
git add apps/payment/models.py apps/payment/managers.py tests/integration/payment/test_bulk.py

# ❌ proibido — risco de commitar .env, secrets, arquivos não relacionados
git add -A
git add .
```

Nunca adicione:
- `.env`, `.env.*` — secrets (exceto `.env.example`, que vai sem valores reais)
- Artefatos de build: `*.pyc`, `__pycache__/` (Python); `node_modules/`, `.next/`,
  `.open-next/`, `.wrangler/`, `supabase/.temp/` (Next.js/Supabase)
- Arquivos de credenciais ou config sensível

---

## 5. Regras de segurança — não-negociáveis

| Regra | Motivo |
|-------|--------|
| Nunca `git push --force` em main/master | Destrói histórico compartilhado |
| Nunca `--no-verify` | Bypassa hooks — corrija o erro do hook, não o ignore |
| Nunca `git commit --amend` em commits publicados | Reescreve histórico que outros já puxaram |
| Nunca push sem pedido explícito do usuário | Push é visível para o time e irreversível sem force |
| Nunca abrir PR sem pedido explícito do usuário | PR é uma ação de time — não é automático |
| Nunca criar commit vazio | Se não há nada para commitar, diga e pare |
| Após falha de hook: novo commit, nunca amend | Stage e commite novamente após corrigir |

---

## 6. Push

Apenas quando o usuário pedir explicitamente:

```bash
git push -u origin <branch-name>
```

---

## 7. Pull Request

Apenas quando o usuário pedir explicitamente. Leia o template em
`.github/pull_request_template.md` se existir e preencha cada seção
com base nas mudanças reais:

- **O que está sendo entregue?** — bullets derivados dos commits e do diff
- **O que impacta?** — módulos, filas, integrações ou serviços externos afetados
- **Plano de reversão** — revert commit, rerun migrations, redeploy, feature flag
- **Onde monitorar** — logs, filas ou dashboards relevantes para o código alterado

```bash
gh pr create --title "feat(dispatch): migrate employee invite SMS to Infobip" \
  --body "$(cat <<'EOF'
## O que está sendo entregue?

- Substituído Oracle Responsys por Infobip/Semaphore para SMS de convite
- Adicionado dispatch WhatsApp via flag `ENABLE_WHATSAPP_DISPATCH`

## O que impacta?

- `EmployeeInviteViewSet.create` agora publica para Semaphore
- Requer `SEMAPHORE_DISPATCH_SMS_MESSAGE_DESTINATION` no ambiente

## Plano de reversão

- Revert do commit e redeploy — sem migrations envolvidas

## Onde monitorar

- Fila Semaphore dispatch SMS
- Tabela `SmsDispatch` no banco do Semaphore
EOF
)"
```

---

## 8. Verificação pós-commit

```bash
git status  # working tree deve estar limpa
git log --oneline -3  # confirma o commit criado
```

---

## Checklist de commit

- [ ] Usuário pediu explicitamente o commit
- [ ] Branch criada se estava em main/master
- [ ] Arquivos staged por nome — sem `git add -A` ou `git add .`
- [ ] Nenhum `.env`, artefato de build ou secret incluído
- [ ] Tipo Conventional Commits correto
- [ ] Subject line ≤ 72 caracteres, modo imperativo, sem ponto final
- [ ] Body lines ≤ 100 caracteres
- [ ] `Co-Authored-By` incluído
- [ ] HEREDOC usado para a mensagem
- [ ] Hooks e checagens do projeto passaram sem `--no-verify` (pre-commit no
      Python; `npm run lint` no Next.js)
