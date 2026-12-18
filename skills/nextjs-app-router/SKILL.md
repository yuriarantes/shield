---
name: nextjs-app-router
description: >
  Convenções para apps Next.js (App Router) com Supabase hospedados no
  Cloudflare via OpenNext: Server Components por padrão, server actions e route
  handlers que checam permissão primeiro, proxy.ts de sessão, revalidação,
  formulários, PWA e limites do Workers. Use ao criar ou alterar páginas,
  layouts, componentes, server actions, route handlers ou proxy em Next.js.
---

# Next.js App Router

## 1. Leia a documentação da versão instalada

O Next.js muda entre versões (ex.: no 16, `middleware.ts` virou `proxy.ts`;
`params` e `searchParams` são `Promise`). Antes de usar uma API, confira em
`node_modules/next/dist/docs/` e siga os avisos de depreciação do build.

---

## 2. Server Components por padrão

- Páginas e layouts são Server Components e buscam dados direto do Supabase.
- `"use client"` só no menor componente que precisa de estado, eventos ou APIs
  do navegador (formulário com `useActionState`, upload, realtime).
- Componente client não importa nada `server-only`; recebe dados por props.

```tsx
// ✅ página server busca e passa para o formulário client
export default async function NewProductPage() {
  const [profile, options] = await Promise.all([getProfile(), getFormOptions()]);
  return <ProductForm options={options} canViewCosts={profile.can.view_costs} />;
}
```

Busque em paralelo com `Promise.all` quando as consultas não dependem uma da outra.

---

## 3. Server actions e route handlers: permissão primeiro

Toda server action e route handler começa conferindo quem chama
(`getProfile()`, `requirePermission(...)`, `requireOwner()`), depois valida a
entrada, e só então grava.

```ts
"use server";
export async function deleteProduct(id: string): Promise<ActionState> {
  await requirePermission("delete_products");   // 1. quem
  const supabase = await createClient();        // 2. cliente com a sessão (RLS)
  const { data, error } = await supabase.from("products").delete().eq("id", id).select("id");
  if (error || !data?.length) return { error: "Não foi possível apagar o produto." };
  revalidatePath("/products");                  // 3. atualiza as telas afetadas
  redirect("/products");
}
```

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

- O `proxy.ts` renova a sessão do Supabase (`getClaims`) e manda para `/login`
  quem não está logado. Nada entre `createServerClient` e `getClaims`.
- Exclua do `matcher` arquivos estáticos, ícones e o manifest do PWA.
- Rotas públicas ficam numa lista explícita.

---

## 5. Formulários

- `useActionState` com estado `{ ok?, error? }` e botão desabilitado enquanto envia.
- Valores em reais: aceite `1.290,50` e normalize num helper (`parseCurrency`).
- Campos com `inputMode` e `autoComplete` certos para o celular.
- Erros por campo no estado (`fieldErrors`), mostrados junto de cada campo.
- Formulário em modal (padrão de listagens, `ui-standards` seção 7): a action
  faz `revalidatePath` e devolve `{ ok: true }`; o client fecha o modal,
  chama `router.refresh()` e mostra o toast. Formulário em página própria:
  depois de criar, `redirect` para o item; depois de editar, mostre `ok`.

---

## 6. Cloudflare Workers (OpenNext)

- Recursos do Cloudflare (R2, KV) via `getCloudflareContext({ async: true })`;
  rode `npm run cf-typegen` após mudar `wrangler.jsonc`.
- `cacheComponents` desligado: trava no runtime do Workers. Reavalie a cada
  versão do OpenNext.
- Teste no runtime real antes do PR: `npm run preview`.
- Imagens privadas servidas por route handler que confere a empresa, com
  `cache-control: private, immutable` (nomes únicos).

---

## 7. Mobile e PWA

- Layout pensado primeiro para 390 px de largura, seguindo `ui-standards`
  (tokens, tema claro/escuro, sidebar de módulos, filtros responsivos).
- `manifest.ts`, ícones 192/512 e maskable, `apple-icon.png`.
- Fotos comprimidas no aparelho antes do upload (lado maior ≤ 1280 px, WebP com
  fallback JPEG).

---

## Checklist de revisão Next.js

- [ ] `"use client"` só onde precisa; nada `server-only` em componente client
- [ ] Toda server action/route handler checa permissão antes de qualquer escrita
- [ ] Chave secreta usada só após checagem de permissão
- [ ] Escritas conferem se atingiram linha (`.select("id")`)
- [ ] `revalidatePath` nas telas afetadas
- [ ] Consultas independentes em paralelo; sem N+1 (use embeds do PostgREST)
- [ ] Testado em 390 px e com `npm run preview`
- [ ] Interface conforme o checklist de `ui-standards`
