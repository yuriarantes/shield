---
name: supabase-multitenant
description: >
  Banco Supabase/Postgres multi-empresa: migrations pelo CLI, company_id e RLS
  em toda tabela, chaves estrangeiras compostas, funções security definer no
  schema private, permissões por papel, tipos gerados e testes de RLS em SQL.
  Use ao criar ou alterar tabelas, políticas, funções, migrations ou seed do
  Supabase, ou ao revisar acesso a dados.
---

# Supabase multi-empresa

## 1. Migrations pelo CLI, nunca pelo painel

- `npx supabase migration new <nome>` e edite o SQL; aplique com `npm run db:reset`.
- Nunca edite uma migration que já rodou em algum ambiente remoto: crie outra.
- Depois de mudar o banco: `npm run db:types` e `npm run db:test`.
- `seed.sql` só tem dados de teste e nunca vai para produção (`db push` sem `--include-seed`).

---

## 2. Toda tabela de negócio: `company_id` + RLS

```sql
create table public.categories (
  id          uuid primary key default gen_random_uuid(),
  company_id  uuid not null default private.current_company_id() references public.companies (id) on delete cascade,
  name        text not null check (length(trim(name)) > 0),
  unique (company_id, id)
);
alter table public.categories enable row level security;
revoke all on public.categories from anon;
create policy "categories: select own company" on public.categories for select to authenticated
  using (company_id = (select private.current_company_id()));
```

- `company_id` com default `private.current_company_id()`: o app não manda o valor.
- Políticas separadas por operação; `with check` em insert/update.
- Envolva funções em `(select ...)` nas políticas para o Postgres avaliar uma vez.
- `revoke all ... from anon` em toda tabela.

---

## 3. Chaves estrangeiras compostas entre tabelas da empresa

Referências entre tabelas de negócio usam `(company_id, id)`, para o banco
impedir que um produto aponte para a categoria de outra empresa:

```sql
foreign key (company_id, category_id) references public.categories (company_id, id)
  on delete set null (category_id)
```

---

## 4. Funções auxiliares no schema `private`

- Funções usadas em políticas ficam em `private` (não exposto pela API),
  `security definer`, `stable`, `set search_path = ''` e nomes qualificados.
- `revoke all ... from public, anon` e `grant execute ... to authenticated`.
- Funções que o app chama por RPC ficam em `public` com as mesmas regras.

---

## 5. Permissões por papel

- Papéis por empresa num enum; permissões configuráveis numa tabela por empresa
  e papel, checadas por uma função única (`private.can('permission')`).
- Dado sensível (ex.: custo) vai para tabela separada, com RLS exigindo a
  permissão. Esconder coluna só na tela não basta.
- Regras que a política não expressa (ex.: "só owner mexe em owner") viram trigger
  `before update` com `raise exception` em português.

---

## 6. Colunas que o usuário não pode alterar

Proteja em trigger `before update` os campos de controle (`company_id`,
`code`, `created_by`, `created_at`) e atualize `updated_at`.

---

## 7. Testes de RLS em SQL

Arquivo `supabase/tests/*.sql` numa transação com `rollback`, simulando cada
usuário do seed (`set_config('request.jwt.claims', ...)` + `set local role authenticated`).
Para cada tabela nova, teste no mínimo:

- vê só os dados da própria empresa;
- não grava em outra empresa nem referencia dados de outra empresa;
- cada permissão bloqueia quem não tem e libera quem tem;
- usuário desativado e visitante sem login não veem nada.

---

## Checklist de revisão de banco

- [ ] Migration nova (nenhuma migration aplicada foi editada)
- [ ] `company_id` com default, RLS ligada e `revoke ... from anon`
- [ ] FKs entre tabelas de negócio são compostas com `company_id`
- [ ] Funções `security definer` com `search_path = ''` e grants mínimos
- [ ] Dados sensíveis em tabela própria protegida por permissão
- [ ] Tipos regenerados (`db:types`) e testes de RLS cobrindo a mudança
