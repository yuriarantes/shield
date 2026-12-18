---
name: typescript-code-standards
description: >
  Padrões de código TypeScript do Yuri: strict sem any, tipos gerados do banco,
  variáveis de ambiente centralizadas, segredos fora do cliente, erros e
  mensagens ao usuário, nomes e logs. Use sempre que for escrever, editar ou
  revisar qualquer arquivo .ts ou .tsx, mesmo pequeno.
---

# TypeScript Code Standards

## 1. `strict` ligado e sem `any`

O `tsconfig.json` mantém `"strict": true`. Não use `any` nem `// @ts-ignore`.
Quando o tipo é realmente desconhecido, use `unknown` e estreite.

```ts
// ✅ correto
const body = (await response.json().catch(() => ({}))) as { error?: string };
if (e instanceof Error) setError(e.message);

// ❌ errado
const body: any = await response.json();
```

`as` só para estreitar um valor já validado (ex.: depois de conferir `value in ROLES`).

---

## 2. Tipos do banco são gerados, nunca escritos à mão

Tipos de tabelas, enums e funções vêm do gerador do Supabase
(`npm run db:types` → `src/lib/supabase/database.types.ts`). Derive deles:

```ts
// ✅ correto
export type Role = Database["public"]["Enums"]["company_role"];

// ❌ errado — duplica o banco e envelhece
type Role = "owner" | "manager" | "employee";
```

Componentes client que não podem importar módulos `server-only` recebem os
valores por props ou importam só o tipo (`import type`).

---

## 3. Variáveis de ambiente: um lugar só, falha cedo

- Leia `process.env` só em módulos de configuração (ex.: `src/lib/supabase/env.ts`,
  `src/lib/product.ts`), com uma função ou constante por variável.
- Variável obrigatória ausente lança erro com o nome dela, não devolve `undefined`.
- Mantenha `.env.example` atualizado com toda variável nova (sem valores reais).

```ts
// ✅ correto
export function supabaseUrl() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  if (!url) throw new Error("Falta NEXT_PUBLIC_SUPABASE_URL no .env.local");
  return url;
}

// ❌ errado — espalhado e silencioso
fetch(`${process.env.NEXT_PUBLIC_SUPABASE_URL}/rest/v1/...`);
```

---

## 4. Segredos nunca chegam ao navegador

- Prefixo `NEXT_PUBLIC_` só para valores públicos (URL, chave publishable).
- Chaves secretas (`SUPABASE_SECRET_KEY`, tokens de API) só em módulos com
  `import "server-only"`.
- Em produção, segredos vão como secrets da hospedagem (ex.: `wrangler secret put`),
  nunca em `wrangler.jsonc`, `.env.example` ou no repositório.

---

## 5. Erros: mensagem clara para o usuário, detalhe só no servidor

- Server actions e route handlers devolvem `{ error: "mensagem em português" }`
  em vez de lançar para o cliente, e não repassam `error.message` do banco,
  exceto mensagens escritas por nós (ex.: `raise exception` com código `P0001`).
- Nunca `catch {}` vazio, exceto com comentário dizendo por que é seguro ignorar.
- Desfaça efeitos parciais quando um passo falhar (ex.: apagar o login criado
  se o perfil não for salvo).

---

## 6. Logs sem dados pessoais

Não registre e-mail, telefone, CPF, senha, token ou corpo de requisição.
Logue ids. Remova `console.log` de depuração antes do commit.

```ts
// ✅ correto
console.error("Falha ao salvar foto do produto", productId, error.code);

// ❌ errado
console.log("criando usuário", email, password);
```

---

## 7. Nomes e idioma

- Código em inglês, como no Python: variáveis, funções, tipos, arquivos,
  tabelas e colunas (`products`, `company_id`, `getProfile`).
- Português só no que o usuário lê: textos de tela, mensagens de erro e
  `raise exception`. Logs também em português, como no Python.
- `camelCase` para variáveis e funções, `PascalCase` para componentes e tipos,
  `UPPER_SNAKE_CASE` para constantes de módulo.
- Comentários explicam o porquê, não o quê.

---

## 8. Commits

Regras de commit (formato, autorização, limites de linha) vivem na skill
`git-conventions`. Não duplique aqui.

---

## 9. Formatação e lint

`npm run lint` sem erros nem avisos. Arquivos gerados (tipos do banco,
`cloudflare-env.d.ts`, `.open-next/`) ficam no `globalIgnores` do ESLint.

---

## Checklist de revisão TypeScript

- [ ] Nenhum `any`, `@ts-ignore` ou `as` sem validação antes
- [ ] Tipos do banco vêm de `database.types.ts`, regenerado após migration
- [ ] `process.env` só nos módulos de configuração; `.env.example` atualizado
- [ ] Nenhum segredo em código client ou sem `server-only`
- [ ] Erros viram mensagens claras; nada de `catch {}` vazio sem motivo
- [ ] Nomes em inglês; textos de tela em português
- [ ] Nenhum dado pessoal em log; sem `console.log` de depuração
- [ ] `npm run lint` e `npm run build` passam
