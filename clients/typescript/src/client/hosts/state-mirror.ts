/**
 * Host-aware reducer façade for multi-host consumers.
 *
 * Wraps the existing pure reducers (`rootReducer`, `sessionReducer`,
 * `terminalReducer`, `changesetReducer`) the way a single-host
 * consumer would, but keys session/terminal/changeset state by
 * `(hostId, uri)` so URIs that legitimately collide across hosts (the
 * normal case for session URIs) don't clobber each other.
 *
 * # Event sources are lossy today
 *
 * Both event surfaces the TypeScript SDK exposes are
 * {@link AsyncBroadcastQueue}-backed and **drop envelopes on slow
 * consumers** once their buffer fills:
 *
 * - {@link MultiHostClient.events} — the cross-host fan-in.
 * - {@link AhpClient.subscribe} / {@link AhpClient.attachSubscription}
 *   — per-channel {@link Subscription}.
 *
 * Neither survives a reconnect's replayed envelopes the way the Swift
 * SDK's per-channel `events(host:uri:)` does. A dropped envelope (or
 * a missed-because-reconnected envelope) permanently desyncs the
 * mirror for that `(host, channel)` until it's re-seeded from a fresh
 * snapshot via {@link MultiHostStateMirror.applySnapshot}. Consume
 * with that in mind — the mirror is the right shape for multi-host UI
 * state, but the SDK doesn't yet ship a lossless feeder.
 *
 * @module client/hosts/state-mirror
 */

import { ActionType, type ActionEnvelope } from '../../types/common/actions.js';
import type { Snapshot, URI } from '../../types/common/state.js';
import type {
  AnnotationsAction,
  AutomationAction,
  AutomationRunAction,
  ChangesetAction,
  ChatAction,
  ModelResponseAction,
  ResourceWatchAction,
  RootAction,
  SearchAction,
  SessionAction,
  TerminalAction,
} from '../../types/action-origin.generated.js';
import type { AnnotationsState } from '../../types/channels-annotations/state.js';
import type { ChangesetState } from '../../types/channels-changeset/state.js';
import type { ChatState } from '../../types/channels-chat/state.js';
import type { CanvasState } from '../../types/channels-canvas/state.js';
import type { ResourceWatchState } from '../../types/channels-resource-watch/state.js';
import type { RootState } from '../../types/channels-root/state.js';
import type { SessionState } from '../../types/channels-session/state.js';
import type { TerminalState } from '../../types/channels-terminal/state.js';
import type { AutomationEntry, AutomationState } from '../../types/channels-automation/state.js';
import type { AutomationRunState } from '../../types/channels-automation-run/state.js';
import type { SearchState } from '../../types/channels-search/state.js';
import type { ModelResponseState } from '../../types/channels-model-response/state.js';
import { annotationsReducer } from '../../types/channels-annotations/reducer.js';
import { changesetReducer } from '../../types/channels-changeset/reducer.js';
import { chatReducer } from '../../types/channels-chat/reducer.js';
import { canvasReducer } from '../../types/channels-canvas/reducer.js';
import { resourceWatchReducer } from '../../types/channels-resource-watch/reducer.js';
import { rootReducer } from '../../types/channels-root/reducer.js';
import { sessionReducer } from '../../types/channels-session/reducer.js';
import { terminalReducer } from '../../types/channels-terminal/reducer.js';
import { automationReducer } from '../../types/channels-automation/reducer.js';
import { automationRunReducer } from '../../types/channels-automation-run/reducer.js';
import { searchReducer } from '../../types/channels-search/reducer.js';
import { modelResponseReducer } from '../../types/channels-model-response/reducer.js';
import { ROOT_RESOURCE_URI, type HostId, type HostSubscriptionEvent } from './types.js';
import { isCanvasState } from '../canvas-state.js';

const INITIAL_ROOT: RootState = { agents: [] };
const AUTOMATIONS_URI = 'ahp-automations://' as const;

