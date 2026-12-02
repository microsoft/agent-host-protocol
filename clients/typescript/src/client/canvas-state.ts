/*---------------------------------------------------------------------------------------------
 *  Copyright (c) Microsoft Corporation. All rights reserved.
 *  Licensed under the MIT License. See LICENSE in the project root for license information.
 *--------------------------------------------------------------------------------------------*/

import type { Snapshot } from '../types/common/state.js';
import type { CanvasState } from '../types/channels-canvas/state.js';

function hasOwnString(obj: Record<string, unknown>, key: string): boolean {
  return Object.prototype.hasOwnProperty.call(obj, key) && typeof obj[key] === 'string';
}

function hasOptionalOwnString(obj: Record<string, unknown>, key: string): boolean {
  if (!Object.prototype.hasOwnProperty.call(obj, key)) {
    return true;
  }
  const value = obj[key];
  return value === undefined || typeof value === 'string';
}

/** Identifies the canvas variant of an untagged snapshot state. */
export function isCanvasState(state: Snapshot['state']): state is CanvasState {
  if (typeof state !== 'object' || state === null || Array.isArray(state)) {
    return false;
  }
  const record = state as Record<string, unknown>;
  return hasOwnString(record, 'instanceId')
    && hasOwnString(record, 'extensionId')
    && hasOwnString(record, 'canvasId')
    && hasOptionalOwnString(record, 'extensionName')
    && hasOptionalOwnString(record, 'title')
    && hasOptionalOwnString(record, 'status')
    && hasOptionalOwnString(record, 'uri');
}
