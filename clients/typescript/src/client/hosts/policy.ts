/**
 * Reconnect policy used by the per-host supervisor.
 *
 * Mirrors the Rust `ahp::hosts::ReconnectPolicy` surface.
 *
 * @module client/hosts/policy
 */

/**
 * Backoff schedule between reconnect attempts.
 *
 * Discriminated by the `kind` field so consumers can switch on the shape
 * and keep payload validation in one place.
 */
export type Backoff =
  | { readonly kind: 'immediate' }
  | { readonly kind: 'constant'; readonly delayMs: number }
  | {
      readonly kind: 'exponential';
      /** First attempt's delay, in milliseconds. */
      readonly initialMs: number;
      /** Cap on per-attempt delay, in milliseconds. */
      readonly maxMs: number;
      /** Multiplier between attempts. Must be >= 1; smaller values are clamped. */
      readonly multiplier: number;
    };

/**
 * Maximum delay accepted by 32-bit `setTimeout` timers (~24.8 days).
 * Unbounded or non-finite backoff calculations saturate here so callers
 * always pass a finite, non-overflowing delay to `setTimeout`.
 */
const MAX_TIMEOUT_MS = 2 ** 31 - 1;

/** Clamp a delay into `[0, MAX_TIMEOUT_MS]`, falling back to `nanFallback` for `NaN`. */
function clampDelay(value: number, nanFallback: number): number {
  if (Number.isNaN(value)) return nanFallback;
  if (value <= 0) return 0;
  return Math.min(value, MAX_TIMEOUT_MS);
}

/** Compute the delay before the `attempt`-th retry (1-based), in milliseconds. */
export function backoffDelayForAttempt(backoff: Backoff, attempt: number): number {
  const safeAttempt = Number.isNaN(attempt) ? 1 : Math.max(1, Math.floor(attempt));
  switch (backoff.kind) {
    case 'immediate':
      return 0;
    case 'constant':
      return clampDelay(backoff.delayMs, 0);
    case 'exponential': {
      const initialMs = clampDelay(backoff.initialMs, 0);
      const maxMs = clampDelay(backoff.maxMs, initialMs);
      if (initialMs === 0 || maxMs === 0) return 0;
      const multiplier = Number.isNaN(backoff.multiplier) ? 1 : Math.max(1, backoff.multiplier);
      if (multiplier === 1) return Math.min(initialMs, maxMs);
      const exp = safeAttempt - 1;
      const scaled = initialMs * Math.pow(multiplier, exp);
      return Number.isFinite(scaled) ? Math.min(scaled, maxMs) : maxMs;
    }
  }
}

/**
 * Reconnect behaviour for a single host. The supervisor enters a
 * reconnect loop whenever an established connection drops unexpectedly.
 * Use {@link disabledPolicy} to opt out entirely.
 */
export interface ReconnectPolicy {
  /** Backoff schedule between attempts. */
  readonly backoff: Backoff;
  /**
   * Random jitter applied to each computed backoff. The actual delay
   * is uniformly sampled from `[delay * (1 - jitter), delay * (1 + jitter)]`.
   * `0` disables jitter. Values are clamped to `[0, 1]`.
   */
  readonly jitter: number;
  /**
   * Maximum number of consecutive attempts before giving up. `null`
   * retries forever. `0` disables reconnect entirely (one failure
   * leaves the host in `failed`).
   */
  readonly maxAttempts: number | null;
  /**
   * When `true`, the attempt counter resets to zero after a successful
   * connection so the next reconnect starts at the initial backoff.
   */
  readonly resetOnSuccess: boolean;
}

/**
 * Compute the delay before the `attempt`-th retry, applying jitter via
 * the supplied random sample in `[0, 1]`.
 *
 * Exposed so tests can drive it deterministically; the runtime passes a
 * real `Math.random()` sample.
 */
export function delayWithJitter(
  policy: ReconnectPolicy,
  attempt: number,
  sample: number,
): number {
  const base = backoffDelayForAttempt(policy.backoff, attempt);
  if (Number.isNaN(policy.jitter) || policy.jitter <= 0 || base === 0) return base;
  const jitter = Math.min(1, Math.max(0, policy.jitter));
  const clamped = Number.isNaN(sample) ? 0.5 : Math.min(1, Math.max(0, sample));
  const factor = 1 + (clamped * 2 - 1) * jitter;
  return clampDelay(base * factor, base);
}

/** Whether `attempt` exceeds the policy's `maxAttempts`. */
export function attemptsExhausted(policy: ReconnectPolicy, attempt: number): boolean {
  if (policy.maxAttempts === null) return false;
  if (Number.isNaN(policy.maxAttempts)) return true;
  const safeAttempt = Number.isNaN(attempt) ? 1 : attempt;
  return safeAttempt > policy.maxAttempts;
}

/**
 * Disable reconnects entirely. Use this when the consumer wants to
 * drive reconnect logic itself.
 */
export function disabledPolicy(): ReconnectPolicy {
  return {
    backoff: { kind: 'immediate' },
    jitter: 0,
    maxAttempts: 0,
    resetOnSuccess: true,
  };
}

/** Retry forever with no backoff. Useful for tests; not production. */
export function immediateForeverPolicy(): ReconnectPolicy {
  return {
    backoff: { kind: 'immediate' },
    jitter: 0,
    maxAttempts: null,
    resetOnSuccess: true,
  };
}

/**
 * Sensible default: exponential backoff from 250 ms up to 30 s,
 * 25% jitter, retry forever, reset on success.
 */
export function exponentialPolicy(): ReconnectPolicy {
  return {
    backoff: {
      kind: 'exponential',
      initialMs: 250,
      maxMs: 30_000,
      multiplier: 2,
    },
    jitter: 0.25,
    maxAttempts: null,
    resetOnSuccess: true,
  };
}

/** Default policy used by {@link HostConfig} when none is supplied. */
export function defaultReconnectPolicy(): ReconnectPolicy {
  return exponentialPolicy();
}
