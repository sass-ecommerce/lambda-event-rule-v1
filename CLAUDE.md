# CLAUDE.md

Guía para Claude Code (claude.ai/code) al trabajar en este repositorio.

## Qué es

Los consumidores de EventBridge que llenan las tablas de lectura de la tienda pública, sacados de `lambda-users-products-v1`. Una Lambda por regla:

| Función (`src/`) | Regla y source | Eventos | Escribe en |
| --- | --- | --- | --- |
| `event-rule-products` | `ctv-rule-products-<env>`, `ctv.products` | `product.created`, `product.updated`, `product.deleted` | `products-read`; recalcula `productCount` en `categories-read` |
| `event-rule-collections` | `ctv-rule-collections-<env>`, `ctv.collections` | `collection.created`, `collection.updated`, `collection.deleted` | `collections-read` |
| `event-rule-categories` | `ctv-rule-categories-<env>`, `ctv.categories` | `category.created`, `category.updated`, `category.deleted` | `categories-read`; al renombrar, también la copia dentro de `products-read` |
| `event-rule-tenants` | `ctv-rule-tenants-<env>`, `ctv.tenants` | `tenant.created`, `tenant.updated`, `tenant.deleted` | `tenants-read` (clave `domain`) |

- **Publican**: los `stream-*` de `lambda-products-v1`, `lambda-collections-v1`, `lambda-categories-v1` y `lambda-tenants-v1`. Los tipos de cada evento están en `src/models/` de esos repos y, copiados, en `event-bridge.types.ts` de cada función.
- **Lee**: solo `lambda-users-products-v1` (`get-dynamodb-*`), en las APIs públicas que usa customer-web.
- **Qué va aquí**: consumidores que escriben tablas `-read`. `event-product-deleted` también la dispara una regla, pero modifica `collections-write`, así que vive en `lambda-collections-v1`, dueño de esa tabla.

## Estructura

```
src/
├── common/category-counts.ts   conteo de productos activos por categoría (products y categories)
└── event-rule-<entidad>/       1 carpeta = 1 Lambda
    ├── index.ts                exporta el handler (eventBridge<Entidad>)
    ├── event-bridge.controller.ts   reparte por detail-type
    ├── event-bridge.types.ts   contrato de los eventos
    ├── services/               un archivo por evento
    └── repositories/           DynamoDB
```

Es la estructura que tenían en `lambda-users-products-v1`: se mudaron sin cambiar código ni nombres. Falta pasarlos a `../LAMBDA-ARCHITECTURE.md` (`functions/`, `data/`, `models/`, `shared/`).

## Diseño

- **Formato de las tablas**: `test/contract/read-items.ts` tiene el ítem exacto de cada una y es **idéntico** en `lambda-users-products-v1`: aquí se prueba que se guarda eso y allá qué responde la API pública con eso. `get-dynamodb-products` y `get-dynamodb-collections` devuelven el ítem tal como está guardado, y el consumidor guarda el `detail` completo: un campo nuevo en el evento llega hasta la API pública. Al cambiar un formato se actualiza el archivo en los dos repos y se despliega primero este.
- **Orden**: EventBridge no lo garantiza y puede repetir eventos. products y collections guardan la versión en `sourceUpdatedAt` y tenants usa `updatedAt`: solo se escribe si el evento no es más viejo que lo guardado; si lo es, se descarta con un log, sin error.
- **Borrados**: products, collections y tenants dejan la fila con `deletedAt` para que un evento atrasado no la reviva; los lectores la ignoran. **categories no tiene versión ni marca**: `category.deleted` borra la fila y `category.created` la reemplaza.
- **`productCount`**: se recalcula completo por tienda en cada evento de products y en `category.created`, en vez de sumar o restar, para que quede bien aunque los eventos se repitan o lleguen en desorden.
- **Errores**: se relanzan y Lambda reintenta la invocación. No hay cola de fallidos: agotados los reintentos, el evento se pierde y queda solo el log.
- **Heredado de Nest**: `product.image.added`, `collection.products.added`, `collection.products.removed`, `collectionIds` y los eventos sin versión. Ya nadie los publica.

## Comandos

`npm run typecheck`, `npm run lint`, `npm test`, `npm run build` (a `.build/<función>/`) y `npm run package` (`<función>.zip`). No hay `serverless offline`: los consumidores se prueban con tests o en dev, cambiando algo desde la app.

## Infraestructura

- **Una carpeta por Lambda** en `terraform/<función>/`, con el módulo compartido `sass-ecommerce/ctv-infraestructura-aws/modules/lambda` (en CI el workflow reescribe el `source` a la rama del ambiente). Cada una crea su función, su log group, el permiso para la regla y el target. Las reglas, el bus y las tablas son de `ctv-infraestructura-aws`; los ARN de las reglas llegan por SSM (`/<env>/ctv/eventbridge/rule-<entidad>-arn`).
- Nombres: `ctv-lambda-event-rule-<entidad>-<env>-01`. Cambiarlos recrearía las Lambdas.
- **Rol IAM compartido** `ctv-lambda-role-<env>`; sus permisos se definen en `ctv-infraestructura-aws/infra/main.tf`.
- **Adoptado con `import`** (`terraform/imports.tf`): los creó `lambda-users-products-v1`, que los suelta con `removed { destroy = false }`. `adopted_target_ids` lista los que ya existían en cada ambiente (los 4 en dev, solo products en prod); los demás se crean.
- State: `ctv-terraform-state-<env>`, key `lambdas/event-rule/<env>/terraform.tfstate`. `develop` → dev, `staging` → staging, `main` → prod. Un PR solo corre el plan; el push a la rama aplica.
- **Orden en prod**: `ctv-infraestructura-aws` (reglas, tablas `-read` y SSM), después `lambda-users-products-v1` (suelta products) y al final este repo.
- **El plan de adopción debe mostrar 0 destruidos.** Si quiere reemplazar una Lambda o un target, no se aplica.
