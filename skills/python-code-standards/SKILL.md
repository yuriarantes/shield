---
name: python-code-standards
description: >
  OBRIGATÓRIO para qualquer código Python escrito ou revisado em projetos JSM.
  Consulte SEMPRE antes de escrever qualquer função, método ou módulo Python.
  Use também ao detectar f-strings em qualquer contexto, .format() em strings,
  funções sem type hints, imports desorganizados ou órfãos, commits sem
  confirmação do usuário, ou mensagens de commit com linhas acima de 100
  caracteres. Esta skill se aplica a TODO código Python — sem exceções.
---

# Python Code Standards — JSM

## 1. Type hints: obrigatórios em toda função

Todo parâmetro e retorno de função criada ou modificada deve ter type hint.
Use `from typing import Any` quando o tipo for genuinamente dinâmico.

```python
# ✅ correto
def get_active_campaigns(user: User, limit: int = 10) -> list[Campaign]:
    return Campaign.active.filter(owner=user)[:limit]

def process_payment(payment_id: str) -> None:
    ...

# ❌ errado — sem type hints
def get_active_campaigns(user, limit=10):
    ...
```

Para modelos Django, use o tipo diretamente — não `Any`:

```python
# ✅ correto
def notify_user(user: RetailStore) -> None: ...

# ❌ desnecessariamente genérico
def notify_user(user: Any) -> None: ...
```

---

## 2. Formatação de strings: nunca f-strings ou `.format()`

Esta é uma restrição da JSM e padrão pessoal. Três contextos com regras distintas:

### Logging — sempre `%s` como argumento separado

```python
# ✅ correto
logger.info("Processando pagamento %s para usuário %s", payment_id, user_id)
logger.error("Falha ao processar campanha %s", campaign_id)

# ❌ errado
logger.info(f"Processando pagamento {payment_id}")
logger.info("Processando pagamento %s" % payment_id)  # pré-formata antes de logar
```

### Templates de settings/constantes — use `.replace()` com placeholders nomeados

```python
# ✅ correto — template vem de settings ou constante
message = settings.WELCOME_MESSAGE.replace("{employee_name}", name)
url = settings.CALLBACK_URL.replace("{transaction_id}", transaction_id)

# ❌ errado
message = f"Bem-vindo, {name}!"
message = settings.WELCOME_MESSAGE.format(employee_name=name)
```

### Construção de strings no código — use operador `%`

```python
# ✅ correto
url = "%s/employees/%s" % (settings.ISHTAR_HOST, cpf)
label = "Campanha %s - %s" % (campaign.id, campaign.name)

# ❌ errado
url = f"{settings.ISHTAR_HOST}/employees/{cpf}"
url = "{}/employees/{}".format(settings.ISHTAR_HOST, cpf)
```

---

## 3. Organização de imports

Ordem obrigatória, separada por linha em branco:

```python
# 1. stdlib
import logging
import os
from typing import Any
from uuid import UUID

# 2. third-party
from django.conf import settings
from django.db import models
from rest_framework import serializers, status

# 3. local
from apps.core.models import StandardModelMixin
from apps.payment.typing import PaymentData
```

**Após qualquer remoção de código:** limpe imports órfãos imediatamente.
Um import não utilizado é erro — não deixe para depois.

---

## 4. Python moderno: use features ≥ 3.12

```python
# ✅ union types com | (Python 3.10+)
def get_user(id: str | UUID) -> User | None: ...

# ✅ match statement para múltiplos casos (Python 3.10+)
match payment.status:
    case PaymentStatus.PENDING:
        process_pending(payment)
    case PaymentStatus.APPROVED:
        notify_approval(payment)
    case _:
        logger.warning("Status inesperado: %s", payment.status)

# ✅ list/dict generics sem importar do typing (Python 3.9+)
def get_ids() -> list[str]: ...
def get_map() -> dict[str, int]: ...
```

---

## 5. Regras de commit

**Nunca commite sem autorização explícita do usuário.**
Sempre mostre a mensagem planejada e aguarde confirmação antes de rodar `git commit`.

```
# formato
<tipo>(<escopo>): <resumo em até 72 caracteres>

<corpo — opcional, linhas de até 100 caracteres>
- bullet point para mudança 1
- bullet point para mudança 2
  continuação longa quebrada aqui se necessário

# tipos comuns
feat:     nova funcionalidade
fix:      correção de bug
refactor: refatoração sem mudança de comportamento
test:     adição ou correção de testes
chore:    manutenção, deps, configuração
docs:     documentação
```

```bash
# ✅ correto
feat(payment): add bulk payment processing with outbox events

- implement PaymentManager.bulk_create_with_events
- ensure Published objects are created within the same transaction
- add integration tests for bulk creation flow

# ❌ errado — linha do corpo muito longa (commitlint rejeita > 100 chars)
feat(payment): add bulk payment processing with outbox events

- implement PaymentManager.bulk_create_with_events to ensure atomicity between payment persistence and event publishing
```

---

## 6. Checklist pré-commit

Antes de declarar uma implementação como pronta:

- [ ] Todos os imports organizados (stdlib → third-party → local)
- [ ] Nenhum import órfão após remoções
- [ ] Type hints em todos os parâmetros e retornos de funções novas/modificadas
- [ ] Nenhuma f-string em todo o código adicionado
- [ ] Nenhum `.format()` em todo o código adicionado
- [ ] Logging usa `%s` como argumento separado — nunca pré-formatado
- [ ] `pre-commit run --files <arquivos-modificados>` executado e passando
- [ ] Testes rodando: `docker compose run integration-tests pytest <path> -vv`
- [ ] Mensagem de commit mostrada ao usuário **antes** de commitar

---

## 7. Proibições Python clássicas

### Sem `bare except:`

```python
# ✅ correto — captura exceção específica
try:
    process_payment(payment_id)
except PaymentError:
    logger.exception("Falha ao processar pagamento %s", payment_id)

# ✅ aceitável quando realmente necessário — mas documente o motivo
try:
    risky_operation()
except Exception:
    logger.exception("Erro inesperado em risky_operation")

# ❌ proibido — captura tudo incluindo SystemExit, KeyboardInterrupt
try:
    process_payment(payment_id)
except:
    logger.exception("Falha")
```

### Sem mutable default arguments

```python
# ✅ correto
def process_items(items: list | None = None) -> None:
    if items is None:
        items = []
    ...

# ❌ bug clássico — a lista é compartilhada entre todas as chamadas
def process_items(items: list = []) -> None:
    ...
```

### Sem hardcoded secrets ou credenciais

```python
# ✅ correto — sempre via settings
from django.conf import settings
api_key = settings.NECROPOLIS_API_KEY

# ❌ proibido — nunca no código
api_key = "sk-1234567890abcdef"
db_password = "minha_senha_secreta"
```

Secrets pertencem a variáveis de ambiente, lidas exclusivamente em `settings.py`
via `getenv_or_raise_exception`. Veja a skill `django-settings-and-env`.
