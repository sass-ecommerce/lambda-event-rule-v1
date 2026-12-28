# lambda-event-rule-v1

Consumidores de EventBridge que llenan las tablas de lectura (`ctv-tbl-<entidad>-read-<env>`) de la tienda pública: products, collections, categories y tenants. Una Lambda por regla.

```bash
npm ci
npm test
npm run build && npm run package   # event-rule-*.zip para Terraform
```

El despliegue es con Terraform desde GitHub Actions (`develop` → dev, `main` → prod). Detalles en [CLAUDE.md](CLAUDE.md).
