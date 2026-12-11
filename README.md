# 🛡️ Shield

> Skills e agents para desenvolvimento Python/Django/DRF — padrões JSM.

## Skills

| Skill | O que cobre |
|-------|-------------|
| `python-code-standards` | Type hints, strings (sem f-string), imports, bare except, mutable defaults, secrets, commits |
| `django-models` | StandardModelMixin, help_text, db_comment, enums, índices, migrations, SQL raw |
| `django-views-and-serializers` | Views thin, N+1, status codes, auth, get_object_or_404, serializers |
| `django-settings-and-env` | os.getenv, getenv_or_raise_exception, PII, logging |
| `django-patterns` | Outbox, STOMP, Strategy, pipeline de validações, TypedDict |
| `django-testing` | pytest, model_bakery, builders, mocks, Docker |
| `git-conventions` | Conventional Commits, HEREDOC, Co-Authored-By, regras de segurança git, PR |

## Agents

| Agent | Quando usar |
|-------|-------------|
| `task-planner` | Entender e quebrar uma task em subtasks |
| `django-analyzer` | Investigar código existente sem modificar |
| `django-dev` | Implementar feature ou fix seguindo as skills |
| `python-django-reviewer` | Revisar código antes do PR |
| `django-documenter` | Documentar módulo ou endpoint |
| `git-commit` | Commitar e abrir PR |

Dentro do plugin, skills e agents ganham o prefixo `shield:` (ex.: `shield:django-dev`).

## Estrutura

```
shield/
├── .claude-plugin/
│   ├── plugin.json        # manifesto do plugin
│   └── marketplace.json   # marketplace que lista o plugin
├── skills/                # uma pasta por skill, com SKILL.md
└── agents/                # um .md por agent
```

## Instalação

Em qualquer sessão do Claude Code (terminal ou aba Code do Claude Desktop):

```
/plugin marketplace add yuriarantes/shield
/plugin install shield@yuriarantes-shield
```

Ou pelo terminal:

```bash
claude plugin marketplace add yuriarantes/shield
claude plugin install shield@yuriarantes-shield
```

## Atualizar

```
/plugin marketplace update yuriarantes-shield
```

Depois rode `/reload-plugins` ou abra uma nova sessão.

## Desenvolver localmente

```bash
git clone https://github.com/yuriarantes/shield
claude plugin validate ./shield
claude --plugin-dir ./shield   # testa sem instalar
```
