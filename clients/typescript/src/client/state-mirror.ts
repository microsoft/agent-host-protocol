/**
 * Convenience reducer-driven state store, mirroring the Swift
 * `AHPStateMirror` and the Rust reducers example.
 *
 * Tracks root, session, canvas, terminal, changeset, automation catalogue,
 * automation-run, search, and model response state. Apply {@link Snapshot}s and {@link ActionEnvelope}s and
 * the mirror keeps those resources up to date via the generated reducers.
 *
 * Useful for simple clients. Larger apps will usually keep their own
 * state and call the reducers directly.
 *
 * @module client/state-mirror
 */

import { ActionType, type ActionEnvelope } from '../types/common/actions.js';
import type { Snapshot, URI } from '../types/common/state.js';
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
} from '../types/action-origin.generated.js';
import type { AnnotationsState } from '../types/channels-annotations/state.js';
import type { ChangesetState } from '../types/channels-changeset/state.js';
import type { ChatState } from '../types/channels-chat/state.js';
import type { CanvasState } from '../types/channels-canvas/state.js';
import type { ResourceWatchState } from '../types/channels-resource-watch/state.js';
import type { RootState } from '../types/channels-root/state.js';
import type { SessionState } from '../types/channels-session/state.js';
import type { TerminalState } from '../types/channels-terminal/state.js';
import type { AutomationEntry, AutomationState } from '../types/channels-automation/state.js';
import type { AutomationRunState } from '../types/channels-automation-run/state.js';
import type { SearchState } from '../types/channels-search/state.js';
import type { ModelResponseState } from '../types/channels-model-response/state.js';
import { annotationsReducer } from '../types/channels-annotations/reducer.js';
import { changesetReducer } from '../types/channels-changeset/reducer.js';
import { chatReducer } from '../types/channels-chat/reducer.js';
import { canvasReducer } from '../types/channels-canvas/reducer.js';
import { resourceWatchReducer } from '../types/channels-resource-watch/reducer.js';
import { rootReducer } from '../types/channels-root/reducer.js';
import { sessionReducer } from '../types/channels-session/reducer.js';
import { terminalReducer } from '../types/channels-terminal/reducer.js';
import { automationReducer } from '../types/channels-automation/reducer.js';
import { automationRunReducer } from '../types/channels-automation-run/reducer.js';
import { searchReducer } from '../types/channels-search/reducer.js';
import { modelResponseReducer } from '../types/channels-model-response/reducer.js';
import { isCanvasState } from './canvas-state.js';

const ROOT_URI = 'ahp-root://' as const;
const AUTOMATIONS_URI = 'ahp-automations://' as const;

const INITIAL_ROOT: RootState = { agents: [] };
const INITIAL_AUTOMATION_CATALOG: AutomationState = { entries: [] };

/** Reducer-driven state container synchronised with server events. */
export class AhpStateMirror {
  private rootState: RootState = INITIAL_ROOT;
  private readonly sessionsMap = new Map<URI, SessionState>();
  private readonly chatsMap = new Map<URI, ChatState>();
  private readonly canvasesMap = new Map<URI, CanvasState>();
  private readonly terminalsMap = new Map<URI, TerminalState>();
  private readonly changesetsMap = new Map<URI, ChangesetState>();
  private readonly annotationsMap = new Map<URI, AnnotationsState>();
  private readonly resourceWatchesMap = new Map<URI, ResourceWatchState>();
  private automationCatalogState: AutomationState = INITIAL_AUTOMATION_CATALOG;
  private readonly automationsMap = new Map<URI, AutomationEntry>();
  private readonly automationRunsMap = new Map<URI, AutomationRunState>();
  private readonly searchesMap = new Map<URI, SearchState>();
  private readonly modelResponsesMap = new Map<URI, ModelResponseState>();

  /** Current root state. */
  get root(): RootState {
    return this.rootState;
  }

  /** All known sessions keyed by URI. */
  get sessions(): ReadonlyMap<URI, SessionState> {
    return this.sessionsMap;
  }

  /** All known chats keyed by URI. */
  get chats(): ReadonlyMap<URI, ChatState> {
    return this.chatsMap;
  }

