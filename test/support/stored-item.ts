import { PutCommand, UpdateCommand } from '@aws-sdk/lib-dynamodb';

export type Item = Record<string, unknown>;

const ASSIGNMENT = /(#?\w+) = (?:if_not_exists\(\w+, (:\w+)\)|(:\w+))/g;

/**
 * Ítem que queda en la tabla al aplicar el comando sobre `stored`. Cubre lo que
 * usan los consumidores: PutCommand, y UpdateCommand con SET e if_not_exists.
 */
export const storedItem = (command: PutCommand | UpdateCommand, stored: Item = {}): Item => {
  if (command instanceof PutCommand) return { ...command.input.Item };

  const { Key, UpdateExpression = '' } = command.input;
  const names = command.input.ExpressionAttributeNames ?? {};
  const values = command.input.ExpressionAttributeValues ?? {};
  const item: Item = { ...stored, ...Key };

  for (const [, path, fallback, value] of UpdateExpression.matchAll(ASSIGNMENT)) {
    const name = names[path] ?? path;
    if (!fallback) item[name] = values[value];
    else if (!(name in item)) item[name] = values[fallback];
  }

  return item;
};
