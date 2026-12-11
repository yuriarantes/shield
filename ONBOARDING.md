# Onboarding Guide

> Setup completo em nova máquina e como iniciar uma task em projeto novo.

---

## 1. Nova máquina — setup inicial

### 1.1 Pré-requisitos

- Claude Desktop instalado (a aba Code já traz o Claude Code). Para usar no
  terminal também: `npm install -g @anthropic-ai/claude-code`.
- `gh` CLI para PRs: `brew install gh && gh auth login`.

### 1.2 Instalar o plugin Shield

Em uma sessão do Claude Code (terminal ou aba Code do Claude Desktop):

```
/plugin marketplace add yuriarantes/shield
/plugin install shield@yuriarantes-shield
```

Não precisa clonar o repo nem rodar scripts.

### 1.3 Verificar instalação

```bash
claude plugin details shield
```

Esperado em `Component inventory`:
```
Skills (7)  django-models, django-patterns, django-settings-and-env, django-testing,
            django-views-and-serializers, git-conventions, python-code-standards
Agents (6)  django-analyzer, django-dev, django-documenter, git-commit,
            python-django-reviewer, task-planner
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
| Implementar feature ou fix | `django-dev` |
| Revisar código antes do PR | `python-django-reviewer` |
| Documentar módulo ou endpoint | `django-documenter` |
| Commitar e abrir PR | `git-commit` |

---

## 5. Atualizar skills e agents

Depois de dar push no repo Shield:

```
/plugin marketplace update yuriarantes-shield
/reload-plugins
```
