//! Per-host supervisor task.
//!
//! Owns the current [`Client`], the reconnect state machine, and the
//! per-host root-state mirror plus session-summary cache. Receives
//! commands over an mpsc channel from [`super::MultiHostClient`] and
//! forwards inbound events to the multi-host fan-in broadcasts.

use std::collections::{BTreeMap, HashMap, VecDeque};
use std::sync::Arc;
use std::time::SystemTime;

use ahp_types::actions::{ActionEnvelope, StateAction};
use ahp_types::commands::{
    ListSessionsParams, ListSessionsResult, ReconnectResult, SubscribeParams, SubscribeResult,
};
use ahp_types::common::{Uri, ROOT_RESOURCE_URI};
use ahp_types::state::{RootState, SessionSummary, SnapshotState};
use tokio::sync::{broadcast, mpsc, oneshot, Notify};
use tokio::task::{JoinError, JoinHandle, JoinSet};

use crate::reducers::{apply_action_to_root, ReduceOutcome};
use crate::{Client, ClientError, ClientEvent, DispatchHandle, StreamReceive, SubscriptionEvent};

use super::types::{
    HostConfig, HostError, HostEvent, HostInternal, HostShared, HostState, HostSubscriptionEvent,
};

/// Commands the runtime accepts from the [`MultiHostClient`].
pub(super) enum HostCommand {
    Reconnect {
        reply: oneshot::Sender<()>,
    },
    Subscribe {
        uri: String,
        reply: oneshot::Sender<Result<SubscribeResult, HostError>>,
    },
    Unsubscribe {
        uri: String,
        reply: oneshot::Sender<Result<(), HostError>>,
    },
    Dispatch {
        channel: Uri,
        action: Box<StateAction>,
        reply: oneshot::Sender<Result<DispatchHandle, HostError>>,
    },
}

/// Subscribes one connection may have in flight. Each waits for a snapshot,
/// so running them one at a time lets a slow one hold up every later command.
const MAX_CONCURRENT_SUBSCRIBES: usize = 8;

type SubscribeReply = oneshot::Sender<Result<SubscribeResult, HostError>>;
type UnsubscribeReply = oneshot::Sender<Result<(), HostError>>;

/// A subscribe or unsubscribe for one channel.
enum ChannelOp {
    Subscribe(SubscribeReply),
    Unsubscribe(UnsubscribeReply),
}

impl ChannelOp {
    fn into_command(self, uri: String) -> HostCommand {
        match self {
            ChannelOp::Subscribe(reply) => HostCommand::Subscribe { uri, reply },
            ChannelOp::Unsubscribe(reply) => HostCommand::Unsubscribe { uri, reply },
        }
    }
}

/// Subscribes running on the current connection.
///
/// They run off the select loop so inbound events keep flowing while they
/// wait for snapshots. A channel with a running subscribe queues later ops
/// for that channel behind it, so each channel still sees its ops in
/// arrival order; `queued` has an entry exactly for those channels.
#[derive(Default)]
struct ChannelOps {
    tasks: JoinSet<FinishedSubscribe>,
    queued: HashMap<String, VecDeque<ChannelOp>>,
}

/// A subscribe task's channel, caller and result.
type FinishedSubscribe = (String, SubscribeReply, Result<SubscribeResult, HostError>);

/// Inbox handle exposed to the multi-host facade.
pub(super) struct HostHandleTx {
    pub(super) cmd_tx: mpsc::Sender<HostCommand>,
    pub(super) shared: Arc<HostShared>,
    pub(super) shutdown_signal: Arc<Notify>,
    pub(super) join: JoinHandle<()>,
}

impl HostHandleTx {
    /// Initiate shutdown.
    ///
    /// Notifies the supervisor (which interrupts in-flight `connect_once`
    /// or backoff sleeps), drops the command channel so the runtime sees
    /// the disconnect, and awaits the join handle.
    ///
    /// Uses [`Notify::notify_one`] (rather than `notify_waiters`) so the
    /// signal queues a permit if the supervisor isn't yet awaiting on
    /// it — this avoids a race where shutdown is called before the
    /// supervisor's first `select!` has registered as a waiter.
    pub(super) async fn shutdown(self) {
        self.shared.lock().await.shut_down = true;
        self.shutdown_signal.notify_one();
        drop(self.cmd_tx);
        let _ = self.join.await;
    }
}

