---
name: supabase-multitenant
description: >
  Banco Supabase/Postgres multi-empresa: migrations pelo CLI, empresa_id e RLS
  em toda tabela, chaves estrangeiras compostas, funções security definer no
  schema privado, permissões por papel, tipos gerados e testes de RLS em SQL.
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
- [ ] `empresa_id` com default, RLS ligada e `revoke ... from anon`
- [ ] FKs entre tabelas de negócio são compostas com `empresa_id`
- [ ] Funções `security definer` com `search_path = ''` e grants mínimos
- [ ] Dados sensíveis em tabela própria protegida por permissão
- [ ] Tipos regenerados (`db:types`) e testes de RLS cobrindo a mudança
