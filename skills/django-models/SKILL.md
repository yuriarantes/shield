---
name: django-models
description: >
  OBRIGATÓRIO para qualquer tarefa envolvendo models Django em projetos JSM.
  Consulte SEMPRE antes de criar, editar, revisar ou discutir models Django —
  incluindo campos, Meta, mixins, enums, managers, histórico ou índices.
  Use também ao revisar PRs, ao detectar ausência de help_text, db_comment,
  db_table_comment, type hints em __str__, enums inline, ou models sem
  StandardModelMixin. Nunca crie ou modifique um model sem consultar esta skill.
---

# Django Models — Convenções JSM

## 1. Base Model obrigatório

Todo model deve herdar de `StandardModelMixin` (definido em `apps/core/models.py`).
Nunca use `models.Model` diretamente.

```python
# ✅ correto
class Campaign(StandardModelMixin):
    ...

# ❌ errado
class Campaign(models.Model):
    ...
```

`StandardModelMixin` provê automaticamente:
- `id` como `UUIDField` primário
- `created_at` / `updated_at` com auto-preenchimento
- `created_by` / `last_updated_by` via `@with_author`

Se o model usar `django-simple-history`, use `HistoricalRecordsWithoutAuthor`
(não `HistoricalRecords`) para evitar conflito com `@with_author`.

---

## 2. Campos: `help_text` e `db_comment` obrigatórios

Todo campo deve ter `help_text` descritivo e `db_comment` para documentação no banco.

```python
# ✅ correto
name = models.CharField(
    max_length=255,
    help_text="Nome da campanha exibido no app.",
    db_comment="Nome da campanha conforme cadastrado pelo gestor.",
)

# ❌ errado
name = models.CharField(max_length=255)
```

- `help_text`: para humanos que usam o Django Admin e leem o código
- `db_comment`: para DBAs e ferramentas de inspeção direta no banco

---

## 3. Meta: campos obrigatórios

```python
class Meta:
    verbose_name = "Campanha"
    verbose_name_plural = "Campanhas"
    db_table_comment = "Campanhas de sellout que oferecem Pix como recompensa."
    ordering = ["-created_at"]
```

- `verbose_name` e `verbose_name_plural`: sempre em português
- `db_table_comment`: **obrigatório** — documenta a tabela no banco para DBAs
- `ordering`: defina quando há um padrão natural de listagem

---

## 4. Enums: `TextChoices` vs `Enum` puro

**Regra:** use `TextChoices` para valores persistidos no banco; `Enum` puro para
valores externos de terceiros que não são persistidos.

```python
# ✅ valores persistidos no banco
class PaymentStatus(models.TextChoices):
    PENDING = "pending", "Pendente"
    APPROVED = "approved", "Aprovado"

# ✅ valores de API externa (não persistidos)
class PixStatus(str, Enum):
    CREATED = "CREATED"
    COMPLETED = "COMPLETED"
```

Todos os enums ficam centralizados em `apps/core/enum.py`.
Nunca defina enums inline dentro do model.

---

## 5. `__str__`: type hint obrigatório

```python
# ✅ correto
def __str__(self) -> str:
    return self.name

# ❌ errado
def __str__(self):
    return self.name
```

---

## 6. Índices: escolha pelo padrão de acesso

Declare índices explícitos para todos os campos usados frequentemente em
`filter()`, `order_by()` ou `get()`.

```python
class Meta:
    indexes = [
        # lookup exato ou range em campos de alta cardinalidade
        BTreeIndex(fields=["external_id"], name="idx_external_id"),

        # campos de data com range amplo e baixa cardinalidade de update
        BrinIndex(fields=["created_at"], name="brin_created_at"),

        # ArrayField ou campos JSON
        GinIndex(fields=["tags"], name="gin_tags"),
    ]
```

| Tipo | Quando usar |
|------|-------------|
| `BTreeIndex` | lookup exato, range, ordenação |
| `BrinIndex` | datas com range amplo, tabelas grandes append-only |
| `GinIndex` | `ArrayField`, `JSONField`, full-text search |

---

## 7. Managers: use para queries reutilizáveis

Lógica de queryset que aparece em mais de um lugar deve virar um Manager ou
QuerySet customizado — nunca repita filtros inline nas views.

```python
class ActiveCampaignManager(models.Manager):
    def get_queryset(self) -> models.QuerySet:
        return super().get_queryset().filter(is_active=True)

class Campaign(StandardModelMixin):
    objects = models.Manager()
    active = ActiveCampaignManager()
```

---

## 8. Outbox em models: use `@publish`

Para models que emitem eventos, use o decorator `@publish` do `django-outbox-pattern`.
Veja a skill `django-patterns` para detalhes completos do Outbox Pattern.

---

## Checklist de revisão de model

- [ ] Herda de `StandardModelMixin`
- [ ] Todos os campos têm `help_text`
- [ ] Todos os campos têm `db_comment`
- [ ] `Meta` tem `db_table_comment`
- [ ] `Meta` tem `verbose_name` / `verbose_name_plural` em português
- [ ] `__str__` tem `-> str:`
- [ ] Todos os métodos têm type hints em parâmetros e retorno
- [ ] Enums em `apps/core/enum.py`, não inline
- [ ] `TextChoices` para persistidos, `Enum` puro para externos
- [ ] Índices declarados em `Meta.indexes` para campos filtrados frequentemente
- [ ] History usa `HistoricalRecordsWithoutAuthor` se aplicável

---

## 9. Migrations: obrigatórias para toda mudança de model

Toda alteração em model — campo novo, campo removido, mudança de tipo, novo índice,
alteração de `Meta` — **deve ter migration correspondente**.

```bash
# após qualquer mudança em models.py
python manage.py makemigrations
python manage.py migrate  # apenas em desenvolvimento local
```

Nunca commite mudança de model sem a migration gerada. O reviewer vai barrar.

---

## 10. SQL raw: proibido sem justificativa e parametrização

```python
# ✅ correto — ORM sempre que possível
campaigns = Campaign.objects.filter(status=CampaignStatus.ACTIVE)

# ✅ aceitável — SQL raw justificado e parametrizado
from django.db import connection
with connection.cursor() as cursor:
    # Necessário para window function não suportada pelo ORM
    cursor.execute(
        "SELECT id, ROW_NUMBER() OVER (ORDER BY created_at) FROM campaign WHERE status = %s",
        [CampaignStatus.ACTIVE],
    )

# ❌ proibido — SQL raw sem parametrização (injection risk)
cursor.execute("SELECT * FROM campaign WHERE status = '%s'" % status)

# ❌ evitar — SQL raw onde o ORM resolve
cursor.execute("SELECT * FROM campaign WHERE is_active = true")
```
