---
name: django-patterns
description: >
  OBRIGATÓRIO para qualquer tarefa envolvendo eventos, mensageria ou padrões
  arquiteturais avançados em projetos JSM. Consulte SEMPRE ao implementar
  Outbox Pattern, STOMP/RabbitMQ, cronjobs, consumers pubsub ou integrações
  com APIs externas. Use também ao detectar bulk_create em models com @publish
  sem garantia de eventos, if/elif em consumers em vez de pipeline declarativo,
  cronjobs sem BaseProcessor, ou dicts sem TypedDict para respostas externas.
  Nunca implemente eventos ou mensageria sem consultar esta skill.
---

# Django Patterns — Convenções JSM

## 1. Outbox Pattern com `django-outbox-pattern`

Use o decorator `@publish` para garantir atomicidade entre persistência e
publicação de eventos. O evento só é publicado se a transação commitar.

```python
from django_outbox_pattern.decorators import publish

@publish([Config(destination="/topic/payment.created")])
class Payment(StandardModelMixin):
    amount = models.DecimalField(...)
    status = models.CharField(choices=PaymentStatus.choices, ...)
```

### Outbox em `bulk_create` / `bulk_update`

O decorator `@publish` não cobre bulk operations automaticamente.
Use o Manager para construir objetos `Published` manualmente:

```python
# apps/payment/managers.py
class PaymentManager(models.Manager):
    def bulk_create_with_events(self, payments: list) -> list:
        created = self.bulk_create(payments)
        Published.objects.bulk_create([
            Published(
                destination="/topic/payment.created",
                body=serialize_payment(p),
            )
            for p in created
        ])
        return created
```

**Regra:** nunca use `bulk_create`/`bulk_update` em models com `@publish` sem
garantir a publicação dos eventos manualmente.

---

## 2. STOMP com `django-stomp`

Para mensageria via RabbitMQ/STOMP, use `django-stomp` seguindo o padrão
publisher/consumer do projeto.

```python
# publisher
from django_stomp.services.producer import do_inside_transaction

def publish_payment_event(payment_id: str, status: str) -> None:
    do_inside_transaction(
        destination="/topic/payment.status",
        body={"payment_id": payment_id, "status": status},
    )
```

**Quando usar Outbox vs STOMP:**
- **Outbox**: quando precisa de atomicidade com o banco — o evento só é enviado se a transação commitar
- **STOMP direto**: para eventos sem necessidade de atomicidade com DB, ou comunicação síncrona

---

## 3. Pipeline declarativo de validações (consumers pubsub)

Consumers declaram validações como tuplas de funções puras.

```python
# apps/engine/pubsub/consumer.py

GLOBAL_VALIDATIONS = (
    validate_if_purchase_receipt_status_details_was_rejected,
    validate_if_payload_has_sender_identifier,
    validate_if_campaign_is_active,
)

class PurchaseReceiptConsumer:
    def process(self, payload: dict) -> None:
        for validate in GLOBAL_VALIDATIONS:
            validate(payload)
        self._handle(payload)
```

```python
# apps/engine/pubsub/validators.py — funções puras e testáveis

def validate_if_payload_has_sender_identifier(payload: dict) -> None:
    if not payload.get("sender_identifier"):
        raise ValidationError("sender_identifier ausente no payload")
```

Adicionar validação = adicionar função à tupla. O consumer nunca muda.

---

## 4. Strategy Pattern em cronjobs

```python
# apps/payment/cronjob/common.py

class BaseProcessor(ABC):
    @abstractmethod
    def _process(self, receipt: CampaignReceipt) -> None:
        ...

class BasePaymentCronjob:
    def __init__(self, processor: BaseProcessor) -> None:
        self._processor = processor

    def run(self) -> None:
        for receipt in self.get_queryset():
            self._processor._process(receipt)

    def get_queryset(self) -> QuerySet:
        return (
            CampaignReceipt.objects
            .select_related("campaign", "purchase_receipt")
            .filter(status=CampaignReceiptStatus.PENDING)
        )
```

O cronjob orquestra, o processor executa. Nunca coloque lógica de negócio no `run()`.

### Cache de queries no cronjob

```python
class ProcessorCache:
    def __init__(self) -> None:
        self._users: dict[str, User] = {}

    def get_user(self, user_id: str) -> User:
        if user_id not in self._users:
            self._users[user_id] = User.objects.get(id=user_id)
        return self._users[user_id]
```

---

## 5. TypedDict para contratos de APIs externas

```python
# apps/payment/typing.py

from typing import TypedDict

class PaymentData(TypedDict):
    transaction_id: str
    amount: str
    status: str
    created_at: str

class EmployeeStoreDataResponse(TypedDict):
    employee_id: str
    store_code: str
    is_eligible: bool
```

```python
def fetch_employee_data(cpf: str) -> EmployeeStoreDataResponse:
    response = requests.get("%s/employees/%s" % (settings.ISHTAR_HOST, cpf))
    return response.json()
```

---

## 6. Quando usar cada padrão

| Situação | Padrão |
|----------|--------|
| Model emite evento ao ser salvo | Outbox com `@publish` |
| Bulk operations com eventos | Manager + `Published.bulk_create` |
| Evento sem atomicidade com DB | STOMP direto |
| Consumer com múltiplas regras | Pipeline declarativo |
| Cronjob com variantes de processamento | Strategy com `BaseProcessor` |
| Integração com API externa | `TypedDict` para o contrato |

---

## Checklist de revisão

- [ ] Models com eventos usam `@publish`
- [ ] Bulk operations com `@publish` garantem eventos via Manager
- [ ] Escolha entre Outbox e STOMP é intencional e documentada
- [ ] Consumer declara validações como tupla de funções puras
- [ ] Validadores são funções puras em `validators.py`
- [ ] Cronjobs usam `BaseProcessor` abstrato
- [ ] `get_queryset()` do cronjob usa `select_related`
- [ ] Respostas de APIs externas têm `TypedDict` em `typing.py`
- [ ] Todos os métodos têm type hints
