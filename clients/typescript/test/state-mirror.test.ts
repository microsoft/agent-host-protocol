/**
 * Unit tests for lookup getters on AhpStateMirror and MultiHostStateMirror.
 */

import test from 'node:test';
import assert from 'node:assert/strict';
import { AhpStateMirror } from '../src/client/state-mirror.js';
import { MultiHostStateMirror } from '../src/client/hosts/state-mirror.js';
import { ActionType, type StateAction } from '../src/types/common/actions.js';
import {
  AutomationOperation,
  type AutomationEntry,
} from '../src/types/channels-automation/state.js';
import {
  AutomationRunOriginKind,
  AutomationRunStatus,
  type AutomationRunState,
} from '../src/types/channels-automation-run/state.js';
import {
  ChangesetStatus,
  type ChangesetState,
} from '../src/types/channels-changeset/state.js';
import { MessageKind } from '../src/types/channels-chat/state.js';

function sampleAutomation(resource: string, title: string): AutomationEntry {
  return {
    resource,
    definition: {
      title,
      message: { text: 'Run checks', origin: { kind: MessageKind.Automation } },
      session: {},
      enabled: true,
      triggers: [],
    },
    runs: [],
    operations: [AutomationOperation.Run],
    createdAt: '2026-08-01T00:00:00Z',
    modifiedAt: '2026-08-01T00:00:00Z',
  };
}

function sampleRun(resource: string, status: AutomationRunStatus): AutomationRunState {
  return {
    resource,
    automation: 'ahp-automation:/a1',
    origin: { kind: AutomationRunOriginKind.Manual },
    lifecycle:
      status === AutomationRunStatus.Running
        ? {
            status: AutomationRunStatus.Running,
            createdAt: '2026-08-01T00:00:00Z',
            startedAt: '2026-08-01T00:00:01Z',
          }
        : {
            status: AutomationRunStatus.Pending,
            createdAt: '2026-08-01T00:00:00Z',
          },
    sessions: [],
  };
}

test('AhpStateMirror.getChangeset and getAutomationRun look up snapshots and reduced updates', () => {
  const mirror = new AhpStateMirror();
  const changesetUri = 'ahp-changeset:/cs1';
  const runUri = 'ahp-automation-run:/r1';

  assert.equal(mirror.getChangeset(changesetUri), undefined);
  assert.equal(mirror.getAutomationRun(runUri), undefined);

  const initialChangeset: ChangesetState = {
    status: ChangesetStatus.Computing,
    files: [],
  };
  mirror.applySnapshot({ resource: changesetUri, state: initialChangeset, fromSeq: 1 });
  assert.equal(mirror.getChangeset(changesetUri)?.status, ChangesetStatus.Computing);

  mirror.apply({
    channel: changesetUri,
    serverSeq: 2,
    action: {
      type: ActionType.ChangesetStatusChanged,
      status: ChangesetStatus.Ready,
    } as StateAction,
    origin: null,
  });
  assert.equal(mirror.getChangeset(changesetUri)?.status, ChangesetStatus.Ready);

  mirror.applySnapshot({
    resource: runUri,
    state: sampleRun(runUri, AutomationRunStatus.Pending),
    fromSeq: 1,
  });
  assert.equal(mirror.getAutomationRun(runUri)?.lifecycle.status, AutomationRunStatus.Pending);

  mirror.apply({
    channel: runUri,
    serverSeq: 2,
    action: {
      type: ActionType.AutomationRunLifecycleChanged,
      lifecycle: {
        status: AutomationRunStatus.Running,
        createdAt: '2026-08-01T00:00:00Z',
        startedAt: '2026-08-01T00:00:02Z',
      },
    } as StateAction,
    origin: null,
  });
  assert.equal(mirror.getAutomationRun(runUri)?.lifecycle.status, AutomationRunStatus.Running);
});

test('MultiHostStateMirror.getAutomationCatalog and getAutomationRun scope state per host and clear on reset', () => {
  const mirror = new MultiHostStateMirror();
  const runUri = 'ahp-automation-run:/shared-id';

  assert.equal(mirror.getAutomationCatalog('host-a'), undefined);
  assert.equal(mirror.getAutomationRun('host-a', runUri), undefined);

  mirror.applySnapshot('host-a', {
    resource: 'ahp-automations://',
    state: { entries: [sampleAutomation('ahp-automation:/a1', 'Host A triage')] },
    fromSeq: 1,
  });
  mirror.applySnapshot('host-b', {
    resource: 'ahp-automations://',
    state: { entries: [sampleAutomation('ahp-automation:/a1', 'Host B triage')] },
    fromSeq: 1,
  });

  assert.equal(
    mirror.getAutomationCatalog('host-a')?.entries[0]?.definition.title,
    'Host A triage',
  );
  assert.equal(
    mirror.getAutomationCatalog('host-b')?.entries[0]?.definition.title,
    'Host B triage',
  );

  mirror.applySnapshot('host-a', {
    resource: runUri,
    state: sampleRun(runUri, AutomationRunStatus.Pending),
    fromSeq: 1,
  });
  mirror.applySnapshot('host-b', {
    resource: runUri,
    state: sampleRun(runUri, AutomationRunStatus.Running),
    fromSeq: 1,
  });

  assert.equal(mirror.getAutomationRun('host-a', runUri)?.lifecycle.status, AutomationRunStatus.Pending);
  assert.equal(mirror.getAutomationRun('host-b', runUri)?.lifecycle.status, AutomationRunStatus.Running);

  mirror.resetHost('host-a');
  assert.equal(mirror.getAutomationCatalog('host-a'), undefined);
  assert.equal(mirror.getAutomationRun('host-a', runUri), undefined);
  assert.equal(
    mirror.getAutomationCatalog('host-b')?.entries[0]?.definition.title,
    'Host B triage',
  );
  assert.equal(mirror.getAutomationRun('host-b', runUri)?.lifecycle.status, AutomationRunStatus.Running);

  mirror.reset();
  assert.equal(mirror.getAutomationCatalog('host-b'), undefined);
  assert.equal(mirror.getAutomationRun('host-b', runUri), undefined);
});
