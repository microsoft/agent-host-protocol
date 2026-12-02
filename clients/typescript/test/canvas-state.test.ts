/*---------------------------------------------------------------------------------------------
 *  Copyright (c) Microsoft Corporation. All rights reserved.
 *  Licensed under the MIT License. See LICENSE in the project root for license information.
 *--------------------------------------------------------------------------------------------*/

import test from 'node:test';
import assert from 'node:assert/strict';

import { isCanvasState } from '../src/client/canvas-state.js';
import type { Snapshot } from '../src/types/common/state.js';

test('isCanvasState accepts valid minimal and full CanvasState objects', () => {
  const minimal = {
    instanceId: 'inst-1',
    extensionId: 'ext-1',
    canvasId: 'canvas-1',
  };
  assert.equal(isCanvasState(minimal as unknown as Snapshot['state']), true);

  const full = {
    instanceId: 'inst-1',
    extensionId: 'ext-1',
    extensionName: 'Demo',
    canvasId: 'canvas-1',
    title: 'Preview',
    status: 'ready',
    uri: 'https://example.invalid/canvas',
  };
  assert.equal(isCanvasState(full as unknown as Snapshot['state']), true);

  const nullProto = Object.assign(Object.create(null) as Record<string, unknown>, minimal);
  assert.equal(isCanvasState(nullProto as unknown as Snapshot['state']), true);
});

test('isCanvasState rejects null, primitives, arrays, and non-canvas states', () => {
  assert.equal(isCanvasState(null as unknown as Snapshot['state']), false);
  assert.equal(isCanvasState(undefined as unknown as Snapshot['state']), false);
  assert.equal(isCanvasState('canvas' as unknown as Snapshot['state']), false);
  assert.equal(isCanvasState({} as unknown as Snapshot['state']), false);

  const arrayWithProps = Object.assign([], {
    instanceId: 'inst-1',
    extensionId: 'ext-1',
    canvasId: 'canvas-1',
  });
  assert.equal(isCanvasState(arrayWithProps as unknown as Snapshot['state']), false);
});

test('isCanvasState requires own required properties and validates own optional fields', () => {
  const proto = {
    instanceId: 'inst-1',
    extensionId: 'ext-1',
    canvasId: 'canvas-1',
  };
  const inherited = Object.create(proto) as Record<string, unknown>;
  assert.equal(isCanvasState(inherited as unknown as Snapshot['state']), false);

  const badTitle = {
    instanceId: 'inst-1',
    extensionId: 'ext-1',
    canvasId: 'canvas-1',
    title: 42,
  };
  assert.equal(isCanvasState(badTitle as unknown as Snapshot['state']), false);

  const badUri = {
    instanceId: 'inst-1',
    extensionId: 'ext-1',
    canvasId: 'canvas-1',
    uri: null,
  };
  assert.equal(isCanvasState(badUri as unknown as Snapshot['state']), false);
});
