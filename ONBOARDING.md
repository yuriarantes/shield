# Onboarding Guide

> Setup completo em nova máquina e como iniciar uma task em projeto novo.

---

## 1. Nova máquina — setup inicial

### 1.1 Instalação no Windows (PowerShell) — caminho testado

O repo `shield` é privado, então a máquina precisa de credenciais do GitHub.
Pelo `/plugin` do Claude Desktop os erros não aparecem; por isso instale pelo
PowerShell, que mostra o que deu errado.

```powershell
# 1. ferramentas (feche e reabra o PowerShell depois)
winget install --id Git.Git -e
winget install --id GitHub.cli -e
winget install Anthropic.ClaudeCode

# 2. login no GitHub e git usando esse login
gh auth login
gh auth setup-git

# 3. clonar plugins por HTTPS (evita travar em chave SSH com passphrase)
[Environment]::SetEnvironmentVariable("CLAUDE_CODE_PLUGIN_PREFER_HTTPS", "1", "User")
$env:CLAUDE_CODE_PLUGIN_PREFER_HTTPS = "1"

# 4. adicionar o marketplace e instalar
claude plugin install shield --marketplace yuriarantes/shield
```

Esperado: `Installed plugin: shield@yuriarantes-shield (scope: user)`.
Depois feche e reabra o Claude Desktop: Desktop e terminal usam as mesmas
configurações, então o plugin aparece nos dois.

Se `gh` ou `claude` não forem reconhecidos logo após o `winget`, atualize o PATH
da janela atual:

```powershell
$env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User")
```

### 1.2 Instalação no macOS / Linux

```bash
brew install gh && gh auth login   # ou o gerenciador de pacotes da distro
curl -fsSL https://claude.ai/install.sh | bash
claude plugin install shield --marketplace yuriarantes/shield
```

### 1.3 Verificar instalação

```bash
claude plugin details shield
```

Ou, numa sessão nova do Desktop, digite `/shield` na caixa de mensagem: as
skills aparecem como sugestões (`/shield:django-models`, ...).

Esperado em `Component inventory`:
```
Skills (10) django-models, django-patterns, django-settings-and-env, django-testing,
            django-views-and-serializers, git-conventions, nextjs-app-router,
            python-code-standards, supabase-multitenant, typescript-code-standards
Agents (8)  django-analyzer, django-dev, django-documenter, git-commit,
            nextjs-dev, nextjs-reviewer, python-django-reviewer, task-planner
```

---

## 2. Projeto novo — primeira vez

### 2.1 Clonar e configurar ambiente local

```bash
git clone <repo-url>
cd <projeto>

# dependências
poetry install

# variáveis de ambiente
cp .env.example .env
# edite .env com os valores corretos
```

### 2.2 Subir o ambiente

```bash
docker compose up -d
```

### 2.3 Ler o CLAUDE.md do projeto

Antes de qualquer coisa, leia o `CLAUDE.md` na raiz do projeto — ele tem
convenções específicas que se sobrepõem às skills genéricas do Shield.

```bash
cat CLAUDE.md
```

### 2.4 Abrir o Claude Code

```bash
claude
```

---

## 3. Iniciando uma task

### 3.1 Fluxo recomendado

```
Recebeu a task
     ↓
task-planner → entende, quebra em subtasks, estima, identifica riscos
     ↓
django-analyzer → lê o código existente relacionado à task (nunca modifica)
     ↓
django-dev → implementa seguindo as Shield skills
     ↓
python-django-reviewer → revisa antes do PR
     ↓
git-commit → commit + PR
```

### 3.2 Passo a passo no Claude Code

**Passo 1 — Planejar**
```
Use o agent shield:task-planner.

Tenho essa task: [descrição da task]
Contexto: [link Monday / Jira / descrição]
```

O task-planner vai:
- Quebrar em subtasks ordenadas
- Definir critérios de aceite verificáveis
- Estimar em Planning Poker
- Identificar riscos e dependências

---

**Passo 2 — Investigar o código existente**
```
Use o agent shield:django-analyzer.

Antes de implementar [feature], analise os módulos relacionados:
- [app/módulo 1]
- [app/módulo 2]
```

O analyzer vai:
- Mapear o fluxo de dados existente
- Identificar padrões em uso
- Apontar riscos de impacto
- Sugerir abordagem de implementação

---

**Passo 3 — Implementar**
```
Use o agent shield:django-dev.

Implemente [descrição clara da subtask].

Contexto relevante:
- [o que o analyzer encontrou]
- [decisões do task-planner]
```

O django-dev vai:
- Consultar as Shield skills antes de escrever código
- Seguir a ordem: model → business → view → testes
- Gerar migration se necessário
- Escrever testes junto com a implementação

---

**Passo 4 — Revisar**
```
Use o agent shield:python-django-reviewer.

Revise as mudanças recentes antes do PR.
```

O reviewer vai:
- Checar todos os itens do mandatory checklist
- Apontar Required Fixes antes de aprovar
- Referenciar a Shield skill para cada problema encontrado

---

**Passo 5 — Commitar**
```
Use o agent shield:git-commit.

Commite as mudanças.
```

O git-commit vai:
- Mostrar a mensagem planejada antes de commitar
- Aguardar sua confirmação
- Criar branch se estiver em main
- Nunca usar git add -A

---

## 4. Referência rápida — qual agent para cada situação

| Situação | Agent |
|----------|-------|
| Entender e planejar uma task | `task-planner` |
| Investigar código sem modificar | `django-analyzer` |
| Implementar feature ou fix | `django-dev` (Django) ou `nextjs-dev` (Next.js) |
| Revisar código antes do PR | `python-django-reviewer` (Django) ou `nextjs-reviewer` (Next.js) |
| Documentar módulo ou endpoint | `django-documenter` |
| Commitar e abrir PR | `git-commit` |

---

## 5. Atualizar skills e agents

Depois de dar push no repo Shield:

```
/plugin marketplace update yuriarantes-shield
/reload-plugins
```