/**
 * Compound key tagging a channel URI with the host that produced it.
 *
 * Session, terminal, and changeset URIs aren't globally unique across
 * hosts — `ahp-session:/s1` on Host A and `ahp-session:/s1` on Host B
 * are different resources. Compose into a string for Map keys so we
 * don't depend on reference identity.
 *
 * The encoding is length-prefixed (`${hostId.length}\0${hostId}${uri}`)
 * rather than a plain separator-joined string so that any character
 * (including `\0`) inside a {@link HostId} or {@link URI} is
 * unambiguous. Two different (`hostId`, `uri`) pairs always produce
 * distinct keys.
 */
export interface HostedResourceKey {
  readonly hostId: HostId;
  readonly uri: URI;
}

/**
 * Build a Map-stable key string from a {@link HostedResourceKey}.
 *
 * The encoding is length-prefixed so it stays unambiguous even when
 * a {@link HostId} contains `\0` or other characters that would
 * otherwise collide with the separator.
 */
export function hostedResourceKey(hostId: HostId, uri: URI): string {
  return `${hostId.length}\x00${hostId}${uri}`;
}

/** @internal Length-prefixed `hostId` prefix shared by all of a host's resource keys. */
function hostedResourceKeyPrefix(hostId: HostId): string {
  return `${hostId.length}\x00${hostId}`;
}

/**
 * In-memory mirror of per-host root/session/terminal/changeset state,
 * fed by {@link ActionEnvelope}s and snapshot states tagged with their
 * host of origin.
 *
 * Single-host consumers should keep using {@link AhpStateMirror}; this
 * type adds the host dimension necessary for multi-host UIs.
 *
 * See the module-level docs for a warning about lossy event sources.
 */
export class MultiHostStateMirror {
  private readonly rootStatesMap = new Map<HostId, RootState>();
  private readonly sessionsMap = new Map<string, SessionState>();
  private readonly chatsMap = new Map<string, ChatState>();
  private readonly canvasesMap = new Map<string, CanvasState>();
  private readonly terminalsMap = new Map<string, TerminalState>();
  private readonly changesetsMap = new Map<string, ChangesetState>();
  private readonly annotationsMap = new Map<string, AnnotationsState>();
  private readonly resourceWatchesMap = new Map<string, ResourceWatchState>();
  private readonly automationCatalogsMap = new Map<HostId, AutomationState>();
  private readonly automationsMap = new Map<string, AutomationEntry>();
  private readonly automationRunsMap = new Map<string, AutomationRunState>();
  private readonly searchesMap = new Map<string, SearchState>();
  private readonly modelResponsesMap = new Map<string, ModelResponseState>();

  /** All known root states keyed by host. */
  get rootStates(): ReadonlyMap<HostId, RootState> {
    return this.rootStatesMap;
  }

  /** All known session states keyed by `hostedResourceKey(hostId, uri)`. */
  get sessions(): ReadonlyMap<string, SessionState> {
    return this.sessionsMap;
  }

  /** All known chat states keyed by `hostedResourceKey(hostId, uri)`. */
  get chats(): ReadonlyMap<string, ChatState> {
    return this.chatsMap;
  }

  /** Live canvases keyed by `hostedResourceKey(hostId, uri)`. */
  get canvases(): ReadonlyMap<string, CanvasState> {
    return this.canvasesMap;
  }

  /** All known terminal states keyed by `hostedResourceKey(hostId, uri)`. */
  get terminals(): ReadonlyMap<string, TerminalState> {
    return this.terminalsMap;
  }

  /** All known changeset states keyed by `hostedResourceKey(hostId, uri)`. */
  get changesets(): ReadonlyMap<string, ChangesetState> {
    return this.changesetsMap;
  }

  /** All known annotations channels keyed by `hostedResourceKey(hostId, uri)`. */
  get annotations(): ReadonlyMap<string, AnnotationsState> {
    return this.annotationsMap;
  }

  /** All known resource watches keyed by `hostedResourceKey(hostId, uri)`. */
  get resourceWatches(): ReadonlyMap<string, ResourceWatchState> {
    return this.resourceWatchesMap;
  }