/// Spawn a runtime for `config` and return its inbox.
///
/// `resolved_client_id` is the post-resolution `clientId` that the
/// supervisor should send on every `initialize` / `reconnect`. It's
/// resolved on the [`super::MultiHostClient`] side before the spawn so
/// the runtime never has to await on the [`super::ClientIdStore`].
pub(super) fn spawn(
    config: HostConfig,
    resolved_client_id: String,
    fan_out: broadcast::Sender<HostSubscriptionEvent>,
    host_events: broadcast::Sender<HostEvent>,
) -> HostHandleTx {
    let initial = HostInternal {
        id: config.id.clone(),
        label: config.label.clone(),
        client_id: resolved_client_id.clone(),
        state: HostState::Disconnected,
        last_error: None,
        last_connected_at: None,
        protocol_version: None,
        server_seq: 0,
        default_directory: None,
        automations: None,
        root_state: RootState {
            agents: vec![],
            active_sessions: None,
            terminals: None,
            config: None,
            model_sources: None,
            meta: None,
        },
        subscriptions: config.initial_subscriptions.clone(),
        completion_trigger_characters: vec![],
        session_summaries: BTreeMap::new(),
        generation: 0,
        current_client: None,
        shut_down: false,
    };
    let shared = HostShared::new(initial);
    let shutdown_signal = Arc::new(Notify::new());

    let (cmd_tx, cmd_rx) = mpsc::channel(32);
    let runtime = HostRuntime {
        client_id: resolved_client_id,
        config,
        cmd_rx,
        shared: shared.clone(),
        fan_out,
        host_events,
        shutdown_signal: shutdown_signal.clone(),
    };
    let runtime_shared = shared.clone();
    let join = tokio::spawn(async move {
        runtime.run().await;
        runtime_shared.lock().await.shut_down = true;
    });

    HostHandleTx {
        cmd_tx,
        shared,
        shutdown_signal,
        join,
    }
}

struct HostRuntime {
    config: HostConfig,
    client_id: String,
    cmd_rx: mpsc::Receiver<HostCommand>,
    shared: Arc<HostShared>,
    fan_out: broadcast::Sender<HostSubscriptionEvent>,
    host_events: broadcast::Sender<HostEvent>,
    shutdown_signal: Arc<Notify>,
}

enum InnerOutcome {
    /// The connection ended. Reconnect according to policy.
    Disconnected,
    /// A manual reconnect was requested. Reconnect immediately, ignoring
    /// the current backoff schedule.
    ManualReconnect,
    /// A shutdown command was received (or the inbox closed). Tear down.
    Shutdown,
}

enum SleepOutcome {
    /// Backoff sleep elapsed naturally; proceed with the scheduled retry.
    Elapsed,
    /// A manual reconnect woke the supervisor early; reset the retry budget.
    ManualReconnect,
    /// Shutdown was requested while sleeping.
    Shutdown,
}

