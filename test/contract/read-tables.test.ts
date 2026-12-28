import { DynamoDBDocumentClient, PutCommand, UpdateCommand } from '@aws-sdk/lib-dynamodb';
import { eventBridgeCategories } from '../../src/event-rule-categories';
import { eventBridgeCollections } from '../../src/event-rule-collections';
import { eventBridgeProducts } from '../../src/event-rule-products';
import { eventBridgeTenants } from '../../src/event-rule-tenants';
import { Item, storedItem } from '../support/stored-item';
import { categoryItem, collectionItem, productItem, tenantItem } from './read-items';

// Lo que guarda cada consumidor es exactamente el ítem del contrato
// (read-items.ts). products y collections salen en la API pública tal como se
// guardan aquí: un campo de más, renombrado o faltante cambia esa respuesta.

const send = jest.spyOn(DynamoDBDocumentClient.prototype, 'send');

const DELETED_AT = '2026-01-03T00:00:00.000Z';

const omit = (item: Item, ...keys: string[]): Item =>
  Object.fromEntries(Object.entries(item).filter(([key]) => !keys.includes(key)));

const isWrite = (command: unknown): command is PutCommand | UpdateCommand =>
  command instanceof PutCommand || command instanceof UpdateCommand;

// Pasa el evento por el handler y devuelve lo que queda guardado: la primera
// escritura es la del ítem; las demás (conteos) van a otras filas.
const save = async (
  handler: (event: never) => Promise<void>,
  detailType: string,
  detail: Item,
  stored?: Item,
): Promise<Item> => {
  send.mockReset();
  send.mockImplementation(async () => ({ Items: [] }));

  await handler({ 'detail-type': detailType, detail } as never);

  const write = send.mock.calls.map(([command]) => command as unknown).find(isWrite);
  if (!write) throw new Error(`${detailType} no escribió nada`);
  return storedItem(write, stored);
};

beforeEach(() => jest.spyOn(console, 'log').mockImplementation(() => undefined));

describe('ctv-tbl-products-read', () => {
  const created = {
    ...omit(productItem, 'updatedAt'),
    sourceUpdatedAt: productItem.createdAt,
  };

  it('product.created guarda el evento más sourceUpdatedAt', async () => {
    const event = omit(created, 'sourceUpdatedAt');

    expect(await save(eventBridgeProducts, 'product.created', event)).toEqual(created);
  });

  it('product.updated deja el ítem del contrato', async () => {
    // El evento no trae createdAt, y category solo si cambió: se conservan.
    const event = omit(productItem, 'createdAt', 'category', 'sourceUpdatedAt');

    expect(await save(eventBridgeProducts, 'product.updated', event, created)).toEqual(productItem);
  });

  it('product.deleted marca la fila con deletedAt', async () => {
    const event = { productId: 'p1', tenantId: 't1', categoryId: 'polos', deletedAt: DELETED_AT };

    expect(await save(eventBridgeProducts, 'product.deleted', event, productItem)).toEqual({
      ...productItem,
      deletedAt: DELETED_AT,
      sourceUpdatedAt: DELETED_AT,
    });
  });
});

describe('ctv-tbl-collections-read', () => {
  it.each(['collection.created', 'collection.updated'])(
    '%s deja el ítem del contrato',
    async (detailType) => {
      const event = omit(collectionItem, 'sourceUpdatedAt');

      expect(await save(eventBridgeCollections, detailType, event)).toEqual(collectionItem);
    },
  );

  it('collection.deleted marca la fila con deletedAt', async () => {
    const event = { collectionId: 'c1', tenantId: 't1', deletedAt: DELETED_AT };

    expect(await save(eventBridgeCollections, 'collection.deleted', event, collectionItem)).toEqual(
      { ...collectionItem, deletedAt: DELETED_AT, sourceUpdatedAt: DELETED_AT },
    );
  });
});

describe('ctv-tbl-categories-read', () => {
  it('category.created guarda el evento con productCount en 0 (se recalcula después)', async () => {
    const event = omit(categoryItem, 'productCount', 'updatedAt');

    expect(await save(eventBridgeCategories, 'category.created', event)).toEqual({
      ...event,
      productCount: 0,
    });
  });

  it('category.updated cambia nombre y slug, y deja el ítem del contrato', async () => {
    const { categoryId, tenantId, name, slug, updatedAt } = categoryItem;
    const stored = { ...omit(categoryItem, 'updatedAt'), name: 'Camisetas', slug: 'camisetas' };
    const event = { categoryId, tenantId, name, slug, updatedAt };

    expect(await save(eventBridgeCategories, 'category.updated', event, stored)).toEqual(
      categoryItem,
    );
  });
});

describe('ctv-tbl-tenants-read', () => {
  it.each(['tenant.created', 'tenant.updated'])(
    '%s deja el ítem del contrato',
    async (detailType) => {
      expect(await save(eventBridgeTenants, detailType, tenantItem)).toEqual(tenantItem);
    },
  );

  it('tenant.deleted marca la fila con deletedAt', async () => {
    expect(await save(eventBridgeTenants, 'tenant.deleted', tenantItem)).toEqual({
      ...tenantItem,
      deletedAt: tenantItem.updatedAt,
    });
  });
});
