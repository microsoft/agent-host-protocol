/**
 * Pluggable transport abstraction.
 *
 * The client is transport-agnostic. Any framed message stream — a WebSocket,
 * a Unix socket, stdio, or an in-memory pair for tests — can back an
 * {@link AhpTransport}. The client consumes typed {@link TransportFrame}s and
 * leaves framing/TLS/auth to the transport.
 *
 * @module client/transport
 */

import type {
  JsonRpcErrorResponse,
  JsonRpcNotification,
  JsonRpcRequest,
  JsonRpcSuccessResponse,
  ProtocolMessage,
} from '../types/messages.js';
import { TransportError } from './error.js';

/**
 * Loose JSON-RPC message union used on the outbound path. Mirrors the
 * shape of {@link ProtocolMessage} but with `method: string` so the
 * client can construct requests and responses for any method without
 * narrowing through the typed `CommandMap` registries.
 */
export type JsonRpcMessage =
  | JsonRpcRequest
  | JsonRpcSuccessResponse
  | JsonRpcErrorResponse
  | JsonRpcNotification;

/**
 * A single inbound frame from an {@link AhpTransport}.
 *
 * Transports can deliver text or binary frames and let the client parse,
 * or pre-parse and hand over `{ kind: 'parsed' }` to avoid a round-trip
 * through JSON.
 */
export type TransportFrame =
  | { readonly kind: 'parsed'; readonly message: ProtocolMessage }
  | { readonly kind: 'text'; readonly text: string }
  | { readonly kind: 'binary'; readonly data: Uint8Array };

/**
 * A pluggable transport. Implementations deliver inbound frames in order
 * and accept outbound sends serially. {@link recv} returns `null` to signal
 * a clean close.
 */
export interface AhpTransport {
  /**
   * Send a single message. The argument may be either a {@link JsonRpcMessage}
   * (which the transport serialises) or a pre-serialised JSON-RPC string
   * (which the transport sends verbatim).
   *
   * Throws a {@link TransportError} on a fatal send failure. Browser
   * `WebSocket.send` only queues data and does not signal flush
   * completion; transports that wrap it should resolve immediately and
   * expose `bufferedAmount` separately for backpressure-sensitive callers.
   */
  send(message: JsonRpcMessage | string): Promise<void> | void;

  /**
   * Receive the next inbound frame.
   *
   * Resolves to `null` when the remote half of the connection has cleanly
   * closed. Throws a {@link TransportError} on abnormal closure or I/O
   * failure.
   */
  recv(): Promise<TransportFrame | null>;

  /** Close the transport and release any resources. May be a no-op. */
  close(): Promise<void> | void;
}

/**
 * Wire format helpers used by the client and transports.
 *
 * @internal
 */
export function encodeMessage(message: JsonRpcMessage): string {
  return JSON.stringify(message);
}

/** Decode an inbound text payload into a {@link ProtocolMessage}. @internal */
export function decodeMessage(text: string): ProtocolMessage {
  let parsed: unknown;
  try {
    parsed = JSON.parse(text);
  } catch (cause) {
    throw new TransportError('protocol', `invalid JSON: ${(cause as Error).message}`, { cause });
  }
  if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
    throw new TransportError('protocol', 'expected a JSON-RPC object');
  }
  return parsed as ProtocolMessage;
}

// ─── In-memory transport (for tests) ─────────────────────────────────────────

class InMemoryHalf implements AhpTransport {
  private inbox: TransportFrame[] = [];
  private waiters: Array<(frame: TransportFrame | null) => void> = [];
  private closed = false;
  private peerClosed = false;

  /** @internal */
  peer!: InMemoryHalf;

  send(message: JsonRpcMessage | string): void {
    if (this.closed || this.peer.closed) {
      throw new TransportError('closed', 'transport closed');
    }
    const text = typeof message === 'string' ? message : encodeMessage(message);
    this.peer.deliver({ kind: 'text', text });
  }

  recv(): Promise<TransportFrame | null> {
    if (this.closed) {
      return Promise.resolve(null);
    }
    const frame = this.inbox.shift();
    if (frame !== undefined) {
      return Promise.resolve(frame);
    }
    if (this.peerClosed) {
      return Promise.resolve(null);
    }
    return new Promise(resolve => {
      this.waiters.push(resolve);
    });
  }

  close(): void {
    if (this.closed) return;
    this.closed = true;
    this.inbox.length = 0;
    // Wake any pending receivers with a clean close, then propagate to the peer.
    this.drainWaiters(null);
    this.peer.markPeerClosed();
  }

  /** @internal */
  private deliver(frame: TransportFrame): void {
    if (this.closed) return;
    const waiter = this.waiters.shift();
    if (waiter) {
      waiter(frame);
    } else {
      this.inbox.push(frame);
    }
  }

  /** @internal */
  private markPeerClosed(): void {
    if (this.peerClosed) return;
    this.peerClosed = true;
    // Only wake parked receivers when no buffered frames remain; otherwise let
    // recv() drain queued frames first and return null once inbox is empty.
    if (this.inbox.length === 0) {
      this.drainWaiters(null);
    }
  }

  private drainWaiters(frame: TransportFrame | null): void {
    const pending = this.waiters.splice(0, this.waiters.length);
    for (const waiter of pending) {
      waiter(frame);
    }
  }
}

/**
 * A bidirectional in-memory transport pair, primarily for tests.
 *
 * Each half implements {@link AhpTransport}. A {@link AhpTransport.send}
 * on one half delivers to the other half's {@link AhpTransport.recv} as a
 * text frame.
 *
 * ```ts
 * const [client, server] = InMemoryTransport.pair();
 * const c = new AhpClient(client);
 * c.connect();
 * // The test harness drives `server.recv()` / `server.send(...)` directly.
 * ```
 */
export const InMemoryTransport = {
  /** Returns a connected `[a, b]` pair. */
  pair(): [AhpTransport, AhpTransport] {
    const a = new InMemoryHalf();
    const b = new InMemoryHalf();
    a.peer = b;
    b.peer = a;
    return [a, b];
  },
};
