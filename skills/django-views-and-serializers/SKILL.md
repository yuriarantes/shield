---
name: django-views-and-serializers
description: >
  OBRIGATÓRIO para qualquer tarefa envolvendo views ou serializers DRF em
  projetos JSM. Consulte SEMPRE antes de criar ou editar ViewSets, APIViews,
  serializers, permissões, autenticação ou paginação. Use também ao detectar
  lógica de negócio em views, N+1 em querysets, uso de reverse() em testes,
  status codes como inteiros raw (200, 404), declaração desnecessária de
  authentication_classes, ou ausência de select_related/prefetch_related.
  Nunca implemente um endpoint sem consultar esta skill.
---

# Django Views & Serializers — Convenções JSM

## 1. Views thin: lógica de negócio fora da view

A view só orquestra: recebe request, chama business logic, retorna response.
Toda lógica vai em `apps/<app>/business/`.

```python
# ✅ correto — view thin
class PurchaseReceiptViewSet(viewsets.ModelViewSet):
    def list(self, request, *args, **kwargs) -> Response:
        total, count, value, avg = get_purchase_receipt_summary(request.user)
        return Response({"total": total, "count": count, "value": value, "avg": avg})

# ❌ errado — lógica de negócio na view
class PurchaseReceiptViewSet(viewsets.ModelViewSet):
    def list(self, request, *args, **kwargs):
        receipts = PurchaseReceipt.objects.filter(user=request.user)
        total = sum(r.value for r in receipts if r.status == "approved")
        ...
```

Funções de business logic ficam em:
```
apps/<app>/business/
    route_logic/     # lógica por endpoint
    use_cases/       # casos de uso complexos
```

Use `perform_create` e `perform_update` para side effects (eventos, notificações):

```python
def perform_create(self, serializer) -> None:
    instance = serializer.save(owner=self.request.user)
    notify_campaign_created(instance)
```

---

## 2. N+1: sempre use `select_related` e `prefetch_related`

Todo `get_queryset()` que alimenta um serializer com relações **deve** declarar
`select_related` ou `prefetch_related` explicitamente.

```python
# ✅ correto
def get_queryset(self) -> QuerySet:
    return (
        CampaignPurchaseReceipt.objects
        .select_related("purchase_receipt", "campaign", "current_payment")
        .prefetch_related("items")
        .filter(is_active=True)
    )

# ❌ errado — N+1 silencioso
def get_queryset(self):
    return CampaignPurchaseReceipt.objects.filter(is_active=True)
```

**Regra prática:** se o serializer acessa `instance.relation.field`, você precisa
de `select_related("relation")`. Se acessa `instance.m2m.all()`, precisa de
`prefetch_related("m2m")`.

---

## 3. Autenticação: não declare o que já está no DEFAULT

**Nunca** declare `authentication_classes` explicitamente se o método já está
em `DEFAULT_AUTHENTICATION_CLASSES` no settings — isso **substitui** o default,
não adiciona a ele.

```python
# ❌ errado — substitui o default inteiro por apenas OauthJWTAuthentication
class CampaignViewSet(viewsets.ModelViewSet):
    authentication_classes = [OauthJWTAuthentication]

# ✅ correto — omite, herda o default do settings
class CampaignViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, OwnerUserPermission]
```

Declare `authentication_classes` **apenas** para exceções — e sempre com comentário:

```python
# ✅ exceção documentada — endpoint app-to-app sem usuário humano
class InternalAPIViewSet(viewsets.ViewSet):
    # App-to-app endpoint: usa TokenAuthentication pois não há usuário humano.
    authentication_classes = [TokenAuthentication]
    permission_classes = [IsAuthenticated]
```

---

## 4. Status codes: sempre semânticos, nunca inteiros raw

```python
from rest_framework import status

# ✅ correto
return Response(serializer.data, status=status.HTTP_201_CREATED)
return Response(status=status.HTTP_204_NO_CONTENT)
return Response({"detail": "Not found."}, status=status.HTTP_404_NOT_FOUND)

# ❌ errado — inteiros raw
return Response(serializer.data, status=201)
return Response(status=204)
```

Isso vale também nos testes:

```python
# ✅ correto
assert response.status_code == status.HTTP_201_CREATED

# ❌ errado
assert response.status_code == 201
```

---

## 5. Serializers: responsabilidade única

Serializer valida e representa dados. Não executa lógica de negócio.

```python
# ✅ correto — validação simples no serializer
class LessonSerializer(serializers.ModelSerializer):
    def validate_url(self, value: str) -> str:
        return normalize_youtube_url(value)  # função pura importada

# ❌ errado — lógica de negócio no serializer
class LessonSerializer(serializers.ModelSerializer):
    def validate(self, attrs: dict) -> dict:
        # não faça queries complexas, não atualize outros modelos aqui
        UserProgress.objects.filter(...).update(...)
```

---

## 6. URLs em testes: hardcoded, nunca `reverse()`

```python
# ✅ correto
PURCHASE_RECEIPT_URL = "/api/v1/purchase-receipts/"

# ❌ errado — viola convenção do projeto
PURCHASE_RECEIPT_URL = reverse("purchase-receipt-list")
```

Motivo: `reverse()` oculta erros de roteamento e acopla o teste ao nome da URL.

---

## 7. Paginação

Use o paginador padrão do projeto. Nunca sobrescreva `pagination_class` sem
justificativa documentada em comentário.

Para admins Django, use `TimeLimitedPaginator` para evitar COUNT queries caras
em tabelas grandes.

---

## 8. Estrutura de ViewSet recomendada

```python
class CampaignViewSet(viewsets.ModelViewSet):
    serializer_class = CampaignSerializer
    permission_classes = [IsAuthenticated, OwnerUserPermission]
    filterset_fields = ["status", "is_active"]
    ordering_fields = ["created_at", "name"]

    def get_queryset(self) -> QuerySet:
        return (
            Campaign.active
            .select_related("owner")
            .filter(owner=self.request.user)
        )

    def perform_create(self, serializer) -> None:
        serializer.save(owner=self.request.user)
```

---

## Checklist de revisão de view/serializer

- [ ] View não contém lógica de negócio
- [ ] `get_queryset()` usa `select_related`/`prefetch_related` para todas as relações do serializer
- [ ] `get_queryset()` tem type hint `-> QuerySet`
- [ ] `authentication_classes` declarado apenas para exceções (com comentário)
- [ ] `permission_classes` declarado explicitamente
- [ ] Status codes usam `status.HTTP_*` — nunca inteiros raw
- [ ] Serializer não executa queries complexas nem atualiza outros modelos
- [ ] Todos os métodos têm type hints
- [ ] URLs em testes são hardcoded (sem `reverse()`)
- [ ] Side effects em `perform_create`/`perform_update`, não no serializer

---

## 9. Recuperação de objetos: `get_object_or_404`

Use `get_object_or_404` para recuperação de objetos em views — nunca `.get()`
diretamente, que levanta `DoesNotExist` e retorna 500 em vez de 404.

```python
from django.shortcuts import get_object_or_404

# ✅ correto
def retrieve(self, request, pk=None) -> Response:
    campaign = get_object_or_404(Campaign, pk=pk, owner=request.user)
    serializer = CampaignSerializer(campaign)
    return Response(serializer.data)

# ❌ errado — DoesNotExist vira 500
def retrieve(self, request, pk=None) -> Response:
    campaign = Campaign.objects.get(pk=pk)
    ...
```

Para ViewSets que herdam de `ModelViewSet` ou `RetrieveModelMixin`, o
`get_object()` já usa `get_object_or_404` internamente — não sobrescreva
sem necessidade.