impl HostRuntime {
    async fn run(mut self) {
        // Announce the host so consumers can wire up UI before the first connect.
        let _ = self.host_events.send(HostEvent::Added {
            host_id: self.config.id.clone(),
        });

        // Number of reconnect attempts performed so far (0 during the initial
        // connect or right after a manual reconnect / reset-on-success).
        let mut attempt: u32 = 0;
        let mut is_reconnect = false;
        loop {
            if !is_reconnect {
                self.set_state(HostState::Connecting, None).await;
            } else {
                self.set_state(HostState::Reconnecting { attempt }, None)
                    .await;
            }

            // Race the connect attempt with shutdown. A hung transport
            // factory (or a slow handshake) would otherwise block
            // `remove_host` for the request timeout — or indefinitely
            // if the factory never returns.
            let shutdown = self.shutdown_signal.clone();
            let connect = tokio::select! {
                result = self.connect_once() => Some(result),
                _ = shutdown.notified() => None,
            };

            let connect_result = match connect {
                Some(r) => r,
                None => break,
            };

            match connect_result {
                Ok(events) => {
                    if self.config.reconnect_policy.reset_on_success {
                        attempt = 0;
                    }
                    let outcome = self.run_connection(events).await;
                    self.tear_down_client().await;
                    match outcome {
                        InnerOutcome::Shutdown => break,
                        InnerOutcome::ManualReconnect => {
                            // Reset attempt counter for manual reconnect — the
                            // user explicitly asked us to try again now.
                            attempt = 0;
                            is_reconnect = false;
                            continue;
                        }
                        InnerOutcome::Disconnected => {
                            // Fall through to the policy check below.
                        }
                    }
                }
                Err(err) => {
                    let arc_err = Arc::new(err);
                    tracing::warn!(
                        host_id = %self.config.id,
                        attempt,
                        error = %arc_err,
                        "host connect failed"
                    );
                    {
                        let mut state = self.shared.lock().await;
                        state.last_error = Some(arc_err);
                    }
                }
            }

            // Decide whether to schedule the next reconnect attempt (1-based).
            let next_attempt = attempt.saturating_add(1);
            if self
                .config
                .reconnect_policy
                .attempts_exhausted(next_attempt)
            {
                let last_error = self.shared.lock().await.last_error.clone();
                let error = last_error.unwrap_or_else(|| Arc::new(ClientError::Shutdown));
                self.set_state(
                    HostState::Failed {
                        error: error.clone(),
                    },
                    Some(error),
                )
                .await;
                // Stay alive so commands can still inspect state, request manual
                // reconnect, or shutdown the host.
                if !self.wait_for_manual_reconnect_or_shutdown().await {
                    break;
                }
                attempt = 0;
                is_reconnect = false;
                continue;
            }

            attempt = next_attempt;
            is_reconnect = true;
            let delay = self
                .config
                .reconnect_policy
                .delay_with_jitter(attempt, jitter_sample());
            match self.sleep_or_command(delay).await {
                SleepOutcome::Elapsed => {}
                SleepOutcome::ManualReconnect => {
                    attempt = 0;
                    is_reconnect = false;
                }
                SleepOutcome::Shutdown => break,
            }
        }
    }

    async fn connect_once(&mut self) -> Result<crate::ClientEventStream, ClientError> {
        let transport = self
            .config
            .transport_factory
            .open_transport(self.config.id.clone())
            .await?;

        let client = Client::connect(transport, self.config.client_config.clone()).await?;

        // Attach the events receiver BEFORE the initialize/reconnect
        // handshake so any notifications the server pushes between the
        // handshake response and the moment we enter `run_connection`
        // are captured rather than dropped.
        let events = client.events();

        // Decide between initialize and reconnect based on prior state.
        let handshake = async {
            let snapshot = self.shared.lock().await;
            let can_reconnect = snapshot.server_seq > 0 && !snapshot.subscriptions.is_empty();
            let subscriptions = snapshot.subscriptions.clone();
            let server_seq = snapshot.server_seq;
            drop(snapshot);

            if can_reconnect {
                match client
                    .reconnect(self.client_id.clone(), server_seq, subscriptions.clone())
                    .await
                {
                    Ok(result) => Ok((subscriptions, server_seq, None, Some(result))),
                    Err(ClientError::Rpc(_)) => {
                        // Server refused reconnect (likely too much state has
                        // elapsed); fall back to initialize.
                        let init = client
                            .initialize(
                                self.client_id.clone(),
                                vec![ahp_types::PROTOCOL_VERSION.to_string()],
                                subscriptions.clone(),
                            )
                            .await?;
                        let new_seq = init.server_seq;
                        Ok((subscriptions, new_seq, Some(init), None))
                    }
                    Err(other) => Err(other),
                }
            } else {
                let init = client
                    .initialize(
                        self.client_id.clone(),
                        vec![ahp_types::PROTOCOL_VERSION.to_string()],
                        subscriptions.clone(),
                    )
                    .await?;
                let new_seq = init.server_seq;
                Ok((subscriptions, new_seq, Some(init), None))
            }
        }
        .await;

        let (subscriptions, server_seq_after, init_result, reconnect_result) = match handshake {
            Ok(res) => res,
            Err(err) => {
                // Ensure the newly spawned client transport task is shut down
                // instead of leaking when the handshake fails.
                client.shutdown().await;
                return Err(err);
            }
        };

        // Refresh session summaries from `listSessions` — cheap on first
        // connect, kept in sync by notifications afterward. Failures are
        // non-fatal: we just leave the cache as-is and log.
        let summaries: Result<ListSessionsResult, ClientError> = client
            .request(
                "listSessions",
                ListSessionsParams {
                    channel: ROOT_RESOURCE_URI.to_string(),
                    meta: None,
                    limit: None,
                    cursor: None,
                },
            )
            .await;

        // Bump generation and install the new client.
        let new_generation = {
            let mut state = self.shared.lock().await;
            state.generation = state.generation.saturating_add(1);
            state.current_client = Some(client.clone());
            state.last_connected_at = Some(SystemTime::now());
            state.last_error = None;
            if state.server_seq < server_seq_after {
                state.server_seq = server_seq_after;
            }
            if let Some(init) = init_result.as_ref() {
                if let Some(snapshot) = init
                    .snapshots
                    .iter()
                    .find(|s| s.resource == ahp_types::ROOT_RESOURCE_URI)
                {
                    if let SnapshotState::Root(root) = &snapshot.state {
                        state.root_state = root.as_ref().clone();
                    }
                }
                state.protocol_version = Some(init.protocol_version.clone());
                state.default_directory = init.default_directory.clone();
                state.automations = init.automations.clone();
                state.completion_trigger_characters = init
                    .completion_trigger_characters
                    .clone()
                    .unwrap_or_default();
            }
            if let Ok(list) = summaries {
                state.session_summaries.clear();
                for summary in list.items {
                    state
                        .session_summaries
                        .insert(summary.resource.clone(), summary);
                }
            }
            state.generation
        };

        // Apply the reconnect response (if this was a reconnect rather
        // than a fresh initialize). Replayed actions must be fanned out
        // through the same path live envelopes take so consumers' state
        // mirrors and aggregated views stay correct; missing
        // subscriptions must be dropped from the cache.
        if let Some(result) = reconnect_result {
            self.apply_reconnect_result(result, &subscriptions).await;
        }

        self.set_state(HostState::Connected, None).await;
        let _ = self.host_events.send(HostEvent::Connected {
            host_id: self.config.id.clone(),
            generation: new_generation,
        });

        let did_reconnect = init_result.is_none();
        tracing::info!(
            host_id = %self.config.id,
            generation = new_generation,
            reconnected = did_reconnect,
            "host connected"
        );
        Ok(events)
    }

