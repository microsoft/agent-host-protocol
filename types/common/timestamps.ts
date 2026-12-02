const MIN_RFC3339_MS = -62_135_596_800_000; // 0001-01-01T00:00:00.000Z
const MAX_RFC3339_MS = 253_402_300_799_999; // 9999-12-31T23:59:59.999Z

/**
 * Adds a duration (in milliseconds) to an ISO 8601 / RFC 3339 timestamp and
 * returns the result in canonical 4-digit RFC 3339 UTC form
 * (`YYYY-MM-DDTHH:mm:ss.sssZ`), or `undefined` if `timestamp` is unparseable,
 * `duration` is non-finite, or the resulting instant falls outside
 * `[0001-01-01T00:00:00.000Z, 9999-12-31T23:59:59.999Z]`.
 */
export function addMillisecondsToTimestamp(timestamp: string, duration: number): string | undefined {
  if (!Number.isFinite(duration)) {
    return undefined;
  }
  const baseMs = Date.parse(timestamp);
  if (!Number.isFinite(baseMs)) {
    return undefined;
  }
  const totalMs = baseMs + duration;
  if (!Number.isFinite(totalMs) || totalMs < MIN_RFC3339_MS || totalMs > MAX_RFC3339_MS) {
    return undefined;
  }
  return new Date(totalMs).toISOString();
}