  /** Automation catalogue state keyed by host. */
  get automationCatalogs(): ReadonlyMap<HostId, AutomationState> {
    return this.automationCatalogsMap;
  }

  /** Catalogued automations keyed by `hostedResourceKey(hostId, resource)`. */
  get automations(): ReadonlyMap<string, AutomationEntry> {
    return this.automationsMap;
  }

  get automationRuns(): ReadonlyMap<string, AutomationRunState> {
    return this.automationRunsMap;
  }

  /** Searches keyed by `hostedResourceKey(hostId, uri)`. */
  get searches(): ReadonlyMap<string, SearchState> {
    return this.searchesMap;
  }

  /** Model responses keyed by `hostedResourceKey(hostId, uri)`. */
  get modelResponses(): ReadonlyMap<string, ModelResponseState> {
    return this.modelResponsesMap;
  }


  /** Look up the root state for `hostId`. */
  getRoot(hostId: HostId): RootState | undefined {
    return this.rootStatesMap.get(hostId);
  }

  /** Look up a session by `(hostId, uri)`. */
  getSession(hostId: HostId, uri: URI): SessionState | undefined {
    return this.sessionsMap.get(hostedResourceKey(hostId, uri));
  }

  /** Look up a chat by `(hostId, uri)`. */
  getChat(hostId: HostId, uri: URI): ChatState | undefined {
    return this.chatsMap.get(hostedResourceKey(hostId, uri));
  }

  getCanvas(hostId: HostId, uri: URI): CanvasState | undefined {
    return this.canvasesMap.get(hostedResourceKey(hostId, uri));
  }

  /** Look up a terminal by `(hostId, uri)`. */
  getTerminal(hostId: HostId, uri: URI): TerminalState | undefined {
    return this.terminalsMap.get(hostedResourceKey(hostId, uri));
  }

  /** Look up a changeset by `(hostId, uri)`. */
  getChangeset(hostId: HostId, uri: URI): ChangesetState | undefined {
    return this.changesetsMap.get(hostedResourceKey(hostId, uri));
  }

  /** Look up an annotations channel by `(hostId, uri)`. */
  getAnnotations(hostId: HostId, uri: URI): AnnotationsState | undefined {
    return this.annotationsMap.get(hostedResourceKey(hostId, uri));
  }

  /** Look up a resource watch by `(hostId, uri)`. */
  getResourceWatch(hostId: HostId, uri: URI): ResourceWatchState | undefined {
    return this.resourceWatchesMap.get(hostedResourceKey(hostId, uri));
  }

  /** Look up a catalogued automation by `(hostId, uri)`. */
  getAutomation(hostId: HostId, uri: URI): AutomationEntry | undefined {
    return this.automationsMap.get(hostedResourceKey(hostId, uri));
  }

  /** Look up a search by `(hostId, uri)`. */
  getSearch(hostId: HostId, uri: URI): SearchState | undefined {
    return this.searchesMap.get(hostedResourceKey(hostId, uri));
  }

  /** Look up a model response by `(hostId, uri)`. */
  getModelResponse(hostId: HostId, uri: URI): ModelResponseState | undefined {
    return this.modelResponsesMap.get(hostedResourceKey(hostId, uri));
  }

  /**
   * Convenience: apply a {@link HostSubscriptionEvent} produced by
   * {@link MultiHostClient.events}. Action envelopes are routed through
   * the matching reducer; non-action events (session-summary
   * notifications, auth challenges) are ignored — they don't move any
   * of the reducer-tracked state shapes.
   */
  applyEvent(event: HostSubscriptionEvent): void {
    if (event.event.type === 'action') {
      this.applyEnvelope(event.hostId, event.event.params);
    }
  }

