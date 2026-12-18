---
name: nextjs-app-router
description: >
  Convenções para apps Next.js (App Router) com Supabase hospedados no
  Cloudflare Workers via vinext: Server Components por padrão, camada de acesso
  a dados (DAL) com DTOs, server actions finas com validação Zod, proxy.ts de
  sessão, revalidação, formulários, PWA e Workers. Use ao criar ou alterar
  páginas, layouts, componentes, server actions, route handlers ou proxy em Next.js.
---

# Next.js App Router

## 1. Leia a documentação da versão instalada

O Next.js muda entre versões (ex.: no 16, `middleware.ts` virou `proxy.ts`;
`params` e `searchParams` são `Promise`). Antes de usar uma API, confira em
`node_modules/next/dist/docs/` e siga os avisos de depreciação do build.

Use também as skills oficiais, que esta complementa: `workers-best-practices`
([cloudflare/skills](https://github.com/cloudflare/skills)), `migrate-to-vinext`
([cloudflare/vinext](https://github.com/cloudflare/vinext)) e `supabase`
([supabase/agent-skills](https://github.com/supabase/agent-skills)). Esta skill
fica só com o que é do Shield: multi-empresa, papéis, idioma e estrutura.

---

## 2. Server Components por padrão

- Páginas e layouts são Server Components e buscam dados direto do Supabase.
- `"use client"` só no menor componente que precisa de estado, eventos ou APIs
  do navegador (formulário com `useActionState`, upload, realtime).
- Componente client não importa nada `server-only`; recebe dados por props.

```tsx
// ✅ página server busca e passa para o formulário client
export default async function NovoProduto() {
  const [perfil, opcoes] = await Promise.all([obterPerfil(), opcoesDoFormulario()]);
  return <FormularioProduto opcoes={opcoes} verCustos={perfil.pode.ver_custos} />;
}
```

Busque em paralelo com `Promise.all` quando as consultas não dependem uma da outra.

---

## 3. Camada de dados (DAL) e ações finas

Só `src/data/` fala com o banco. Cada função de lá é `server-only`, confere
quem chama (`obterPerfil()`, `exigirPermissao(...)`, `exigirDono()`), filtra
`empresa_id` explicitamente e devolve um DTO só com os campos que a tela usa.
Server actions e route handlers são finos: validam a entrada com Zod e chamam a DAL.

```
src/
  app/        páginas e actions finas
  data/       DAL: sessao.ts, produtos.ts, usuarios.ts...
  lib/        clientes Supabase, validacao.ts (Zod), utilitários sem acesso a dados
```

```ts
// src/data/produtos.ts
import "server-only";
export async function apagarProduto(id: string): Promise<Falha | null> {
  const { empresa } = await exigirPermissao("apagar_produtos");   // 1. quem
  const supabase = await createClient();                           // 2. sessão (RLS)
  const { data, error } = await supabase.from("produtos").delete()
    .eq("empresa_id", empresa.id).eq("id", id).select("id");       // 3. filtro explícito
  return error || !data?.length ? { erro: "Não foi possível apagar o produto." } : null;
}

// src/app/(app)/produtos/actions.ts
"use server";
export async function apagarProduto(id: string): Promise<Estado> {
  if (!idValido.safeParse(id).success) return { erro: "Dados inválidos." };  // valida
  const falha = await produtos.apagarProduto(id);                              // delega
  if (falha) return falha;
  revalidatePath("/produtos");
  redirect("/produtos");
}
```

- Toda entrada vinda do navegador (FormData, argumentos de action, `[param]` da
  rota) passa por um schema Zod antes da DAL. Mensagens em português
  (`z.config(z.locales.pt())`). Para ids do Postgres use `z.guid()`.
- O filtro explícito por `empresa_id` ajuda o Postgres a usar os índices; a RLS
  continua sendo a garantia.
- A checagem no app é para a interface; **a segurança de verdade é a RLS**
  (ver `supabase-multitenant`). Nunca dependa só de esconder botão.
- Use o cliente com a sessão do usuário. O cliente com chave secreta só depois
  de checar a permissão, e só para o que a RLS não cobre (Auth admin, criar empresa).
- Confira com `.select("id")` se a escrita atingiu alguma linha: a RLS bloqueia
  em silêncio (0 linhas, sem erro).
- Upload de arquivo vai por route handler (`POST /api/...`), não por server
  action, por causa do limite de corpo.

---

## 4. Sessão no `proxy.ts`

- O `proxy.ts` é o único lugar que renova a sessão do Supabase (`getClaims`) e
  manda para `/login` quem não está logado. Nada entre `createServerClient` e `getClaims`.
- No `setAll(cookies, headers)` aplique também os `headers` (cache-control) na
  resposta. Num redirect, copie os cookies renovados e esses headers para a
  resposta do redirect, senão o usuário perde a sessão.
- No servidor, identifique o usuário com `getClaims()` (valida o JWT). Use
  `getUser()` só quando precisar de dado fresco do Auth. Nunca confie em `getSession()`.
- Exclua do `matcher` arquivos estáticos, ícones e o manifest do PWA.
- Rotas públicas ficam numa lista explícita.

---

## 5. Formulários

- `useActionState` com estado `{ ok?, erro? }` e botão desabilitado enquanto envia.
- Valores em reais: aceite `1.290,50` e normalize num helper (`lerMoeda`).
- Campos com `inputMode` e `autoComplete` certos para o celular.
- Depois de criar, `redirect` para a página do item; depois de editar, mostre `ok`.

---

## 6. Cloudflare Workers (vinext)

- Projetos novos usam [vinext](https://vinext.dev) (recomendação da Cloudflare);
  OpenNext só em projetos existentes. Rode `npx vinext check` antes de migrar.
- Configuração do Worker em `cloudflare.config.ts` (bindings, `placement` perto
  do banco, `observability` com logs e traces). Segredos com `bindings.secret()`,
  nunca no código.
- Recursos do Cloudflare (R2, KV) via `import { env } from "cloudflare:workers"`.
- Tipos: `cf workers types` (Worker) e `vinext typegen` (`PageProps`,
  `RouteContext`) antes do `tsc`.
- `cacheComponents` desligado: o suporte no vinext ainda é incompleto.
- `npm run dev` já roda no workerd; teste o build com `npm run preview` antes do PR.
- Versões de dependências fixas (`save-exact=true` no `.npmrc`).
- Imagens privadas servidas por route handler que confere a empresa, com
  `cache-control: private, immutable` (nomes únicos).

---

## 7. Mobile e PWA

- Layout pensado primeiro para 390 px de largura.
- `manifest.ts`, ícones 192/512 e maskable, `apple-icon.png`.
- Fotos comprimidas no aparelho antes do upload (lado maior ≤ 1280 px, WebP com
  fallback JPEG).

---

## Checklist de revisão Next.js

- [ ] `"use client"` só onde precisa; nada `server-only` em componente client
- [ ] Banco acessado só em `src/data/`, com checagem de permissão, filtro `empresa_id` e DTO
- [ ] Toda action/route handler valida a entrada com Zod antes de chamar a DAL
- [ ] Sessão via `getClaims()` no servidor; redirects do proxy preservam cookies
- [ ] Chave secreta usada só após checagem de permissão
- [ ] Escritas conferem se atingiram linha (`.select("id")`)
- [ ] `revalidatePath` nas telas afetadas
- [ ] Consultas independentes em paralelo; sem N+1 (use embeds do PostgREST)
- [ ] Testado em 390 px e com `npm run preview`

---

## Referências

- Next.js, [Data Security](https://nextjs.org/docs/app/guides/data-security) (DAL, DTOs, Server Actions)
- Next.js, docs da versão instalada em `node_modules/next/dist/docs/`
- Supabase, [Server-Side Auth for Next.js](https://supabase.com/docs/guides/auth/server-side/nextjs)
- Cloudflare, [Next.js on Workers](https://developers.cloudflare.com/workers/framework-guides/web-apps/nextjs/) e [vinext](https://github.com/cloudflare/vinext)
- Cloudflare, [skills oficiais](https://github.com/cloudflare/skills) (`workers-best-practices`)
- Zod, [documentação](https://zod.dev)
