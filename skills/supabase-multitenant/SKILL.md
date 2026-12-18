---
name: supabase-multitenant
description: >
  Banco Supabase/Postgres multi-empresa: migrations pelo CLI, empresa_id e RLS
  em toda tabela, chaves estrangeiras compostas, funções security definer no
  schema privado, permissões por papel, índices, tipos gerados, testes pgTAP
  e ambiente local com Docker sem Docker Desktop.
  Use ao criar ou alterar tabelas, políticas, funções, migrations ou seed do
  Supabase, ou ao revisar acesso a dados.
---

# Supabase multi-empresa

Complementa as skills oficiais `supabase` e `postgres-best-practices`
([supabase/agent-skills](https://github.com/supabase/agent-skills)); instale-as
junto. Aqui ficam só as regras do Shield para multi-empresa.

## 0. Ambiente local

- Padrão: o ambiente inteiro sobe com **um comando**,
  `docker compose up --build <projeto>-dev` (ex.: `niry-dev`), sem precisar de
  Node na máquina. Ninguém roda `npm install` ou `supabase start` na mão.
- Docker sem Docker Desktop: **Colima** no macOS, **Docker Engine no WSL2** no
  Windows (projeto clonado dentro do WSL), Docker Engine no Linux.
- O Supabase local continua sendo criado pelo Supabase CLI (mesmas versões da
  nuvem), não por serviços escritos à mão no compose. O `compose.yaml` tem um
  serviço `<projeto>-dev` (Node + Docker CLI) que:
  - monta o projeto no mesmo caminho do host (`${PWD}:${PWD}`) e o socket do Docker;
  - usa `network_mode: host`, para navegador e servidor usarem o mesmo endereço do Supabase;
  - guarda `node_modules` num volume;
  - roda um script que instala dependências, `supabase start`, gera o
    `.env.local` com `supabase status -o env` e inicia o app; no `docker compose
    down` roda `supabase stop`.
- Comandos com o ambiente no ar: `docker compose exec <projeto>-dev npm run <script>`.

---

## 1. Migrations pelo CLI, nunca pelo painel

- `npx supabase migration new <nome>` e edite o SQL; aplique com `npm run db:reset`.
- Nunca edite uma migration que já rodou em algum ambiente remoto: crie outra.
- Depois de mudar o banco: `npm run db:types`, `npm run db:test` e
  `npx supabase issues --fail-on warning` (verificador de segurança e
  performance; antigo `db advisors`). Rode o mesmo no CI.
- `seed.sql` só tem dados de teste e nunca vai para produção (`db push` sem `--include-seed`).

---

## 2. Toda tabela de negócio: `empresa_id` + RLS

```sql
create table public.categorias (
  id          uuid primary key default gen_random_uuid(),
  empresa_id  uuid not null default privado.empresa_atual() references public.empresas (id) on delete cascade,
  nome        text not null check (length(trim(nome)) > 0),
  unique (empresa_id, id)
);
alter table public.categorias enable row level security;
revoke all on public.categorias from anon;
create policy "categorias: ver da empresa" on public.categorias for select to authenticated
  using (empresa_id = (select privado.empresa_atual()));
```

- `empresa_id` com default `privado.empresa_atual()`: o app não manda o valor.
- Políticas separadas por operação; `with check` em insert/update.
- Envolva funções em `(select ...)` nas políticas para o Postgres avaliar uma vez.
- `revoke all ... from anon` em toda tabela.
- Índice em toda coluna usada em política e em toda FK, com `empresa_id` na
  frente (ex.: `(empresa_id, produto_id)`). Sem índice, cada consulta varre a tabela.

---

## 3. Chaves estrangeiras compostas entre tabelas da empresa

Referências entre tabelas de negócio usam `(empresa_id, id)`, para o banco
impedir que um produto aponte para a categoria de outra empresa:

```sql
foreign key (empresa_id, categoria_id) references public.categorias (empresa_id, id)
  on delete set null (categoria_id)
```

---

## 4. Funções auxiliares no schema `privado`

- Funções usadas em políticas ficam em `privado` (não exposto pela API),
  `security definer`, `stable`, `set search_path = ''` e nomes qualificados.
- `revoke all ... from public, anon` e `grant execute ... to authenticated`.
- Funções que o app chama por RPC ficam em `public` com as mesmas regras.

---

## 5. Permissões por papel

- Papéis por empresa num enum; permissões configuráveis numa tabela por empresa
  e papel, checadas por uma função única (`privado.pode('permissao')`).
- Dado sensível (ex.: custo) vai para tabela separada, com RLS exigindo a
  permissão. Esconder coluna só na tela não basta.
- Regras que a política não expressa (ex.: "só dono mexe em dono") viram trigger
  `before update` com `raise exception` em português.

---

## 6. Colunas que o usuário não pode alterar

Proteja em trigger `before update` os campos de controle (`empresa_id`,
`codigo`, `criado_por`, `criado_em`) e atualize `atualizado_em`.

---

## 7. Testes de RLS em pgTAP

Arquivos `supabase/tests/*_test.sql` em pgTAP, rodados com `supabase test db`
(`plan(n)`, `ok(...)`, `throws_ok(...)`, `finish()`), numa transação com
`rollback`, simulando cada usuário do seed (`set_config('request.jwt.claims', ...)`
+ `set local role authenticated`).
Para cada tabela nova, teste no mínimo:

- vê só os dados da própria empresa;
- não grava em outra empresa nem referencia dados de outra empresa;
- cada permissão bloqueia quem não tem e libera quem tem;
- usuário desativado e visitante sem login não veem nada.

---

## Checklist de revisão de banco

- [ ] Migration nova (nenhuma migration aplicada foi editada)
- [ ] `empresa_id` com default, RLS ligada e `revoke ... from anon`
- [ ] FKs entre tabelas de negócio são compostas com `empresa_id`
- [ ] Funções `security definer` com `search_path = ''` e grants mínimos
- [ ] Dados sensíveis em tabela própria protegida por permissão
- [ ] Índices nas colunas das políticas e nas FKs
- [ ] `supabase issues` sem avisos
- [ ] Tipos regenerados (`db:types`) e testes pgTAP cobrindo a mudança

---

## Referências

- Supabase, [Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security) (inclui recomendações de performance)
- Supabase, [Testing overview](https://supabase.com/docs/guides/local-development/testing/overview) (pgTAP)
- Supabase, [Database Advisors](https://supabase.com/docs/guides/database/database-linter)
- Supabase, [Docker and native runtimes](https://supabase.com/docs/guides/local-development/docker-and-native-runtimes)
- Supabase, [skills oficiais](https://github.com/supabase/agent-skills)