    /// Apply the result of a `reconnect` call.
    ///
    /// For [`ReconnectResult::Replay`]: fans the missed action envelopes
    /// through the per-host event tap and the per-host state mirror so
    /// consumers see them in `serverSeq` order, then drops any
    /// `missing` URIs from the local subscription set.
    ///
    /// For [`ReconnectResult::Snapshot`]: refreshes the per-host root
    /// state mirror and records the snapshot's `from_seq` in the
    /// supervisor's `serverSeq`. URIs the server didn't return a
    /// snapshot for are dropped from the local subscription set.
    async fn apply_reconnect_result(
        &self,
        result: ReconnectResult,
        prior_subscriptions: &[String],
    ) {
        match result {
            ReconnectResult::Replay(replay) => {
                for envelope in replay.actions {
                    let channel = envelope.channel.clone();
                    self.apply_action(&envelope).await;
                    let host_event = HostSubscriptionEvent {
                        host_id: self.config.id.clone(),
                        channel: channel.clone(),
                        event: SubscriptionEvent::Action(envelope),
                    };
                    let _ = self.fan_out.send(host_event);
                }
                if !replay.missing.is_empty() {
                    let mut state = self.shared.lock().await;
                    state.subscriptions.retain(|u| !replay.missing.contains(u));
                }
                let _ = prior_subscriptions; // intentionally unused on replay
            }
            ReconnectResult::Snapshot(snap) => {
                let mut state = self.shared.lock().await;
                let mut surviving: Vec<String> = Vec::with_capacity(snap.snapshots.len());
                for snapshot in snap.snapshots {
                    if snapshot.from_seq > state.server_seq {
                        state.server_seq = snapshot.from_seq;
                    }
                    if snapshot.resource == ahp_types::ROOT_RESOURCE_URI {
                        if let SnapshotState::Root(root) = &snapshot.state {
                            state.root_state = root.as_ref().clone();
                        }
                    }
                    surviving.push(snapshot.resource);
                }
                // Drop subscriptions the server didn't return a snapshot
                // for — they're effectively `missing` even though the
                // snapshot arm doesn't carry an explicit list.
                state
                    .subscriptions
                    .retain(|u| surviving.contains(u) || !prior_subscriptions.contains(u));
            }
        }
    }

