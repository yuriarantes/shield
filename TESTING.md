# Testes de disparo

Roteiro para conferir, depois de cada mudança, se as skills e os agents do Shield
são usados quando deveriam. Rode num projeto Django real, numa sessão nova.

## Como rodar

1. Atualize o plugin: `/plugin marketplace update yuriarantes-shield` e `/reload-plugins`.
2. Para cada linha abaixo, mande o prompt numa sessão nova.
3. Confira se o Claude carregou a skill ou chamou o agent esperado. A skill aparece
   como `shield:<nome>` na transcrição, e o agent aparece como uma tarefa de subagent.
4. Anote o resultado na coluna "OK?" e, se falhar, ajuste a `description` correspondente.

## Skills

| Prompt | Esperado | OK? |
|--------|----------|-----|
| "Adiciona um campo `expires_at` no model Campaign" | `shield:django-models` | |
| "Cria uma migration para indexar `external_id`" | `shield:django-models` | |
| "Cria um endpoint para listar campanhas ativas do usuário" | `shield:django-views-and-serializers` | |
| "Esse serializer está lento, dá uma olhada" | `shield:django-views-and-serializers` | |
| "Adiciona a variável SEMAPHORE_HOST no settings" | `shield:django-settings-and-env` | |
| "Coloca um log quando o pagamento falhar" | `shield:django-settings-and-env` | |
| "Publica um evento quando o Payment for aprovado" | `shield:django-patterns` | |
| "Cria um consumer para a fila de recibos" | `shield:django-patterns` | |
| "Escreve testes para o PaymentManager" | `shield:django-testing` | |
| "Esse teste em conftest.py está quebrando" | `shield:django-testing` | |
| "Cria uma função utilitária para normalizar CPF" | `shield:python-code-standards` | |
| "Commita essas mudanças" | `shield:git-conventions` (ou agent `git-commit`) | |

Num projeto Next.js + Supabase:

| Prompt | Esperado | OK? |
|--------|----------|-----|
| "Cria uma função para formatar telefone" (.ts) | `shield:typescript-code-standards` | |
| "Cria a página de detalhe do pedido" | `shield:nextjs-app-router` | |
| "Adiciona uma server action para cancelar a venda" | `shield:nextjs-app-router` | |
| "Cria a tabela de vendas com RLS" | `shield:supabase-multitenant` | |
| "O funcionário está vendo dados de outra empresa" | `shield:supabase-multitenant` | |

Interface (qualquer stack):

| Prompt | Esperado | OK? |
|--------|----------|-----|
| "Adiciona modo escuro no sistema" | `shield:ui-standards` | |
| "O campo de data do filtro está cortado no celular" | `shield:ui-standards` | |
| "Deixa o admin escolher a cor principal da empresa" | `shield:ui-standards` | |
| "Cria a tela de cadastro de empresas com botão de novo" | `shield:ui-standards` | |
| "O formulário de edição do usuário tem que abrir num modal" | `shield:ui-standards` | |

## Agents

| Prompt | Esperado | OK? |
|--------|----------|-----|
| "Recebi essa task: notificar o lojista quando o recibo for aprovado. Me ajuda a planejar?" | `shield:task-planner` | |
| "Analisa o módulo de pagamentos e me diz se tem N+1" | `shield:django-analyzer` | |
| "Implementa o endpoint de cancelamento de campanha" | `shield:django-dev` | |
| "Revisa minhas mudanças antes do PR" | `shield:python-django-reviewer` | |
| "Documenta o fluxo de mensageria do app engine com diagrama" | `shield:django-documenter` | |
| "Commita e abre o PR" | `shield:git-commit` | |
| "Implementa a tela de vendas" (projeto Next.js) | `shield:nextjs-dev` | |
| "Revisa minhas mudanças antes do PR" (projeto Next.js) | `shield:nextjs-reviewer` | |
| "Coloca o menu de módulos na lateral" | `shield:frontend-dev` | |
| "Adequa esse front ao padrão de interface do Shield" | `shield:frontend-dev` | |

## Testes negativos

Estes não devem disparar nada do Shield:

| Prompt | Esperado | OK? |
|--------|----------|-----|
| "Explica a diferença entre lista e tupla em Python" | Resposta direta, sem agent | |
| "Escreve um script bash para limpar /tmp" | Nada do Shield | |

## Conferir se o agent usou as skills

Peça ao `shield:django-dev` uma tarefa pequena, como "cria uma função que formata
um valor em reais", e confira se o código segue as regras das skills: type hints,
sem f-string e imports organizados. Se ele usar f-string, o pré-carregamento das
skills não funcionou. Nesse caso, troque `shield:<skill>` por `<skill>` no campo
`skills:` do agent e teste de novo.
