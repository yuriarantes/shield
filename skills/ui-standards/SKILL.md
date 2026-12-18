---
name: ui-standards
description: >
  Padrão de interface do Shield para qualquer stack (Next.js, Django templates,
  React, HTML): tokens de cor em variáveis CSS, modo claro/escuro, cores
  configuráveis pelo admin da empresa, módulos na barra lateral, filtros
  responsivos, tabelas no celular e formulários de cadastro/edição em modal.
  Use ao criar ou alterar telas, layouts, componentes, CSS/Tailwind, templates
  HTML, menus, filtros, listagens, formulários, modais ou confirmações, e ao
  revisar qualquer mudança de interface.
---

# Padrão de interface (UI)

Vale para todo front, independente da tecnologia. Se o projeto ainda não tem
alguma peça (tokens, tema, sidebar, filtros), implante-a seguindo a seção 9
antes de construir a tela. Código em inglês; textos da tela em português.

---

## 1. Tokens de cor: nada de cor solta

Toda cor vem de uma variável CSS semântica. Componentes nunca usam hex, `rgb()`
ou classes de paleta fixa (`bg-blue-600`, `text-gray-500`).

| Token | Uso |
|-------|-----|
| `--color-bg` | Fundo da página |
| `--color-surface` / `--color-surface-muted` | Cards, painéis, linhas alternadas |
| `--color-border` | Bordas e divisórias |
| `--color-text` / `--color-text-muted` | Texto principal e secundário |
| `--color-primary` / `--color-primary-fg` | Ação principal e o texto sobre ela |
| `--color-accent` / `--color-accent-fg` | Destaques secundários |
| `--color-sidebar-bg` / `--color-sidebar-fg` | Barra lateral |
| `--color-success` / `--color-warning` / `--color-danger` | Estados |
| `--color-focus` | Anel de foco |

```css
/* tokens.css — padrões do Shield; o admin sobrescreve só a marca (seção 3) */
:root {
  color-scheme: light;
  --color-bg: #f8fafc;
  --color-surface: #ffffff;
  --color-surface-muted: #f1f5f9;
  --color-border: #e2e8f0;
  --color-text: #0f172a;
  --color-text-muted: #475569;
  --color-primary: #2563eb;
  --color-primary-fg: #ffffff;
  --color-accent: #7c3aed;
  --color-accent-fg: #ffffff;
  --color-sidebar-bg: #0f172a;
  --color-sidebar-fg: #e2e8f0;
  --color-success: #15803d;
  --color-warning: #b45309;
  --color-danger: #b91c1c;
  --color-focus: var(--color-primary);
}

[data-theme="dark"] {
  color-scheme: dark;
  --color-bg: #020617;
  --color-surface: #0f172a;
  --color-surface-muted: #1e293b;
  --color-border: #334155;
  --color-text: #f1f5f9;
  --color-text-muted: #94a3b8;
  --color-sidebar-bg: #0b1120;
  --color-sidebar-fg: #cbd5e1;
  --color-success: #4ade80;
  --color-warning: #fbbf24;
  --color-danger: #f87171;
}
```

Com Tailwind v4, os valores do claro vão no `@theme` (viram variáveis no
`:root` e geram `bg-surface`, `text-text-muted`, `border-border`...). O bloco
`[data-theme="dark"]` fica igual ao de cima, e o `dark:` passa a seguir o
atributo:

```css
@import "tailwindcss";
@custom-variant dark (&:where([data-theme="dark"], [data-theme="dark"] *));
@theme {
  --color-*: initial;   /* remove a paleta padrão: bg-blue-600 deixa de existir */
  --color-bg: #f8fafc;
  --color-surface: #ffffff;
  /* ...um por token, valores do claro */
}
```

Variações (hover, fundo suave) saem do token:
`color-mix(in oklab, var(--color-primary) 85%, black)`.

---

## 2. Modo claro, escuro e sistema