    async fn run_connection(&mut self, mut events: crate::ClientEventStream) -> InnerOutcome {
        let mut ops = ChannelOps::default();
        // A dispatch or reconnect waits for every earlier subscribe, as it did
        // when commands ran one at a time, and holds back later commands.
        let mut barrier: Option<HostCommand> = None;
        let outcome = loop {
            if ops.tasks.is_empty() {
                if let Some(command) = barrier.take() {
                    if self.run_command(&mut ops, command).await {
                        break InnerOutcome::ManualReconnect;
                    }
                }
            }
            let accepting = barrier.is_none() && ops.tasks.len() < MAX_CONCURRENT_SUBSCRIBES;
            tokio::select! {
                _ = self.shutdown_signal.notified() => break InnerOutcome::Shutdown,
                ev = events.recv_loss_aware() => match ev {
                    StreamReceive::Event(event) => {
                        self.handle_event(event).await;
                    }
                    StreamReceive::Lagged { skipped } => {
                        let generation = self.shared.lock().await.generation;
                        tracing::warn!(
                            host_id = %self.config.id,
                            generation,
                            skipped,
                            "host runtime lagged on underlying client event stream"
                        );
                        let _ = self.host_events.send(HostEvent::EventsLagged {
                            host_id: self.config.id.clone(),
                            generation,
                            skipped,
                        });
                    }
                    StreamReceive::Closed => break InnerOutcome::Disconnected,
                },
                Some(done) = ops.tasks.join_next(), if !ops.tasks.is_empty() => {
                    if let Some(uri) = self.finish_subscribe(done).await {
                        self.start_queued(&mut ops, uri).await;
                    }
                }
                cmd = self.cmd_rx.recv(), if accepting => match cmd {
                    None => break InnerOutcome::Shutdown,
                    Some(
                        command @ (HostCommand::Reconnect { .. } | HostCommand::Dispatch { .. }),
                    ) => barrier = Some(command),
                    Some(command) => {
                        self.run_command(&mut ops, command).await;
                    }
                },
            }
        };
        self.end_connection(ops, barrier, outcome).await
    }

    /// Run `command` on the live connection. Returns whether it was a
    /// reconnect request, which it acknowledges.
    async fn run_command(&self, ops: &mut ChannelOps, command: HostCommand) -> bool {
        match command {
            HostCommand::Reconnect { reply } => {
                let _ = reply.send(());
                return true;
            }
            HostCommand::Subscribe { uri, reply } => {
                self.run_channel_op(ops, uri, ChannelOp::Subscribe(reply))
                    .await;
            }
            HostCommand::Unsubscribe { uri, reply } => {
                self.run_channel_op(ops, uri, ChannelOp::Unsubscribe(reply))
                    .await;
            }
            HostCommand::Dispatch {
                channel,
                action,
                reply,
            } => {
                let result = self.handle_dispatch(channel, *action).await;
                let _ = reply.send(result);
            }
        }
        false
    }

    async fn run_channel_op(&self, ops: &mut ChannelOps, uri: String, op: ChannelOp) {
        if let Some(queue) = ops.queued.get_mut(&uri) {
            // Callers retrying after a timeout would otherwise pile up here.
            queue.retain(|op| !matches!(op, ChannelOp::Subscribe(reply) if reply.is_closed()));
            queue.push_back(op);
        } else if self.start_channel_op(ops, &uri, op).await {
            ops.queued.insert(uri, VecDeque::new());
        }
    }

