---
name: django-settings-and-env
description: >
  OBRIGATÓRIO para qualquer tarefa envolvendo settings, variáveis de ambiente
  ou logging em projetos JSM. Consulte SEMPRE ao criar ou editar settings.py,
  adicionar variáveis de ambiente, configurar integrações externas ou escrever
  qualquer instrução de log. Use também ao detectar os.getenv fora de
  settings.py, variáveis críticas sem getenv_or_raise_exception, logging com
  f-string, logger.error() dentro de except, ou ausência de RedactingFilter.
  Nunca escreva logging ou configuração de env sem consultar esta skill.
---

# Django Settings & Env — Convenções JSM

## 1. `os.getenv` exclusivamente em `settings.py`

Nenhuma chamada a `os.getenv` fora de `settings.py`. Esta é uma regra arquitetural
— configurações de ambiente são injetadas via settings, não lidas diretamente
de qualquer módulo.

```python
# ✅ correto — em settings.py
NECROPOLIS_HOST = os.getenv("NECROPOLIS_HOST")

# ❌ errado — em qualquer outro arquivo
import os
host = os.getenv("NECROPOLIS_HOST")
```

Se um módulo precisa de um valor de configuração, importe de `django.conf.settings`:

```python
# ✅ correto — em qualquer módulo fora de settings.py
from django.conf import settings

host = settings.NECROPOLIS_HOST
```

---

## 2. Variáveis obrigatórias: use `getenv_or_raise_exception`

Variáveis críticas devem usar `getenv_or_raise_exception` — garante falha rápida
no startup, não em runtime.

```python
# ✅ correto — falha no startup se não definida
from support.django_helpers import getenv_or_raise_exception

NECROPOLIS_HOST = getenv_or_raise_exception("NECROPOLIS_HOST")
PENTAGON_DESTINATION = getenv_or_raise_exception("PENTAGON_DESTINATION")
DATABASE_URL = getenv_or_raise_exception("DATABASE_URL")

# ❌ frágil — retorna None silenciosamente
NECROPOLIS_HOST = os.getenv("NECROPOLIS_HOST")
```

**Critério:** se a aplicação não funciona sem a variável → `getenv_or_raise_exception`.
Se tem default razoável → `os.getenv("VAR", "default")`.

---

## 3. Proteção de PII nos logs: `RedactingFilter`

Configure `RedactingFilter` para redigir dados sensíveis automaticamente.
Campos protegidos por padrão: `cpf`, `email`, `birthday`, `phone`.

```python
# settings.py
LOGGING = {
    "version": 1,
    "filters": {
        "redacting": {
            "()": "apps.core.logging.RedactingFilter",
        },
    },
    "handlers": {
        "console": {
            "class": "logging.StreamHandler",
            "filters": ["redacting"],
        },
    },
    "root": {
        "handlers": ["console"],
        "level": "INFO",
    },
}
```

Nunca logue campos de PII diretamente — mesmo em desenvolvimento.

---

## 4. Logging: regras completas

```python
# ✅ correto — declaração no topo do módulo
import logging
logger = logging.getLogger(__name__)

# ✅ parametrizado com %s
logger.info("Processando pagamento %s para usuário %s", payment_id, user_id)

# ✅ exceções: use logger.exception() — captura exc_info automaticamente
try:
    process_payment(payment_id)
except PaymentError:
    logger.exception("Falha ao processar pagamento %s", payment_id)
    # não passe a exceção como %s — ela já é capturada pelo exception()

# ✅ listas grandes: nunca logue a lista completa
logger.info("Primeiro item: %s (total: %d).", items[0], len(items))

# ❌ errado — f-string no logging
logger.info(f"Processando pagamento {payment_id}")

# ❌ errado — concatenação
logger.info("Processando " + str(payment_id))

# ❌ errado — logging direto sem getLogger
logging.info("mensagem")

# ❌ errado — passar exceção como %s
except PaymentError as e:
    logger.error("Falha: %s", e)  # use logger.exception() em vez disso

# ❌ crítico — importação errada
from pip._internal.utils import logging
```

---

## 5. Organização de settings por ambiente

```
settings/
    base.py       # configurações comuns
    local.py      # desenvolvimento local
    staging.py    # staging
    production.py # produção
```

Ou um único `settings.py` com blocos condicionais por `ENVIRONMENT`.
Nunca duplique settings inteiros entre ambientes.

---

## Checklist de revisão de settings/env

- [ ] Nenhum `os.getenv` fora de `settings.py`
- [ ] Variáveis críticas usam `getenv_or_raise_exception`
- [ ] Variáveis com default usam `os.getenv("VAR", "default")`
- [ ] `RedactingFilter` configurado no LOGGING
- [ ] Nenhum dado de PII logado diretamente
- [ ] Todo módulo usa `logger = logging.getLogger(__name__)` no topo
- [ ] Logging parametrizado com `%s` — sem f-string ou concatenação
- [ ] `logger.exception()` dentro de `except` — não `logger.error("... %s", e)`
- [ ] Listas grandes: loga apenas primeiro item + total
- [ ] Nenhuma importação de `logging` via `pip._internal` ou similar
