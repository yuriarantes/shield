# 🛡️ Shield

> Skills e agents para desenvolvimento Python/Django/DRF (padrões JSM) e Next.js/TypeScript/Supabase.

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
| `typescript-code-standards` | strict sem any, tipos gerados do banco, env centralizado, segredos, erros, logs |
| `nextjs-app-router` | Server Components, camada de dados (DAL), actions com Zod, proxy de sessão, formulários, Cloudflare/vinext, PWA |
| `supabase-multitenant` | Ambiente local com `docker compose up --build <projeto>-dev` (Colima/WSL2), migrations pelo CLI, empresa_id + RLS, índices, FKs compostas, schema privado, permissões por papel, testes pgTAP |

## Agents

| Agent | Quando usar |
|-------|-------------|
| `task-planner` | Entender e quebrar uma task em subtasks |
| `django-analyzer` | Investigar código existente sem modificar |
| `django-dev` | Implementar feature ou fix seguindo as skills |
| `python-django-reviewer` | Revisar código antes do PR |
| `django-documenter` | Documentar módulo ou endpoint |
| `git-commit` | Commitar e abrir PR |
| `nextjs-dev` | Implementar feature ou fix em Next.js + Supabase |
| `nextjs-reviewer` | Revisar código Next.js + Supabase antes do PR |

Os agents `task-planner` e `git-commit` servem para as duas stacks.

Dentro do plugin, skills e agents ganham o prefixo `shield:` (ex.: `shield:django-dev`).

## Estrutura

```
shield/
├── .claude-plugin/
│   ├── plugin.json        # manifesto do plugin
│   └── marketplace.json   # marketplace que lista o plugin
├── .github/workflows/      # validação automática do plugin
├── skills/                # uma pasta por skill, com SKILL.md
├── agents/                # um .md por agent
├── ONBOARDING.md          # setup e fluxo de trabalho
└── TESTING.md             # roteiro de testes de disparo
```

## Instalação

> O repo é privado: a máquina precisa de login no GitHub. Passo a passo para
> Windows (testado) e macOS no [ONBOARDING.md](ONBOARDING.md#1-nova-máquina--setup-inicial).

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

### Skills oficiais (projetos Next.js + Supabase + Cloudflare)

As skills do Shield complementam as skills oficiais de cada ferramenta, que
ficam com as boas práticas gerais. Instale junto:

```bash
claude plugin marketplace add supabase/agent-skills
claude plugin install supabase@supabase-agent-skills
claude plugin install postgres-best-practices@supabase-agent-skills
claude plugin marketplace add cloudflare/skills
```

Depois, em `/plugin`, instale `workers-best-practices` do marketplace da Cloudflare.

## Atualizar

```
/plugin marketplace update yuriarantes-shield
```

Depois rode `/reload-plugins` ou abra uma nova sessão.

## Publicar uma mudança

1. Edite as skills ou agents numa branch e abra um PR. O GitHub Actions roda
   `claude plugin validate .`.
2. Suba o `version` em `.claude-plugin/plugin.json`. Sem isso, o Claude Code
   pode não baixar a nova versão.
3. Depois do merge, rode `/plugin marketplace update yuriarantes-shield` em cada máquina.
4. Rode o roteiro de [TESTING.md](TESTING.md) para conferir se tudo continua disparando.

## Desenvolver localmente

```bash
git clone https://github.com/yuriarantes/shield
claude plugin validate ./shield
claude --plugin-dir ./shield   # testa sem instalar
```