    /// Start `op`, returning whether it left a subscribe running on `uri`.
    /// A subscribe whose caller gave up while it waited its turn is skipped.
    /// Unsubscribes always run: dropping one would leave a subscription
    /// tracked for replay that its caller wanted gone.
    async fn start_channel_op(&self, ops: &mut ChannelOps, uri: &str, op: ChannelOp) -> bool {
        match op {
            ChannelOp::Subscribe(reply) => {
                if reply.is_closed() {
                    return false;
                }
                let client = { self.shared.lock().await.current_client.clone() };
                let Some(client) = client else {
                    let _ = reply.send(Err(HostError::HostShutDown(self.config.id.clone())));
                    return false;
                };
                let params = SubscribeParams {
                    channel: uri.to_string(),
                    meta: None,
                    delivery: None,
                    view: None,
                    flow_control: None,
                };
                let uri = uri.to_string();
                ops.tasks.spawn(async move {
                    let result = client.request("subscribe", params).await;
                    (uri, reply, result.map_err(HostError::Client))
                });
                true
            }
            ChannelOp::Unsubscribe(reply) => {
                let result = self.handle_unsubscribe(uri.to_string()).await;
                let _ = reply.send(result);
                false
            }
        }
    }

    /// Answer a finished subscribe and return its channel. A task that
    /// panicked has dropped its caller; its channel stays blocked until the
    /// connection ends.
    async fn finish_subscribe(&self, done: Result<FinishedSubscribe, JoinError>) -> Option<String> {
        let (uri, reply, result) = done.ok()?;
        if result.is_ok() {
            self.track_subscription(&uri).await;
        }
        let _ = reply.send(result);
        Some(uri)
    }

    /// Start the ops queued on `uri` until one leaves a subscribe running.
    async fn start_queued(&self, ops: &mut ChannelOps, uri: String) {
        let mut queue = ops.queued.remove(&uri).unwrap_or_default();
        while let Some(op) = queue.pop_front() {
            if self.start_channel_op(ops, &uri, op).await {
                ops.queued.insert(uri, queue);
                break;
            }
        }
    }

    /// Track a subscription so reconnect can replay it, and make sure local
    /// broadcasts exist so per-URI listeners don't miss events.
    async fn track_subscription(&self, uri: &str) {
        let client = {
            let mut state = self.shared.lock().await;
            if !state.subscriptions.iter().any(|u| u == uri) {
                state.subscriptions.push(uri.to_string());
            }
            state.current_client.clone()
        };
        if let Some(client) = client {
            let _ = client.attach_subscription(uri).await;
        }
    }

    /// If the connection dropped, settle the running subscribes and answer
    /// the commands still pending as if they arrived while disconnected, so
    /// none of them runs on the next connection. Commands queued behind a
    /// manual reconnect are meant for the next connection, so that reconnect
    /// turns the disconnect into a manual one and leaves them queued.
    /// Otherwise dropping `ops` aborts the subscribes and fails their callers.
    async fn end_connection(
        &mut self,
        mut ops: ChannelOps,
        barrier: Option<HostCommand>,
        outcome: InnerOutcome,
    ) -> InnerOutcome {
        if !matches!(outcome, InnerOutcome::Disconnected) {
            return outcome;
        }
        // The client failed the requests it had sent before closing, so this
        // mostly keeps replies that beat the close. A request sent during
        // teardown still waits for its timeout, as it did inline.
        while let Some(done) = ops.tasks.join_next().await {
            self.finish_subscribe(done).await;
        }
        for (uri, queue) in ops.queued {
            for op in queue {
                self.answer_while_disconnected(op.into_command(uri.clone()))
                    .await;
            }
        }
        let mut next = barrier;
        while let Some(command) = next.take().or_else(|| self.cmd_rx.try_recv().ok()) {
            if self.answer_while_disconnected(command).await {
                return InnerOutcome::ManualReconnect;
            }
        }
        outcome
    }

    /// Answer a command received with no live connection. Returns whether it
    /// was a reconnect request, which it acknowledges.
    async fn answer_while_disconnected(&self, command: HostCommand) -> bool {
        match command {
            HostCommand::Reconnect { reply } => {
                let _ = reply.send(());
                return true;
            }
            HostCommand::Subscribe { uri, reply } => {
                // Defer to next connect; remember the URI so we resubscribe,
                // unless the caller has given up.
                if !reply.is_closed() {
                    let mut state = self.shared.lock().await;
                    if !state.subscriptions.contains(&uri) {
                        state.subscriptions.push(uri.clone());
                    }
                }
                let _ = reply.send(Err(HostError::HostShutDown(self.config.id.clone())));
            }
            HostCommand::Unsubscribe { uri, reply } => {
                {
                    let mut state = self.shared.lock().await;
                    state.subscriptions.retain(|u| u != &uri);
                }
                let _ = reply.send(Ok(()));
            }
            HostCommand::Dispatch { reply, .. } => {
                let _ = reply.send(Err(HostError::HostShutDown(self.config.id.clone())));
            }
        }
        false
    }