- Três opções: **Claro**, **Escuro** e **Sistema** (padrão). Seletor no menu do
  usuário ou na barra do topo, sempre acessível.
- O tema é o atributo `data-theme` no `<html>`. Nunca alterne classes em
  componentes um por um.
- A escolha fica num cookie `theme` (`light` | `dark` | `system`, 1 ano,
  `SameSite=Lax`). O servidor lê o cookie e já renderiza o `<html>` com o
  atributo certo, para não piscar.
- Em `system`, um script inline no `<head>`, antes do CSS, resolve
  `prefers-color-scheme` e escuta a mudança:

```html
<script>
  (function () {
    var pref = document.cookie.match(/(?:^|; )theme=(\w+)/);
    var mode = pref ? pref[1] : "system";
    if (mode === "system") {
      mode = matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
    }
    document.documentElement.dataset.theme = mode;
  })();
</script>
```

- Teste toda tela nos dois modos. Imagens e logos com fundo próprio precisam de
  versão para o escuro (ou fundo `--color-surface` em volta).

---

## 3. Cores configuráveis pelo admin

O admin da empresa escolhe as cores da marca; o resto da paleta é fixo, para
manter contraste e legibilidade.

**O que é configurável:** `primary`, `accent` e `sidebar_bg`, cada um com valor
opcional para o modo escuro (se vazio, usa o do claro). Logo opcional.

**Onde guarda:** uma linha por empresa (tabela `company_branding` com
`company_id`; no Supabase com RLS, ver `supabase-multitenant`). Leitura para
todos da empresa; escrita só com a permissão de admin (`manage_branding`),
checada no servidor.

**Validação (no servidor, sempre):**

- Formato `^#[0-9a-fA-F]{6}$`, também como `CHECK` no banco. O valor vai para
  dentro de CSS: qualquer outra coisa é injeção.
- O texto sobre a cor (`*-fg`) é calculado ao salvar: branco ou
  `#0f172a`, o que tiver maior contraste. Não é escolha do admin.
