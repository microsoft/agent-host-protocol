/**
 * A broadcast queue with per-cursor positions, mirroring the semantics of
 * Rust's `tokio::sync::broadcast`.
 *
 * One publisher, many readers. Each reader holds an independent cursor so
 * multiple consumers attached to the same queue each see every event.
 * Readers created after a value has been published do not replay history —
 * they start at the next value.
 *
 * The buffer is bounded by `bufferLimit` (default 4096). When the buffer
 * fills, the oldest entries are dropped and laggard cursors are
 * fast-forwarded past the gap. Callers who must not drop events should
 * drain promptly or use a larger limit.
 *
 * @internal
 */

interface Waiter<T> {
  resolve(result: IteratorResult<T>): void;
}

interface Cursor<T> {
  /** Absolute logical position of the next value this cursor will read. */
  position: number;
  waiters: Waiter<T>[];
  detached: boolean;
}

export class AsyncBroadcastQueue<T> implements AsyncIterable<T> {
  private buffer: T[] = [];
  /** Absolute logical position of `buffer[0]` (entries below have been dropped). */
  private base = 0;
  private cursors: Set<Cursor<T>> = new Set();
  private closed = false;
  private readonly bufferLimit: number;

  constructor(bufferLimit = 4096) {
    if (bufferLimit === Infinity) {
      this.bufferLimit = Infinity;
    } else {
      this.bufferLimit = Number.isFinite(bufferLimit) && bufferLimit >= 1 ? Math.floor(bufferLimit) : 1;
    }
  }

  /** Whether the queue has been closed. New readers see immediate end-of-stream. */
  get isClosed(): boolean {
    return this.closed;
  }

  /** Whether at least one reader is attached. */
  get hasReaders(): boolean {
    return this.cursors.size > 0;
  }

  /** Publish a value to every attached reader. */
  publish(value: T): void {
    if (this.closed) return;

    this.buffer.push(value);

    // Enforce the bounded buffer. If we exceed the limit, drop the
    // oldest entry and fast-forward any cursor that was still pointing
    // at it.
    if (this.buffer.length > this.bufferLimit) {
      const drop = this.buffer.length - this.bufferLimit;
      this.buffer.splice(0, drop);
      this.base += drop;
      for (const cursor of this.cursors) {
        if (cursor.position < this.base) cursor.position = this.base;
      }
    }

    // Wake any cursor whose position is now valid.
    const lastPos = this.base + this.buffer.length - 1;
    for (const cursor of this.cursors) {
      while (cursor.waiters.length > 0 && cursor.position <= lastPos) {
        const idx = cursor.position - this.base;
        const item = this.buffer[idx]!;
        cursor.position += 1;
        const w = cursor.waiters.shift()!;
        w.resolve({ value: item, done: false });
      }
    }

    this.trim();
  }

  /**
   * Close the queue. New readers see immediate end-of-stream. Existing
   * readers can still drain values that were published before close;
   * once their cursor reaches the end of the buffer they see end-of-stream.
   */
  close(): void {
    if (this.closed) return;
    this.closed = true;
    // Wake any currently parked waiters and detach cursors that have
    // already drained the buffer. We do not clear the buffer here so
    // already-published values remain available to slower cursors.
    for (const cursor of [...this.cursors]) {
      if (cursor.position - this.base >= this.buffer.length) {
        cursor.detached = true;
        this.cursors.delete(cursor);
        if (cursor.waiters.length > 0) {
          const waiters = cursor.waiters;
          cursor.waiters = [];
          for (const w of waiters) {
            w.resolve({ value: undefined as unknown as T, done: true });
          }
        }
      }
    }
    this.trim();
  }

  /** Create a new independent reader. */
  reader(): AsyncIterableIterator<T> {
    const cursor: Cursor<T> = {
      position: this.base + this.buffer.length,
      waiters: [],
      detached: this.closed,
    };
    if (!this.closed) this.cursors.add(cursor);

    const queue = this;
    const detach = () => {
      if (!cursor.detached) {
        cursor.detached = true;
        queue.cursors.delete(cursor);
        if (cursor.waiters.length > 0) {
          const waiters = cursor.waiters;
          cursor.waiters = [];
          for (const w of waiters) {
            w.resolve({ value: undefined as unknown as T, done: true });
          }
        }
        queue.trim();
      }
    };

    const iter: AsyncIterableIterator<T> = {
      [Symbol.asyncIterator]() {
        return this;
      },
      next(): Promise<IteratorResult<T>> {
        // Once the iterator has been detached via `return()`, all
        // subsequent `next()` calls resolve `done: true` immediately —
        // even if there are unread buffered values. AsyncIterator
        // semantics require `return()` to be terminal.
        if (cursor.detached) {
          return Promise.resolve({ value: undefined as unknown as T, done: true });
        }
        const idx = cursor.position - queue.base;
        if (idx >= 0 && idx < queue.buffer.length) {
          const item = queue.buffer[idx]!;
          cursor.position += 1;
          queue.trim();
          return Promise.resolve({ value: item, done: false });
        }
        if (queue.closed) {
          detach();
          return Promise.resolve({ value: undefined as unknown as T, done: true });
        }
        return new Promise<IteratorResult<T>>(resolve => {
          cursor.waiters.push({ resolve });
        });
      },
      return(): Promise<IteratorResult<T>> {
        detach();
        return Promise.resolve({ value: undefined as unknown as T, done: true });
      },
    };

    return iter;
  }

  [Symbol.asyncIterator](): AsyncIterableIterator<T> {
    return this.reader();
  }

  /** Drop buffer entries that every cursor has already consumed. */
  private trim(): void {
    if (this.cursors.size === 0) {
      const dropped = this.buffer.length;
      if (dropped > 0) {
        this.buffer = [];
        this.base += dropped;
      }
      return;
    }
    let minPos = Infinity;
    for (const cursor of this.cursors) {
      if (cursor.position < minPos) minPos = cursor.position;
    }
    const drop = minPos - this.base;
    if (drop > 0) {
      this.buffer.splice(0, drop);
      this.base += drop;
    }
  }
}