    async fn wait_for_manual_reconnect_or_shutdown(&mut self) -> bool {
        loop {
            tokio::select! {
                _ = self.shutdown_signal.notified() => return false,
                cmd = self.cmd_rx.recv() => match cmd {
                    None => return false,
                    Some(command) => {
                        if self.answer_while_disconnected(command).await {
                            return true;
                        }
                    }
                },
            }
        }
    }

    /// Sleep for `delay`, but exit early on inbound commands or
    /// shutdown.
    async fn sleep_or_command(&mut self, delay: std::time::Duration) -> SleepOutcome {
        if delay.is_zero() {
            return SleepOutcome::Elapsed;
        }
        let sleep = tokio::time::sleep(delay);
        tokio::pin!(sleep);
        loop {
            tokio::select! {
                _ = self.shutdown_signal.notified() => return SleepOutcome::Shutdown,
                _ = &mut sleep => return SleepOutcome::Elapsed,
                cmd = self.cmd_rx.recv() => match cmd {
                    None => return SleepOutcome::Shutdown,
                    Some(command) => {
                        if self.answer_while_disconnected(command).await {
                            return SleepOutcome::ManualReconnect;
                        }
                    }
                },
            }
        }
    }

    async fn handle_event(&self, event: ClientEvent) {
        // Update internal state mirrors before fanning out so consumers
        // observing the next snapshot see the result of this event.
        match &event.event {
            SubscriptionEvent::Action(envelope) => {
                self.apply_action(envelope).await;
            }
            SubscriptionEvent::SessionAdded(n) => {
                let mut state = self.shared.lock().await;
                state
                    .session_summaries
                    .insert(n.summary.resource.clone(), n.summary.clone());
            }
            SubscriptionEvent::SessionRemoved(n) => {
                let mut state = self.shared.lock().await;
                state.session_summaries.remove(&n.session);
            }
            SubscriptionEvent::SessionSummaryChanged(n) => {
                let mut state = self.shared.lock().await;
                if let Some(existing) = state.session_summaries.get_mut(&n.session) {
                    apply_summary_changes(existing, &n.changes);
                }
            }
            SubscriptionEvent::AuthRequired(_) => {
                // No cache update; consumers observe via the event stream.
            }
        }

        let host_event = HostSubscriptionEvent {
            host_id: self.config.id.clone(),
            channel: event.channel,
            event: event.event,
        };
        let _ = self.fan_out.send(host_event);
    }

    async fn apply_action(&self, envelope: &ActionEnvelope) {
        let mut state = self.shared.lock().await;
        let envelope_seq = super::types::server_seq_from_envelope(envelope);
        if envelope_seq > state.server_seq {
            state.server_seq = envelope_seq;
        }
        // Best-effort root state mirror update; for non-root actions this
        // is a no-op (the reducer reports OutOfScope).
        if envelope.rejection_reason.is_none()
            && matches!(
                apply_action_to_root(&mut state.root_state, &envelope.action),
                ReduceOutcome::OutOfScope
            )
        {
            // Not a root action; leave root state untouched. Per-session
            // and per-terminal state mirrors are intentionally not
            // duplicated here — consumers that need them can subscribe
            // to the per-resource event stream and run the reducers
            // themselves.
        }
    }

    async fn handle_unsubscribe(&self, uri: String) -> Result<(), HostError> {
        let client_opt = { self.shared.lock().await.current_client.clone() };
        if let Some(client) = client_opt {
            client
                .unsubscribe(uri.clone())
                .await
                .map_err(HostError::Client)?;
        }
        let mut state = self.shared.lock().await;
        state.subscriptions.retain(|u| u != &uri);
        Ok(())
    }

    async fn handle_dispatch(
        &self,
        channel: Uri,
        action: StateAction,
    ) -> Result<DispatchHandle, HostError> {
        let client = self
            .shared
            .lock()
            .await
            .current_client
            .clone()
            .ok_or_else(|| HostError::HostShutDown(self.config.id.clone()))?;
        client
            .dispatch(channel, action)
            .await
            .map_err(HostError::Client)
    }