- Recuse cores com contraste menor que 3:1 contra `--color-bg` do modo em que
  serão usadas, com mensagem clara ("Essa cor fica ilegível no modo escuro.
  Escolha uma mais clara.").

**Como aplica:** o servidor injeta as variáveis no layout raiz, depois do
`tokens.css`:

```html
<style>
  :root { --color-primary: #0e7490; --color-primary-fg: #ffffff; }
  [data-theme="dark"] { --color-primary: #22d3ee; --color-primary-fg: #0f172a; }
</style>
```

**Tela de configuração:** em Configurações > Aparência, só para admin, com
seletor de cor + campo hex, prévia ao vivo (botão, item ativo da sidebar e um
card, nos dois modos) e botão "Restaurar padrão".

---

## 4. Layout: módulos na barra lateral

A navegação entre módulos fica **sempre na barra lateral**. A barra do topo não
lista módulos; ela tem só: botão de menu (celular), título ou breadcrumb da
página, ações da página, seletor de tema e menu do usuário.

**Fonte única dos módulos:** um registro (`modules.ts`, `navigation.py`) com
`key`, `label`, `icon`, `href`, `permission` e `children` opcionais. A sidebar
é gerada dele e filtrada pelas permissões no servidor. Módulo sem permissão não
aparece (e a rota continua protegida no servidor).

| Largura | Comportamento |
|---------|---------------|
| ≥ 1024 px | Sidebar fixa de 16rem; recolhível para 4rem (só ícones, com tooltip). Estado no cookie `sidebar`. |
| < 1024 px | Sidebar escondida; o botão ☰ no topo abre como gaveta sobre o conteúdo, com fundo escurecido. |

- Gaveta fecha ao navegar, no `Esc` e ao tocar no fundo; prende o foco enquanto
  aberta e devolve o foco ao botão ao fechar.
- Item ativo pelo prefixo da rota, com `aria-current="page"` e destaque em
  `--color-primary`.
- Grupos com título quando houver mais de ~7 módulos. Rodapé da sidebar: nome
  da empresa, usuário e "Sair".
- Estrutura: `<aside>` com `<nav aria-label="Módulos">`, conteúdo em `<main>`.
  Só o `<main>` rola; sidebar e topo ficam fixos.

---

## 5. Filtros responsivos

Campos cortados ou saindo da tela vêm quase sempre de largura fixa, `flex` sem
quebra ou `min-width: auto` em grid/flex. A regra:

```css
.filters {
  display: grid;
  gap: 0.75rem;
  grid-template-columns: repeat(auto-fill, minmax(min(100%, 14rem), 1fr));
}
.filters > * { min-width: 0; }          /* deixa o campo encolher */
.filters :is(input, select, textarea) { width: 100%; }
.filters .field-wide { grid-column: span 2; } /* período, busca longa */
@media (max-width: 30rem) { .filters .field-wide { grid-column: auto; } }
```

- Nada de `width` fixo em px em campo de filtro. Nada de `white-space: nowrap`
  em label.
- Label sempre visível acima do campo. Placeholder não substitui label.
- Período (de/até) é um campo só com dois inputs que quebram para baixo no
  celular.
- **≥ 1024 px:** barra de filtros acima da lista com os 3 a 4 filtros mais
  usados e "Mais filtros" para o resto.
- **< 1024 px:** botão "Filtros (n)" com a contagem de ativos, abrindo um painel
  em tela cheia ou de baixo para cima; campos em uma coluna; "Aplicar" e
  "Limpar" fixos no rodapé do painel.
- Filtros ativos aparecem como chips removíveis acima da lista, com "Limpar
  tudo".
- Estado dos filtros na URL (`?status=open&from=2026-01-01`): dá para
  compartilhar, voltar no navegador e renderizar no servidor. Busca por texto
  com debounce de 300 ms.
- Selects com muitas opções (> 15) viram combobox com busca.

---

## 6. Listagens e tabelas no celular

- A página nunca rola na horizontal. Tabela larga fica dentro de um contêiner
  com `overflow-x: auto`, com a primeira coluna fixa (`position: sticky`).
- Abaixo de 768 px, listas principais viram cards (título, 2 a 3 dados, ação).
- Estado vazio com texto e ação ("Nenhuma venda encontrada. Limpar filtros"),
  carregamento com skeleton, erro com "Tentar de novo".
- Paginação ou "Carregar mais" sempre visível no fim da lista.

---

## 7. Formulários de criação e edição

### 7.1 Modal ou página própria

Telas de listagem (usuários, empresas, produtos...) **não** têm formulário de
cadastro fixo na página. O cabeçalho da lista tem um botão primário
**`Novo <entidade>`** ("Novo usuário", "Nova empresa") que abre o
formulário. Editar um item abre o **mesmo** formulário, já preenchido.

| Formulário | Onde abre |
|------------|-----------|
| Curto: até ~6–8 campos, sem upload de várias imagens, uma etapa | Modal (`<dialog>`) sobre a lista |
| Longo, com várias etapas, várias imagens ou seções (ex.: produto com fotos) | Página própria: `/<entidade>/new` e `/<entidade>/[id]/edit` |

- Um componente de formulário por entidade, usado para criar e editar (recebe o
  item ou nada). Título: "Novo produto" / "Editar produto"; botão: "Criar" /
  "Salvar".
- Na dúvida, ou se o formulário tende a crescer, use página própria.
- O modal de edição pode ter URL (`?edit=<id>` ou rota interceptada no Next.js)
  para abrir por link e fechar no "voltar" do navegador. Opcional, mas se
  existir, fechar o modal limpa o parâmetro.

### 7.2 Responsivo

| Largura | Comportamento |
|---------|---------------|
| ≥ 640 px | Modal centralizado, largura até 32rem (40rem se tiver 2 colunas), altura até 90vh; só o corpo rola. |
| < 640 px | Tela cheia (ou bottom sheet ocupando quase tudo). Cabeçalho com título e X no topo; rodapé com "Cancelar" e o botão de salvar **sempre visível**, fixo embaixo. |

Campos em uma coluna no celular. Nada de largura fixa em px (mesmas regras da
seção 5).

### 7.3 Acessibilidade

Prefira o `<dialog>` nativo aberto com `showModal()`: ele já dá fundo inerte,
`Esc` e camada no topo. Se usar uma biblioteca (Radix/shadcn `Dialog`, Headless
UI), ela tem que fazer o mesmo.

- Foco preso dentro do modal enquanto aberto; ao abrir, foco no primeiro campo.
- Fecha com `Esc` e com o botão X (`aria-label="Fechar"`).
- Ao fechar, o foco volta ao botão que abriu (guarde a referência e chame
  `focus()`; não dependa só do navegador).
- `aria-labelledby` apontando para o título; `aria-describedby` se houver texto
  de ajuda.
- Clique no fundo **não** fecha formulário (perde dados sem querer). Pode
  fechar o modal de confirmação.
- Animação de entrada respeita `prefers-reduced-motion`.

### 7.4 Comportamento

- **Salvar:** botão desabilitado e com "Salvando..." enquanto envia; um envio
  por vez.
- **Sucesso:** fecha o modal, atualiza a lista (revalidar/refetch, sem recarregar
  a página) e mostra um toast curto ("Usuário criado.", "Alterações salvas.")
  por ~4 s, com `role="status"`.
- **Erro de validação:** fica dentro do modal, abaixo de cada campo
  (`aria-invalid="true"` + `aria-describedby` para a mensagem), e o foco vai ao
  primeiro campo com erro. Erro geral (rede, permissão) num alerta no topo do
  modal (`role="alert"`). O modal nunca fecha com erro e nunca perde o que foi
  digitado.
- **Alterações não salvas:** se o formulário mudou, `Esc`, X ou "Cancelar"
  pedem confirmação: "Descartar alterações?" com "Continuar editando"
  (padrão) e "Descartar". Sem alterações, fecha direto.
- A validação é sempre repetida no servidor; a do cliente é só conforto.

### 7.5 Ações destrutivas e status

- Desativar, excluir, cancelar etc. **não** ficam no formulário de edição como
  botão comum: usam um modal de confirmação separado e pequeno
  (`role="alertdialog"`), com o nome do item, a consequência e o verbo no botão
  ("Desativar usuário", em `--color-danger`). Foco inicial em "Cancelar".
- Exclusão irreversível ou em massa pede digitar o nome do item ou
  "EXCLUIR".
- Prefira desativar a excluir quando o item tem histórico.
- Na lista, mostre o **status** do item como badge (Ativo / Inativo / Pendente),
  com texto, não só cor. Não mostre indicador genérico de "salvo": o retorno do
  salvamento é o toast.

### 7.6 Exemplo: HTML/CSS com os tokens

```html
<header class="list-header">
  <h1>Usuários</h1>
  <button class="btn btn-primary" data-open="user-dialog">Novo usuário</button>
</header>

<dialog id="user-dialog" class="form-dialog" aria-labelledby="user-dialog-title">
  <form method="dialog" class="form-dialog__form" novalidate>
    <header class="form-dialog__header">
      <h2 id="user-dialog-title">Novo usuário</h2>
      <button type="button" class="btn-icon" data-close aria-label="Fechar">✕</button>
    </header>
    <div class="form-dialog__body">
      <div role="alert" class="form-error" hidden></div>
      <label for="user-name">Nome</label>
      <input id="user-name" name="name" required aria-describedby="user-name-error">
      <p id="user-name-error" class="field-error" hidden></p>
      <!-- ... -->
    </div>
    <footer class="form-dialog__footer">
      <button type="button" class="btn" data-close>Cancelar</button>
      <button type="submit" class="btn btn-primary">Criar</button>
    </footer>
  </form>
</dialog>

<span class="badge badge-success">Ativo</span>
<span class="badge badge-muted">Inativo</span>
```

```css
.form-dialog {
  width: min(100% - 2rem, 32rem);
  max-height: 90vh;
  padding: 0;
  border: 1px solid var(--color-border);
  border-radius: 0.75rem;
  background: var(--color-surface);
  color: var(--color-text);
}
.form-dialog::backdrop { background: color-mix(in oklab, black 50%, transparent); }
.form-dialog__form { display: flex; flex-direction: column; max-height: inherit; }
.form-dialog__header,
.form-dialog__footer {
  display: flex; align-items: center; gap: 0.75rem; padding: 1rem 1.25rem;
}
.form-dialog__header { justify-content: space-between; border-bottom: 1px solid var(--color-border); }
.form-dialog__footer { justify-content: flex-end; border-top: 1px solid var(--color-border); }
.form-dialog__body { overflow-y: auto; padding: 1.25rem; display: grid; gap: 0.75rem; }
.field-error { color: var(--color-danger); font-size: 0.875rem; }
.form-error {
  padding: 0.75rem; border-radius: 0.5rem; color: var(--color-danger);
  background: color-mix(in oklab, var(--color-danger) 12%, var(--color-surface));
}
.btn-primary { background: var(--color-primary); color: var(--color-primary-fg); }
.btn-danger { background: var(--color-danger); color: var(--color-surface); }
.badge { padding: 0.125rem 0.5rem; border-radius: 999px; font-size: 0.75rem; }
.badge-success {
  color: var(--color-success);
  background: color-mix(in oklab, var(--color-success) 15%, var(--color-surface));
}
.badge-muted { color: var(--color-text-muted); background: var(--color-surface-muted); }

@media (max-width: 39.999rem) {          /* < 640 px: tela cheia */
  .form-dialog {
    width: 100%; max-width: none; height: 100dvh; max-height: none;
    margin: 0; border: 0; border-radius: 0;
  }
  .form-dialog__form { height: 100%; }
  .form-dialog__body { flex: 1; }
  .form-dialog__footer { padding-bottom: max(1rem, env(safe-area-inset-bottom)); }
  .form-dialog__footer .btn { flex: 1; }
}
@media (prefers-reduced-motion: no-preference) {
  .form-dialog[open] { animation: dialog-in 150ms ease-out; }
}
@keyframes dialog-in { from { opacity: 0; transform: translateY(0.5rem); } }
```

```js
// Abrir, devolver o foco e confirmar descarte de alterações
function setupFormDialog(dialog) {
  const form = dialog.querySelector("form");
  let opener = null;
  let dirty = false;

  form.addEventListener("input", () => { dirty = true; });

  async function requestClose() {
    if (dirty && !(await confirmDiscard())) return; // modal "Descartar alterações?"
    dialog.close();
  }

  dialog.addEventListener("cancel", (event) => { // Esc
    event.preventDefault();
    requestClose();
  });
  dialog.querySelectorAll("[data-close]").forEach((button) =>
    button.addEventListener("click", requestClose));
  dialog.addEventListener("close", () => {
    form.reset();
    dirty = false;
    opener?.focus();
  });

  return function open(trigger) {
    opener = trigger;
    dialog.showModal();
    form.querySelector("input, select, textarea")?.focus();
  };
}
```

`confirmDiscard()` abre o modal de confirmação da seção 7.5 e resolve `true`
se o usuário escolher "Descartar" (não use `window.confirm`). No Next.js, o mesmo padrão vira um componente client
`EntityFormDialog` com `useActionState` (seção 5 de `nextjs-app-router`): a
server action devolve `{ ok }` ou `{ fieldErrors, error }`; com `ok`, o
componente fecha, chama `router.refresh()` (a action já fez `revalidatePath`)
e dispara o toast. Nos templates Django, o `<dialog>` acima com o formulário
enviado por `fetch`; a resposta 400 traz os erros por campo para renderizar
dentro do modal.

---

## 8. Acessibilidade e acabamento

- Contraste WCAG AA: 4.5:1 para texto, 3:1 para ícones e bordas de campo, nos
  dois modos.
- Foco visível em tudo que é clicável:
  `outline: 2px solid var(--color-focus); outline-offset: 2px`.
- Alvo de toque mínimo 40×40 px. Fonte base 16 px nos inputs (evita zoom no iOS).
- Respeite `prefers-reduced-motion` nas animações de gaveta e painel.
- Botão de ícone sem texto tem `aria-label` em português.

---

## 9. Implantando num projeto

Ordem para um projeto novo ou que ainda não segue o padrão:

1. `tokens.css` (seção 1) e, se houver Tailwind, o `@theme` com `--color-*: initial`.
2. Tema: leitura do cookie no layout raiz, script do `<head>` e seletor.
3. `company_branding`: migration/model, permissão, tela de Aparência e injeção
   das variáveis no layout.
4. App shell: registro de módulos, sidebar, topo e gaveta do celular.
5. Componente de filtros reutilizável (grid, painel no celular, chips, URL).
6. Componentes de formulário: `FormDialog`, `ConfirmDialog`, toast e badge de
   status (seção 7).
7. Troque cores fixas das telas existentes por tokens (`grep -rE
   "#[0-9a-fA-F]{3,6}|bg-(red|blue|gray|slate)-"` ajuda a achar).

Onde cada peça fica:

| Stack | Tema e branding no layout | Registro de módulos |
|-------|---------------------------|---------------------|
| Next.js | `app/layout.tsx` lê `cookies()` e o branding da empresa (Server Component) | `src/config/modules.ts` |
| Django templates | context processor `ui_context` (tema do cookie + branding) usado no `base.html` | `core/navigation.py` |
| SPA (React/Vue) | `index.html` com o script do `<head>`; branding de um endpoint no boot | `src/config/modules.ts` |

---

## Checklist de revisão de UI

- [ ] Nenhuma cor fixa em componente; só tokens
- [ ] Tela conferida no claro e no escuro, sem piscar ao carregar
- [ ] Cores do admin validadas no servidor (hex + contraste) e escritas só com permissão
- [ ] Módulos só na sidebar, vindos do registro e filtrados por permissão
- [ ] Gaveta do celular abre, fecha com `Esc`/fundo/navegação e prende o foco
- [ ] Filtros em grid com `min-width: 0`, sem largura fixa, label visível
- [ ] Filtros no celular em painel com "Aplicar"/"Limpar"; estado na URL
- [ ] Sem rolagem horizontal da página em 360, 390, 768, 1024 e 1440 px
- [ ] Listagem sem formulário fixo; "Novo <entidade>" no cabeçalho abre o modal
- [ ] Criar e editar usam o mesmo formulário; formulário longo em página própria
- [ ] Modal com foco preso, `Esc` e X, foco devolvido, `aria-labelledby`
- [ ] No celular (< 640 px) modal em tela cheia com o botão de salvar visível
- [ ] Sucesso fecha, atualiza a lista e mostra toast; erros ficam junto dos campos
- [ ] Fechar com alterações não salvas pede confirmação
- [ ] Desativar/excluir com modal de confirmação separado; status em badge na lista
- [ ] Foco visível, contraste AA, `aria-label` em botões de ícone

---

## Referências

- [WAI-ARIA APG: Dialog (Modal) Pattern](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/)
- [WAI-ARIA APG: Alert and Message Dialogs Pattern](https://www.w3.org/WAI/ARIA/apg/patterns/alertdialog/)
- [MDN: `<dialog>`](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/dialog)
- [MDN: `HTMLDialogElement`](https://developer.mozilla.org/en-US/docs/Web/API/HTMLDialogElement) (`showModal()`, evento `cancel`)
