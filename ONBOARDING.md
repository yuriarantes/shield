# Onboarding Guide

> Setup completo em nova máquina e como iniciar uma task em projeto novo.

---

## 1. Nova máquina — setup inicial

### 1.1 Pré-requisitos

```bash
# Claude Code instalado
npm install -g @anthropic/claude-code

# gh CLI (para PRs)
brew install gh
gh auth login
```

### 1.2 Clonar e instalar

```bash
git clone https://github.com/yuriarantes/shield
cd shield

# instalar skills
chmod +x scripts/package_all.sh
./scripts/package_all.sh
for f in dist/*.skill; do claude skill install "$f"; done

# instalar agents
chmod +x scripts/install_agents.sh
./scripts/install_agents.sh
```

### 1.3 Verificar instalação

```bash
# listar skills instaladas
claude skill list

# listar agents disponíveis
ls ~/.claude/agents/
```

Esperado:
```
skills: python-code-standards, django-models, django-views-and-serializers,
        django-settings-and-env, django-patterns, django-testing, git-conventions

agents: django-dev, django-analyzer, django-documenter,
        django-reviewer, git-commit, task-planner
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
convenções específicas que se sobrepõem às skills genéricas do my-agents.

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
/task-planner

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
/django-analyzer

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
/django-dev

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
/python-django-reviewer

Revise as mudanças recentes antes do PR.
```

O reviewer vai:
- Checar todos os itens do mandatory checklist
- Apontar Required Fixes antes de aprovar
- Referenciar a Shield skill para cada problema encontrado

---

**Passo 5 — Commitar**
```
/git-commit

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
| Implementar feature ou fix | `django-dev` |
| Revisar código antes do PR | `python-django-reviewer` |
| Documentar módulo ou endpoint | `django-documenter` |
| Commitar e abrir PR | `git-commit` |

---

## 5. Atualizar skills e agents

Quando o repositório my-agents for atualizado:

```bash
cd shield
git pull

# reinstalar skills
./scripts/package_all.sh
for f in dist/*.skill; do claude skill install "$f"; done

# reinstalar agents
./scripts/install_agents.sh
```
