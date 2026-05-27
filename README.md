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

## Agents (versões atualizadas para referenciar o Shield)

| Agent | Mudança |
|-------|---------|
| `django-dev` | Remove regras inline — referencia Shield skills por tarefa |
| `django-analyzer` | Aponta skill de solução em cada finding |
| `python-django-reviewer` | Checklist derivado das skills — Shield como fonte de verdade |

## Estrutura

```
shield/
├── README.md
├── scripts/
│   └── package_all.sh
├── skills/
│   ├── python-code-standards/
│   ├── django-models/
│   ├── django-views-and-serializers/
│   ├── django-settings-and-env/
│   ├── django-patterns/
│   ├── django-testing/
│   └── git-conventions/
└── agents/
    ├── django-dev.md
    ├── django-analyzer.md
    └── python-django-reviewer.md
```

## Instalação em nova máquina

```bash
git clone https://github.com/yuriarantes/shield
cd shield
chmod +x scripts/package_all.sh
./scripts/package_all.sh
for f in dist/*.skill; do claude skill install "$f"; done
```