    async fn tear_down_client(&self) {
        let prev = {
            let mut state = self.shared.lock().await;
            state.current_client.take()
        };
        if let Some(client) = prev {
            client.shutdown().await;
        }
    }

    async fn set_state(&self, state: HostState, last_error: Option<Arc<ClientError>>) {
        {
            let mut s = self.shared.lock().await;
            s.state = state.clone();
            if last_error.is_some() {
                s.last_error = last_error.clone();
            }
        }
        let _ = self.host_events.send(HostEvent::StateChanged {
            host_id: self.config.id.clone(),
            state,
            last_error,
        });
    }
}

/// Apply a [`ahp_types::notifications::PartialSessionSummary`] in place.
fn apply_summary_changes(
    existing: &mut SessionSummary,
    changes: &ahp_types::notifications::PartialSessionSummary,
) {
    if let Some(v) = &changes.provider {
        existing.provider = v.clone();
    }
    if let Some(v) = &changes.title {
        existing.title = v.clone();
    }
    if let Some(v) = changes.status {
        existing.status = v;
    }
    if let Some(v) = &changes.activity {
        existing.activity = Some(v.clone());
    }
    if let Some(v) = &changes.origin {
        existing.origin = Some(v.clone());
    }
    if let Some(v) = &changes.modified_at {
        existing.modified_at = v.clone();
    }
    if let Some(v) = &changes.created_at {
        existing.created_at = v.clone();
    }
    if let Some(v) = &changes.project {
        existing.project = Some(v.clone());
    }
    if let Some(v) = &changes.working_directories {
        existing.working_directories = Some(v.clone());
    }
    if let Some(v) = &changes.annotations {
        existing.annotations = Some(v.clone());
    }
    if let Some(v) = &changes.changes {
        existing.changes = Some(v.clone());
    }
    if let Some(v) = &changes.chats {
        existing.chats = Some(v.clone());
    }
}

// ─── Random helpers (no external dep on `rand`) ─────────────────────────────

fn jitter_sample() -> f64 {
    // Hash of an instant + a counter is enough: the consumer can supply
    // their own RNG by overriding `ReconnectPolicy`. Using SipHash on
    // a small input keeps us free of crate-level RNG dependencies.
    use std::collections::hash_map::DefaultHasher;
    use std::hash::{Hash, Hasher};
    use std::sync::atomic::{AtomicU64, Ordering};
    static COUNTER: AtomicU64 = AtomicU64::new(0);
    let n = COUNTER.fetch_add(1, Ordering::Relaxed);
    let mut hasher = DefaultHasher::new();
    n.hash(&mut hasher);
    SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .unwrap_or_default()
        .as_nanos()
        .hash(&mut hasher);
    let raw = hasher.finish();
    // Map 64 random bits into [0.0, 1.0).
    (raw as f64) / (u64::MAX as f64)
}

#[cfg(test)]
mod tests {
    use super::apply_summary_changes;
    use ahp_types::notifications::PartialSessionSummary;
    use ahp_types::state::SessionSummary;
    use serde_json::json;

    #[test]
    fn summary_changes_replace_compact_chat_status_projection() {
        let mut summary: SessionSummary = serde_json::from_value(json!({
            "resource": "ahp-session:/s1",
            "provider": "copilot",
            "title": "Session",
            "status": 1,
            "createdAt": "2026-10-02T00:00:00.000Z",
            "modifiedAt": "2026-10-02T00:00:00.000Z",
            "chats": [{
                "resource": "ahp-chat:/default",
                "title": "Default",
                "status": 1
            }]
        }))
        .expect("valid session summary");
        let changes: PartialSessionSummary = serde_json::from_value(json!({
            "chats": [{
                "resource": "ahp-chat:/default",
                "title": "Default",
                "status": 97
            }]
        }))
        .expect("valid session summary changes");

        apply_summary_changes(&mut summary, &changes);

        assert_eq!(
            summary
                .chats
                .as_ref()
                .and_then(|chats| chats.first())
                .and_then(|chat| chat.status),
            Some(
                (ahp_types::state::SessionStatus::Idle
                    | ahp_types::state::SessionStatus::IsRead
                    | ahp_types::state::SessionStatus::IsArchived)
                    .bits()
            )
        );
    }
}
