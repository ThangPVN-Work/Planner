import 'reflect-metadata';
import { readFileSync } from 'node:fs';
import { RequestMethod } from '@nestjs/common';
import { METHOD_METADATA, PATH_METADATA } from '@nestjs/common/constants.js';
import { AssetsController } from '../../modules/assets/presentation/assets.controller.js';
import { GithubIntegrationsController } from '../../modules/github-integrations/presentation/github-integrations.controller.js';
import { TasksController } from '../../modules/tasks/presentation/tasks.controller.js';
import { UsersController } from '../../modules/users/presentation/users.controller.js';
import { InvitationsController } from '../../modules/workspaces/presentation/invitations.controller.js';
import { WorkspacesController } from '../../modules/workspaces/presentation/workspaces.controller.js';

interface RouteContract {
  controller: string;
  handler: string;
  method: string;
  path: string;
}
const normalize = (value: string) =>
  ('/' + value).replace(/\/+/g, '/').replace(/\/$/, '');

it('preserves the 59 API route contracts after moving paths to constants', () => {
  const expected = JSON.parse(
    readFileSync(
      new URL('../../../test/contracts/routes.json', import.meta.url),
      'utf8',
    ),
  ) as RouteContract[];
  const actual: RouteContract[] = [];
  for (const controller of [
    AssetsController,
    GithubIntegrationsController,
    TasksController,
    UsersController,
    InvitationsController,
    WorkspacesController,
  ]) {
    const prefix: unknown = Reflect.getMetadata(PATH_METADATA, controller);
    if (typeof prefix !== 'string')
      throw new Error('Missing controller route metadata');
    for (const handler of Object.getOwnPropertyNames(controller.prototype)) {
      const value = Object.getOwnPropertyDescriptor(
        controller.prototype,
        handler,
      )?.value as object | undefined;
      if (!value) continue;
      const method: unknown = Reflect.getMetadata(METHOD_METADATA, value);
      const route: unknown = Reflect.getMetadata(PATH_METADATA, value);
      if (typeof method !== 'number' || typeof route !== 'string') continue;
      actual.push({
        controller: controller.name,
        handler,
        method: RequestMethod[method as RequestMethod],
        path: normalize(prefix + '/' + route),
      });
    }
  }
  const sort = (rows: RouteContract[]) =>
    rows.sort((a, b) =>
      (a.controller + a.handler).localeCompare(b.controller + b.handler),
    );
  expect(sort(actual)).toEqual(sort(expected));
  expect(
    new Set(actual.map((route) => route.method + ' ' + route.path)).size,
  ).toBe(actual.length);
});