  /** All known live canvases keyed by their channel URI. */
  get canvases(): ReadonlyMap<URI, CanvasState> {
    return this.canvasesMap;
  }

  /** All known terminals keyed by URI. */
  get terminals(): ReadonlyMap<URI, TerminalState> {
    return this.terminalsMap;
  }

  /** All known changesets keyed by URI. */
  get changesets(): ReadonlyMap<URI, ChangesetState> {
    return this.changesetsMap;
  }

  /** All known annotations channels keyed by URI. */
  get annotations(): ReadonlyMap<URI, AnnotationsState> {
    return this.annotationsMap;
  }

  /** All known resource watches keyed by URI. */
  get resourceWatches(): ReadonlyMap<URI, ResourceWatchState> {
    return this.resourceWatchesMap;
  }

  /** Current automation catalogue state. */
  get automationCatalog(): AutomationState {
    return this.automationCatalogState;
  }

  /** All catalogued automations keyed by their stable resource URI. */
  get automations(): ReadonlyMap<URI, AutomationEntry> {
    return this.automationsMap;
  }

  get automationRuns(): ReadonlyMap<URI, AutomationRunState> {
    return this.automationRunsMap;
  }

  /** All known searches keyed by their channel URI. */
  get searches(): ReadonlyMap<URI, SearchState> {
    return this.searchesMap;
  }

  /** All known model responses keyed by their channel URI. */
  get modelResponses(): ReadonlyMap<URI, ModelResponseState> {
    return this.modelResponsesMap;
  }


  /** Look up a session by URI. */
  getSession(uri: URI): SessionState | undefined {
    return this.sessionsMap.get(uri);
  }

  /** Look up a chat by URI. */
  getChat(uri: URI): ChatState | undefined {
    return this.chatsMap.get(uri);
  }

  getCanvas(uri: URI): CanvasState | undefined {
    return this.canvasesMap.get(uri);
  }

  /** Look up a terminal by URI. */
  getTerminal(uri: URI): TerminalState | undefined {
    return this.terminalsMap.get(uri);
  }

  /** Look up an annotations channel by URI. */
  getAnnotations(uri: URI): AnnotationsState | undefined {
    return this.annotationsMap.get(uri);
  }

  /** Look up a resource watch by URI. */
  getResourceWatch(uri: URI): ResourceWatchState | undefined {
    return this.resourceWatchesMap.get(uri);
  }

  /** Look up a catalogued automation by URI. */
  getAutomation(uri: URI): AutomationEntry | undefined {
    return this.automationsMap.get(uri);
  }

  /** Look up a search by its channel URI. */
  getSearch(uri: URI): SearchState | undefined {
    return this.searchesMap.get(uri);
  }

  /** Look up a model response by its channel URI. */
  getModelResponse(uri: URI): ModelResponseState | undefined {
    return this.modelResponsesMap.get(uri);
  }

  /**
   * Apply a server snapshot, replacing the state for the resource the
   * snapshot covers.
   */
  applySnapshot(snapshot: Snapshot): void {
    const resource = snapshot.resource;
    if (resource === ROOT_URI) {
      this.rootState = snapshot.state as RootState;
      return;
    }
    if (resource.startsWith('ahp-session:')) {
      this.sessionsMap.set(resource, snapshot.state as SessionState);
      return;
    }
    if (resource.startsWith('ahp-chat:')) {
      this.chatsMap.set(resource, snapshot.state as ChatState);
      return;
    }
    if (resource.startsWith('ahp-canvas:')) {
      if (!isCanvasState(snapshot.state)) {
        throw new Error('Invalid canvas snapshot state');
      }
      this.canvasesMap.set(resource, snapshot.state);
      return;
    }
    if (resource.startsWith('ahp-terminal:')) {
      this.terminalsMap.set(resource, snapshot.state as TerminalState);
      return;
    }
    if (resource.startsWith('ahp-changeset:')) {
      this.changesetsMap.set(resource, snapshot.state as ChangesetState);
      return;
    }
    if (resource.startsWith('ahp-annotations:')) {
      this.annotationsMap.set(resource, snapshot.state as AnnotationsState);
      return;
    }
    if (resource.startsWith('ahp-resource-watch:')) {
      this.resourceWatchesMap.set(resource, snapshot.state as ResourceWatchState);
      return;
    }
    if (resource === AUTOMATIONS_URI) {
      this.setAutomationCatalog(snapshot.state as AutomationState);
      return;
    }
    if (resource.startsWith('ahp-automation-run:')) {
      this.automationRunsMap.set(resource, snapshot.state as AutomationRunState);
      return;
    }
    if (resource.startsWith('ahp-search:')) {
      this.searchesMap.set(resource, snapshot.state as SearchState);
      return;
    }
    if (resource.startsWith('ahp-model-response:')) {
      this.modelResponsesMap.set(resource, snapshot.state as ModelResponseState);
      return;
    }
  }