  /**
   * Apply a single action envelope scoped to `hostId`. Rejected envelopes
   * are ignored. Routing uses `envelope.channel`: {@link ROOT_RESOURCE_URI}
   * is the root channel; every other URI is identified by the channel the
   * server announces.
   */
  applyEnvelope(hostId: HostId, envelope: ActionEnvelope): void {
    if (envelope.rejectionReason !== undefined) return;
    const { channel, action } = envelope;
    if (channel === ROOT_RESOURCE_URI) {
      const root = this.rootStatesMap.get(hostId) ?? INITIAL_ROOT;
      this.rootStatesMap.set(hostId, rootReducer(root, action as RootAction));
      return;
    }
    if (channel.startsWith('ahp-session:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.sessionsMap.get(key);
      if (!current) return;
      this.sessionsMap.set(key, sessionReducer(current, action as SessionAction));
      return;
    }
    if (channel.startsWith('ahp-chat:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.chatsMap.get(key);
      if (!current) return;
      this.chatsMap.set(key, chatReducer(current, action as ChatAction));
      return;
    }
    if (channel.startsWith('ahp-canvas:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.canvasesMap.get(key);
      if (current === undefined || action.type !== ActionType.CanvasStateChanged) return;
      this.canvasesMap.set(key, canvasReducer(current, action));
      return;
    }
    if (channel.startsWith('ahp-terminal:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.terminalsMap.get(key);
      if (!current) return;
      this.terminalsMap.set(key, terminalReducer(current, action as TerminalAction));
      return;
    }
    if (channel.startsWith('ahp-changeset:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.changesetsMap.get(key);
      if (!current) return;
      this.changesetsMap.set(key, changesetReducer(current, action as ChangesetAction));
      return;
    }
    if (channel.startsWith('ahp-annotations:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.annotationsMap.get(key);
      if (!current) return;
      this.annotationsMap.set(key, annotationsReducer(current, action as AnnotationsAction));
      return;
    }
    if (channel.startsWith('ahp-resource-watch:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.resourceWatchesMap.get(key);
      if (!current) return;
      this.resourceWatchesMap.set(key, resourceWatchReducer(current, action as ResourceWatchAction));
      return;
    }
    if (channel === AUTOMATIONS_URI) {
      const current = this.automationCatalogsMap.get(hostId);
      if (!current) return;
      this.setAutomationCatalog(hostId, automationReducer(current, action as AutomationAction));
      return;
    }
    if (channel.startsWith('ahp-automation-run:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.automationRunsMap.get(key);
      if (!current) return;
      this.automationRunsMap.set(key, automationRunReducer(current, action as AutomationRunAction));
      return;
    }
    if (channel.startsWith('ahp-search:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.searchesMap.get(key);
      if (!current) return;
      this.searchesMap.set(key, searchReducer(current, action as SearchAction));
      return;
    }
    if (channel.startsWith('ahp-model-response:')) {
      const key = hostedResourceKey(hostId, channel);
      const current = this.modelResponsesMap.get(key);
      if (!current) return;
      this.modelResponsesMap.set(key, modelResponseReducer(current, action as ModelResponseAction));
      return;
    }
  }

  /**
   * Seed the mirror from a {@link Snapshot} scoped to `hostId` — root,
   * session, terminal, or changeset as the snapshot's `state` shape
   * dictates.
   */
  applySnapshot(hostId: HostId, snapshot: Snapshot): void {
    const { resource } = snapshot;
    if (resource === ROOT_RESOURCE_URI) {
      this.rootStatesMap.set(hostId, snapshot.state as RootState);
      return;
    }
    const key = hostedResourceKey(hostId, resource);
    if (resource.startsWith('ahp-session:')) {
      this.sessionsMap.set(key, snapshot.state as SessionState);
      return;
    }
    if (resource.startsWith('ahp-chat:')) {
      this.chatsMap.set(key, snapshot.state as ChatState);
      return;
    }
    if (resource.startsWith('ahp-canvas:')) {
      if (!isCanvasState(snapshot.state)) {
        throw new Error('Invalid canvas snapshot state');
      }
      this.canvasesMap.set(key, snapshot.state);
      return;
    }
    if (resource.startsWith('ahp-terminal:')) {
      this.terminalsMap.set(key, snapshot.state as TerminalState);
      return;
    }
    if (resource.startsWith('ahp-changeset:')) {
      this.changesetsMap.set(key, snapshot.state as ChangesetState);
      return;
    }
    if (resource.startsWith('ahp-annotations:')) {
      this.annotationsMap.set(key, snapshot.state as AnnotationsState);
      return;
    }
    if (resource.startsWith('ahp-resource-watch:')) {
      this.resourceWatchesMap.set(key, snapshot.state as ResourceWatchState);
      return;
    }
    if (resource === AUTOMATIONS_URI) {
      this.setAutomationCatalog(hostId, snapshot.state as AutomationState);
      return;
    }
    if (resource.startsWith('ahp-automation-run:')) {
      this.automationRunsMap.set(key, snapshot.state as AutomationRunState);
      return;
    }
    if (resource.startsWith('ahp-search:')) {
      this.searchesMap.set(key, snapshot.state as SearchState);
      return;
    }
    if (resource.startsWith('ahp-model-response:')) {
      this.modelResponsesMap.set(key, snapshot.state as ModelResponseState);
      return;
    }
  }

  /** Drop every slot keyed under `hostId` — root, sessions, terminals, changesets. */
  resetHost(hostId: HostId): void {
    this.rootStatesMap.delete(hostId);
    this.automationCatalogsMap.delete(hostId);
    const prefix = hostedResourceKeyPrefix(hostId);
    for (const key of this.sessionsMap.keys()) {
      if (key.startsWith(prefix)) this.sessionsMap.delete(key);
    }
    for (const key of this.chatsMap.keys()) {
      if (key.startsWith(prefix)) this.chatsMap.delete(key);
    }
    for (const key of this.canvasesMap.keys()) {
      if (key.startsWith(prefix)) this.canvasesMap.delete(key);
    }
    for (const key of this.terminalsMap.keys()) {
      if (key.startsWith(prefix)) this.terminalsMap.delete(key);
    }
    for (const key of this.changesetsMap.keys()) {
      if (key.startsWith(prefix)) this.changesetsMap.delete(key);
    }
    for (const key of this.annotationsMap.keys()) {
      if (key.startsWith(prefix)) this.annotationsMap.delete(key);
    }
    for (const key of this.resourceWatchesMap.keys()) {
      if (key.startsWith(prefix)) this.resourceWatchesMap.delete(key);
    }
    for (const key of this.automationsMap.keys()) {
      if (key.startsWith(prefix)) this.automationsMap.delete(key);
    }
    for (const key of this.automationRunsMap.keys()) {
      if (key.startsWith(prefix)) this.automationRunsMap.delete(key);
    }
    for (const key of this.searchesMap.keys()) {
      if (key.startsWith(prefix)) this.searchesMap.delete(key);
    }
    for (const key of this.modelResponsesMap.keys()) {
      if (key.startsWith(prefix)) this.modelResponsesMap.delete(key);
    }
  }

  /** Drop every host's state. */
  reset(): void {
    this.rootStatesMap.clear();
    this.sessionsMap.clear();
    this.chatsMap.clear();
    this.canvasesMap.clear();
    this.terminalsMap.clear();
    this.changesetsMap.clear();
    this.annotationsMap.clear();
    this.resourceWatchesMap.clear();
    this.automationCatalogsMap.clear();
    this.automationsMap.clear();
    this.automationRunsMap.clear();
    this.searchesMap.clear();
    this.modelResponsesMap.clear();
  }

  private setAutomationCatalog(hostId: HostId, state: AutomationState): void {
    this.automationCatalogsMap.set(hostId, state);
    const prefix = hostedResourceKeyPrefix(hostId);
    for (const key of this.automationsMap.keys()) {
      if (key.startsWith(prefix)) this.automationsMap.delete(key);
    }
    for (const automation of state.entries) {
      this.automationsMap.set(hostedResourceKey(hostId, automation.resource), automation);
    }
  }
}
