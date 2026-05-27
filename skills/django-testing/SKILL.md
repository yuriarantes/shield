---
name: django-testing
description: >
  OBRIGATÓRIO para qualquer tarefa envolvendo testes em projetos JSM.
  Consulte SEMPRE antes de criar ou editar testes, fixtures, factories ou
  mocks. Use também ao detectar uso de django.test.TestCase, Model.objects.create()
  em testes, reverse() em testes, status codes como inteiros raw nos asserts,
  builders duplicados entre arquivos, ou testes sem isolamento de banco.
  Nunca escreva testes sem consultar esta skill.
---

# Django Testing — Convenções JSM

## 1. pytest, não `django.test.TestCase`

Todo teste usa pytest puro com `@pytest.mark.django_db`.
Nunca use `django.test.TestCase` — viola a convenção do projeto.

```python
# ✅ correto
import pytest

@pytest.mark.django_db
def test_campaign_is_created_with_pending_status(setup_campaign):
    assert setup_campaign.status == CampaignStatus.PENDING

# ❌ errado
from django.test import TestCase

class TestCampaign(TestCase):
    def test_campaign_is_created(self):
        ...
```

Para testes que precisam de transação (ex: atomicidade do Outbox):
`@pytest.mark.django_db(transaction=True)`

---

## 2. `model_bakery`: `baker.make` e `baker.prepare`

```python
from model_bakery import baker

# cria e salva no banco
campaign = baker.make("engine.Campaign", status=CampaignStatus.ACTIVE)

# cria sem salvar (testes unitários puros)
campaign = baker.prepare("engine.Campaign", status=CampaignStatus.ACTIVE)

# lista de objetos
campaigns = baker.make("engine.Campaign", _quantity=3)
```

Nunca use `Model.objects.create()` em testes — use `baker.make`.
Nunca instancie `Model(...)` sem salvar — use `baker.prepare`.

---

## 3. Builders reutilizáveis em `tests/utils.py`

Funções de setup reutilizáveis ficam em `tests/utils.py`.

```python
# tests/utils.py

def setup_campaign_receipt(
    status: str = CampaignReceiptStatus.PENDING,
    **kwargs,
) -> CampaignReceipt:
    campaign = baker.make("engine.Campaign", is_active=True)
    receipt = baker.make("engine.PurchaseReceipt", **kwargs)
    return baker.make(
        "engine.CampaignReceipt",
        campaign=campaign,
        purchase_receipt=receipt,
        status=status,
    )
```

---

## 4. Fixtures em `conftest.py`: apenas para setup compartilhado

```python
# tests/conftest.py

@pytest.fixture
def active_campaign():
    return baker.make("engine.Campaign", is_active=True)

@pytest.fixture
def authenticated_client() -> tuple:
    client = APIClient()
    user = baker.make("users.User")
    client.force_authenticate(user=user)
    return client, user
```

---

## 5. URLs hardcoded — nunca `reverse()`

```python
# ✅ correto
CAMPAIGN_URL = "/api/v1/campaigns/"
CAMPAIGN_DETAIL_URL = "/api/v1/campaigns/{id}/"

# ❌ errado
CAMPAIGN_URL = reverse("campaign-list")
```

---

## 6. Status codes: sempre semânticos, nunca inteiros raw

```python
from rest_framework import status

# ✅ correto
assert response.status_code == status.HTTP_200_OK
assert response.status_code == status.HTTP_201_CREATED
assert response.status_code == status.HTTP_404_NOT_FOUND

# ❌ errado
assert response.status_code == 200
assert response.status_code == 404
```

---

## 7. Executar testes via Docker

```bash
# rodar todos os testes
docker compose run integration-tests pytest -vv

# rodar arquivo específico
docker compose run integration-tests pytest tests/integration/engine/test_views.py -vv

# rodar teste específico
docker compose run integration-tests pytest tests/integration/engine/test_views.py::test_list_campaigns -vv
```

---

## 8. Mocks de serviços externos

```python
@pytest.mark.django_db
def test_payment_is_approved(mocker, setup_payment):
    mocker.patch(
        "apps.payment.services.necropolis_client.approve",
        return_value={"status": "approved"},
    )
    result = approve_payment(setup_payment.id)
    assert result.status == PaymentStatus.APPROVED
```

Mocke no nível do módulo que usa o cliente, não no cliente em si.
Nunca faça chamadas reais a APIs externas em testes.

---

## 9. Nomenclatura de testes

```python
# padrão: test_<o_que_testa>_<condicao_ou_resultado_esperado>

def test_campaign_returns_404_when_not_found(): ...
def test_payment_is_approved_when_necropolis_returns_success(): ...
def test_consumer_skips_processing_when_receipt_is_rejected(): ...
```

---

## 10. Estrutura de diretórios

```
tests/
    conftest.py
    utils.py
    unit/
        test_validators.py
        test_serializers.py
    integration/
        engine/
            test_views.py
            test_pubsub/
        payment/
            test_cronjob.py
```

---

## Checklist de revisão de testes

- [ ] pytest puro — sem `django.test.TestCase`
- [ ] `@pytest.mark.django_db` em todos os testes que tocam o banco
- [ ] `baker.make` / `baker.prepare` — não `Model.objects.create`
- [ ] Builders reutilizáveis em `tests/utils.py`
- [ ] Fixtures compartilhadas em `conftest.py`
- [ ] URLs hardcoded — sem `reverse()`
- [ ] Status codes com `status.HTTP_*` — sem inteiros raw
- [ ] Serviços externos mockados com `mocker.patch`
- [ ] Testes rodados via Docker antes de commitar
- [ ] Nome do teste descreve comportamento esperado
