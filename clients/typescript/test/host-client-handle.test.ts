/**
 * Unit and lifecycle tests for {@link HostClientHandle}.
 */

import test from 'node:test';
import assert from 'node:assert/strict';
import {
  AhpClient,
  InMemoryTransport,
} from '../src/client/index.js';
import {
  HostClientHandle,
  type HostClientHandleSource,
} from '../src/client/hosts/host-client-handle.js';
import {
  HostNotConnectedError,
  HostReconnectedError,
  HostShutDownError,
  MultiHostClient,
  disabledPolicy,
} from '../src/client/hosts/index.js';
import { ActionType } from '../src/types/common/actions.js';

async function waitUntil(
  predicate: () => boolean,
  timeoutMs = 2_000,
): Promise<void> {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    if (predicate()) return;
    await new Promise(resolve => setTimeout(resolve, 10));
  }
  throw new Error(`waitUntil timed out after ${timeoutMs}ms`);
}

test('HostClientHandle throws HostNotConnectedError when currentClient is cleared on disconnect', async () => {
  const [clientTransport] = InMemoryTransport.pair();
  const client = new AhpClient(clientTransport);
  const source: HostClientHandleSource = {
    hostId: 'h1',
    generation: 1,
    currentClient: client,
    shutdownReason: null,
  };
  const handle = new HostClientHandle(source, 1, client);

  handle.checkAlive();
  assert.equal(handle.rawClient(), client);

  // Simulate transient disconnect before a reconnect bumps generation.
  source.currentClient = null;

  assert.throws(
    () => handle.checkAlive(),
    (err: unknown) => err instanceof HostNotConnectedError && err.hostId === 'h1',
  );
  assert.throws(
    () => handle.rawClient(),
    (err: unknown) => err instanceof HostNotConnectedError && err.hostId === 'h1',
  );
  assert.throws(
    () => handle.dispatch('ahp-root://', { type: ActionType.RootAgentsChanged, agents: [] }),
    (err: unknown) => err instanceof HostNotConnectedError && err.hostId === 'h1',
  );
  await assert.rejects(
    () => handle.request('listSessions', {}),
    (err: unknown) => err instanceof HostNotConnectedError && err.hostId === 'h1',
  );

  // Once a reconnect advances generation, HostReconnectedError takes precedence.
  source.generation = 2;
  assert.throws(
    () => handle.checkAlive(),
    (err: unknown) =>
      err instanceof HostReconnectedError &&
      err.hostId === 'h1' &&
      err.handleGeneration === 1 &&
      err.currentGeneration === 2,
  );

  // Once shut down, HostShutDownError takes precedence.
  source.shutdownReason = 'removed';
  assert.throws(
    () => handle.checkAlive(),
    (err: unknown) => err instanceof HostShutDownError && err.hostId === 'h1',
  );

  await client.shutdown();
});

test('MultiHostClient handle reports HostNotConnectedError after the underlying transport drops', async () => {
  let serverHalf: ReturnType<typeof InMemoryTransport.pair>[1] | null = null;
  let attempts = 0;
  const multi = new MultiHostClient();

  try {
    await multi.addHost({
      id: 'drop-host',
      label: 'Drop Host',
      reconnectPolicy: disabledPolicy(),
      transportFactory: async () => {
        attempts += 1;
        if (attempts > 1) {
          throw new Error('host unreachable');
        }
        const [client, server] = InMemoryTransport.pair();
        serverHalf = server;
        void (async () => {
          while (true) {
            const frame = await server.recv();
            if (!frame) break;
            if (frame.kind !== 'text') continue;
            const msg = JSON.parse(frame.text) as { id?: number; method?: string };
            if (msg.id === undefined) continue;
            if (msg.method === 'initialize') {
              server.send({
                jsonrpc: '2.0',
                id: msg.id,
                result: {
                  protocolVersion: '2026-01-01',
                  serverSeq: 0,
                  snapshots: [
                    {
                      resource: 'ahp-root://',
                      state: { agents: [] },
                      fromSeq: 0,
                    },
                  ],
                },
              });
            } else if (msg.method === 'listSessions') {
              server.send({
                jsonrpc: '2.0',
                id: msg.id,
                result: { items: [] },
              });
            }
          }
        })();
        return client;
      },
    });

    await waitUntil(() => multi.host('drop-host')?.state.status === 'connected');
    const handle = multi.client('drop-host');
    assert.ok(handle);
    handle.checkAlive();

    // Close the server side so the host drops without bumping generation.
    assert.ok(serverHalf);
    await serverHalf.close();
    await waitUntil(() => multi.host('drop-host')?.state.status !== 'connected');
    assert.equal(multi.client('drop-host'), undefined);

    assert.throws(
      () => handle.checkAlive(),
      (err: unknown) => err instanceof HostNotConnectedError && err.hostId === 'drop-host',
    );
    assert.throws(
      () => handle.rawClient(),
      (err: unknown) => err instanceof HostNotConnectedError && err.hostId === 'drop-host',
    );
  } finally {
    await multi.shutdown();
  }
});