  /**
   * Apply a server-pushed {@link ActionEnvelope}, routing through the
   * matching reducer. Rejected envelopes and unknown channels are ignored.
   *
   * The channel-based routing here discriminates which reducer applies;
   * the action is cast to the appropriate per-channel subset (the
   * `RootAction` / `SessionAction` / `TerminalAction` / `ChangesetAction`
   * unions generated from `@clientDispatchable` annotations) because
   * TypeScript cannot infer that narrowing from the channel string alone.
   */
  apply(envelope: ActionEnvelope): void {
    if (envelope.rejectionReason !== undefined) return;
    const { channel, action } = envelope;
    if (channel === ROOT_URI) {
      this.rootState = rootReducer(this.rootState, action as RootAction);
      return;
    }
    if (channel.startsWith('ahp-session:')) {
      const current = this.sessionsMap.get(channel);
      if (!current) return;
      this.sessionsMap.set(channel, sessionReducer(current, action as SessionAction));
      return;
    }
    if (channel.startsWith('ahp-chat:')) {
      const current = this.chatsMap.get(channel);
      if (!current) return;
      this.chatsMap.set(channel, chatReducer(current, action as ChatAction));
      return;
    }
    if (channel.startsWith('ahp-canvas:')) {
      const current = this.canvasesMap.get(channel);
      if (current === undefined || action.type !== ActionType.CanvasStateChanged) return;
      this.canvasesMap.set(channel, canvasReducer(current, action));
      return;
    }
    if (channel.startsWith('ahp-terminal:')) {
      const current = this.terminalsMap.get(channel);
      if (!current) return;
      this.terminalsMap.set(channel, terminalReducer(current, action as TerminalAction));
      return;
    }
    if (channel.startsWith('ahp-changeset:')) {
      const current = this.changesetsMap.get(channel);
      if (!current) return;
      this.changesetsMap.set(channel, changesetReducer(current, action as ChangesetAction));
      return;
    }
    if (channel.startsWith('ahp-annotations:')) {
      const current = this.annotationsMap.get(channel);
      if (!current) return;
      this.annotationsMap.set(channel, annotationsReducer(current, action as AnnotationsAction));
      return;
    }
    if (channel.startsWith('ahp-resource-watch:')) {
      const current = this.resourceWatchesMap.get(channel);
      if (!current) return;
      this.resourceWatchesMap.set(channel, resourceWatchReducer(current, action as ResourceWatchAction));
      return;
    }
    if (channel === AUTOMATIONS_URI) {
      this.setAutomationCatalog(automationReducer(this.automationCatalogState, action as AutomationAction));
      return;
    }
    if (channel.startsWith('ahp-automation-run:')) {
      const current = this.automationRunsMap.get(channel);
      if (!current) return;
      this.automationRunsMap.set(channel, automationRunReducer(current, action as AutomationRunAction));
      return;
    }
    if (channel.startsWith('ahp-search:')) {
      const current = this.searchesMap.get(channel);
      if (!current) return;
      this.searchesMap.set(channel, searchReducer(current, action as SearchAction));
      return;
    }
    if (channel.startsWith('ahp-model-response:')) {
      const current = this.modelResponsesMap.get(channel);
      if (!current) return;
      this.modelResponsesMap.set(channel, modelResponseReducer(current, action as ModelResponseAction));
      return;
    }
  }

  private setAutomationCatalog(state: AutomationState): void {
    this.automationCatalogState = state;
    this.automationsMap.clear();
    for (const automation of state.entries) {
      this.automationsMap.set(automation.resource, automation);
    }
  }
}
