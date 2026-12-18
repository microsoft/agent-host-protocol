#![allow(clippy::panic, clippy::unwrap_used)]
//! HostRuntime scheduling of subscribes against a host that answers slowly.

use std::collections::BTreeSet;
use std::sync::Arc;
use std::time::Duration;

use ahp::hosts::{
    Backoff, HostConfig, HostEvent, HostEventStream, HostId, HostSubscriptionStream,
    MultiHostClient, ReconnectPolicy,
};
use ahp::transport::BoxedTransport;
use ahp::{Transport, TransportError, TransportMessage};
use serde_json::{json, Value};
use tokio::sync::mpsc;
use tokio::task::JoinHandle;
use tokio::time::timeout;

/// Mirrors the runtime's private bound.
const MAX_CONCURRENT_SUBSCRIBES: usize = 8;
const QUIET: Duration = Duration::from_millis(300);

struct Wire {
    tx: mpsc::Sender<TransportMessage>,
    rx: mpsc::Receiver<TransportMessage>,
}

impl Transport for Wire {
    async fn send(&mut self, msg: TransportMessage) -> Result<(), TransportError> {
        self.tx.send(msg).await.map_err(|_| TransportError::Closed)
    }
    async fn recv(&mut self) -> Result<Option<TransportMessage>, TransportError> {
        Ok(self.rx.recv().await)
    }
}

/// The host end of one connection, driven by the test.
struct Peer {
    to_client: mpsc::Sender<TransportMessage>,
    from_client: mpsc::Receiver<TransportMessage>,
}

fn decode(message: TransportMessage) -> Value {
    match message {
        TransportMessage::Parsed(m) => serde_json::to_value(m).unwrap(),
        TransportMessage::Text(t) => serde_json::from_str(&t).unwrap(),
        TransportMessage::Binary(b) => serde_json::from_slice(&b).unwrap(),
    }
}

impl Peer {
    async fn try_next(&mut self, wait: Duration) -> Option<Value> {
        match timeout(wait, self.from_client.recv()).await {
            Ok(Some(m)) => Some(decode(m)),
            _ => None,
        }
    }

    async fn next(&mut self) -> Value {
        self.try_next(Duration::from_secs(5))
            .await
            .expect("client message")
    }

    async fn reply(&self, request: &Value, result: Value) {
        let reply = json!({"jsonrpc": "2.0", "id": request["id"], "result": result});
        self.to_client
            .send(TransportMessage::Text(reply.to_string()))
            .await
            .unwrap();
    }

    async fn push_action(&self, server_seq: u64) {
        let action = json!({
            "jsonrpc": "2.0",
            "method": "action",
            "params": {
                "channel": ahp_types::ROOT_RESOURCE_URI,
                "serverSeq": server_seq,
                "action": {"type": "root/activeSessionsChanged", "activeSessions": 1},
            },
        });
        self.to_client
            .send(TransportMessage::Text(action.to_string()))
            .await
            .unwrap();
    }

    /// Answer the handshake and return the subscriptions it carried.
    async fn handshake(&mut self) -> BTreeSet<String> {
        let hello = self.next().await;
        let (result, subscriptions) = match hello["method"].as_str() {
            Some("initialize") => (
                json!({
                    "protocolVersion": ahp_types::PROTOCOL_VERSION,
                    "serverSeq": 0,
                    "snapshots": [],
                }),
                &hello["params"]["initialSubscriptions"],
            ),
            Some("reconnect") => (
                json!({"type": "replay", "actions": [], "missing": []}),
                &hello["params"]["subscriptions"],
            ),
            other => panic!("unexpected handshake {other:?}"),
        };
        let subscriptions = subscriptions
            .as_array()
            .map(|uris| {
                uris.iter()
                    .map(|uri| uri.as_str().unwrap().to_string())
                    .collect()
            })
            .unwrap_or_default();
        self.reply(&hello, result).await;
        let list = self.next().await;
        assert_eq!(list["method"], "listSessions");
        self.reply(&list, json!({"items": []})).await;
        subscriptions
    }

    /// The next message, which must be a subscribe for `channel`.
    async fn expect_subscribe(&mut self, channel: &str) -> Value {
        let request = self.next().await;
        assert_eq!(request["method"], "subscribe", "{request}");
        assert_eq!(request["params"]["channel"], channel, "{request}");
        request
    }
}

struct Harness {
    multi: Arc<MultiHostClient>,
    host: HostId,
    peers: mpsc::UnboundedReceiver<Peer>,
    host_events: HostEventStream,
    fan_out: HostSubscriptionStream,
}

impl Harness {
    async fn connect() -> (Self, Peer) {
        let multi = Arc::new(MultiHostClient::new());
        let host = HostId::from("slow-host");
        let (peers_tx, peers) = mpsc::unbounded_channel::<Peer>();
        let host_events = multi.host_events();
        let fan_out = multi.events();
        let config = HostConfig::new(host.clone(), "Slow host", move |_| {
            let peers_tx = peers_tx.clone();
            async move {
                let (c2s_tx, c2s_rx) = mpsc::channel(4096);
                let (s2c_tx, s2c_rx) = mpsc::channel(4096);
                peers_tx
                    .send(Peer {
                        to_client: s2c_tx,
                        from_client: c2s_rx,
                    })
                    .unwrap();
                Ok(BoxedTransport::new(Wire {
                    tx: c2s_tx,
                    rx: s2c_rx,
                }))
            }
        })
        .with_reconnect_policy(ReconnectPolicy {
            backoff: Backoff::Immediate,
            jitter: 0.0,
            max_attempts: None,
            reset_on_success: true,
        });
        multi.add_host(config).await.unwrap();
        let mut harness = Self {
            multi,
            host,
            peers,
            host_events,
            fan_out,
        };
        let peer = harness.accept().await.0;
        (harness, peer)
    }

    /// Accept the next connection and wait until the runtime reports it.
    async fn accept(&mut self) -> (Peer, BTreeSet<String>) {
        let mut peer = timeout(Duration::from_secs(5), self.peers.recv())
            .await
            .expect("connection attempt")
            .unwrap();
        let subscriptions = peer.handshake().await;
        timeout(Duration::from_secs(5), async {
            loop {
                if let Some(HostEvent::Connected { .. }) = self.host_events.recv().await {
                    return;
                }
            }
        })
        .await
        .expect("connected");
        (peer, subscriptions)
    }

    fn subscribe(&self, uri: &str) -> JoinHandle<Result<(), String>> {
        let (multi, host, uri) = (self.multi.clone(), self.host.clone(), uri.to_string());
        tokio::spawn(async move {
            multi
                .subscribe(&host, uri)
                .await
                .map(|_| ())
                .map_err(|e| e.to_string())
        })
    }

    fn dispatch(&self) -> JoinHandle<Result<(), String>> {
        let (multi, host) = (self.multi.clone(), self.host.clone());
        let action = serde_json::from_value(json!({
            "type": "root/activeSessionsChanged",
            "activeSessions": 2,
        }))
        .unwrap();
        tokio::spawn(async move {
            multi
                .dispatch(&host, ahp_types::ROOT_RESOURCE_URI.to_string(), action)
                .await
                .map(|_| ())
                .map_err(|e| e.to_string())
        })
    }

    /// Subscribe, but give up before the runtime can start it.
    async fn abandoned_subscribe(&self, uri: &str) {
        let abandoned = timeout(
            Duration::from_millis(100),
            self.multi.subscribe(&self.host, uri.to_string()),
        )
        .await;
        assert!(abandoned.is_err(), "subscribe to {uri} was not held back");
    }

    async fn fan_out_count(&mut self) -> usize {
        let mut count = 0;
        while timeout(QUIET, self.fan_out.recv())
            .await
            .ok()
            .flatten()
            .is_some()
        {
            count += 1;
        }
        count
    }
}

/// Give a spawned facade call time to enqueue its command. The facade awaits
/// locks before sending, so there is nothing to wait on instead. Too short a
/// pause lets the next command overtake it, failing the test spuriously; it
/// can't make a broken runtime pass.
async fn settle() {
    tokio::time::sleep(Duration::from_millis(50)).await;
}

async fn finished(task: JoinHandle<Result<(), String>>) -> Result<(), String> {
    timeout(Duration::from_secs(5), task)
        .await
        .expect("caller answered")
        .unwrap()
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn events_during_a_slow_subscribe_are_not_dropped() {
    let (mut harness, mut peer) = Harness::connect().await;
    let a = harness.subscribe("ahp-chat:/a");
    let request_a = peer.expect_subscribe("ahp-chat:/a").await;
    // More than the client's 256-event buffer, which overflowed when the
    // runtime stopped reading events during a subscribe.
    for seq in 1..=401 {
        peer.push_action(seq).await;
    }
    tokio::time::sleep(QUIET).await;
    peer.reply(&request_a, json!({})).await;
    assert_eq!(finished(a).await, Ok(()));
    assert_eq!(harness.fan_out_count().await, 401);
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn abandoned_subscribes_are_not_sent() {
    let (harness, mut peer) = Harness::connect().await;
    let held = harness.subscribe("ahp-chat:/held");
    let request_held = peer.expect_subscribe("ahp-chat:/held").await;
    // Queued behind the same channel.
    harness.abandoned_subscribe("ahp-chat:/held").await;

    let mut tasks = Vec::new();
    let mut requests = Vec::new();
    for i in 1..MAX_CONCURRENT_SUBSCRIBES {
        let uri = format!("ahp-chat:/{i}");
        tasks.push(harness.subscribe(&uri));
        requests.push(peer.expect_subscribe(&uri).await);
    }
    // Queued behind the concurrency bound.
    harness.abandoned_subscribe("ahp-chat:/queued").await;

    peer.reply(&request_held, json!({})).await;
    assert_eq!(finished(held).await, Ok(()));
    peer.reply(&requests[0], json!({})).await;
    let after = harness.subscribe("ahp-chat:/after");
    // Only the live caller reaches the host.
    peer.expect_subscribe("ahp-chat:/after").await;
    assert!(peer.try_next(QUIET).await.is_none());
    drop((after, tasks));
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn work_queued_at_disconnect_is_not_sent_on_the_next_connection() {
    let (mut harness, mut peer) = Harness::connect().await;
    for round in 0..5 {
        let first = harness.subscribe("ahp-chat:/x");
        peer.expect_subscribe("ahp-chat:/x").await;
        let second = harness.subscribe("ahp-chat:/x");
        let dispatch = harness.dispatch();
        // Keep the abandoned subscribe behind the dispatch.
        settle().await;
        harness.abandoned_subscribe("ahp-chat:/gone").await;

        drop(peer);
        assert!(finished(first).await.is_err(), "round {round}");
        let (next_peer, replayed) = harness.accept().await;
        peer = next_peer;
        assert!(
            peer.try_next(QUIET).await.is_none(),
            "round {round}: queued work ran on the new connection"
        );
        assert!(finished(second).await.is_err(), "round {round}");
        // Unchecked: a dispatch handed to the client while it tears down
        // reports success, as it did before.
        let _ = finished(dispatch).await;
        assert!(!replayed.contains("ahp-chat:/gone"), "round {round}");
    }
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn removing_the_host_fails_the_running_subscribe() {
    let (harness, mut peer) = Harness::connect().await;
    let task = harness.subscribe("ahp-chat:/x");
    peer.expect_subscribe("ahp-chat:/x").await;
    timeout(
        Duration::from_secs(5),
        harness.multi.remove_host(&harness.host),
    )
    .await
    .expect("remove_host waited for the subscribe")
    .unwrap();
    assert!(finished(task).await.is_err());
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn subscribe_answered_just_before_a_disconnect_succeeds() {
    let (mut harness, mut peer) = Harness::connect().await;
    // The reply and the close race inside the runtime, so try it repeatedly.
    for round in 0..20 {
        let uri = format!("ahp-chat:/{round}");
        let task = harness.subscribe(&uri);
        let request = peer.expect_subscribe(&uri).await;
        peer.reply(&request, json!({})).await;
        drop(peer);
        assert_eq!(finished(task).await, Ok(()), "round {round}");
        let (next_peer, replayed) = harness.accept().await;
        peer = next_peer;
        assert!(replayed.contains(&uri), "round {round}");
    }
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn manual_reconnect_waits_for_the_running_subscribe_and_keeps_later_commands() {
    // The dropped connection races the queued reconnect, so try it repeatedly.
    for drop_connection in [false, true, true, true, true, true] {
        let (mut harness, mut peer) = Harness::connect().await;
        let a = harness.subscribe("ahp-chat:/a");
        let request_a = peer.expect_subscribe("ahp-chat:/a").await;
        let reconnect = {
            let (multi, host) = (harness.multi.clone(), harness.host.clone());
            tokio::spawn(async move { multi.reconnect_host(&host).await })
        };
        settle().await;
        let b = harness.subscribe("ahp-chat:/b");
        assert!(peer.try_next(QUIET).await.is_none(), "reconnect overtook");
        assert!(!reconnect.is_finished());

        if drop_connection {
            drop(peer);
            assert!(finished(a).await.is_err());
        } else {
            peer.reply(&request_a, json!({})).await;
            assert_eq!(finished(a).await, Ok(()));
        }
        let (mut next_peer, _) = harness.accept().await;
        assert!(reconnect.await.unwrap().is_ok());
        let request_b = next_peer.expect_subscribe("ahp-chat:/b").await;
        next_peer.reply(&request_b, json!({})).await;
        assert_eq!(
            finished(b).await,
            Ok(()),
            "drop_connection={drop_connection}"
        );
    }
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn slow_subscribe_does_not_hold_up_other_channels_or_events() {
    let (mut harness, mut peer) = Harness::connect().await;
    let a = harness.subscribe("ahp-chat:/a");
    let request_a = peer.expect_subscribe("ahp-chat:/a").await;

    let b = harness.subscribe("ahp-session:/b");
    let request_b = peer.expect_subscribe("ahp-session:/b").await;
    peer.reply(&request_b, json!({})).await;
    assert_eq!(finished(b).await, Ok(()));
    peer.push_action(1).await;
    assert_eq!(harness.fan_out_count().await, 1);

    peer.reply(&request_a, json!({})).await;
    assert_eq!(finished(a).await, Ok(()));
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn subscribes_in_flight_are_bounded() {
    let (harness, mut peer) = Harness::connect().await;
    let mut tasks = Vec::new();
    let mut requests = Vec::new();
    for i in 0..MAX_CONCURRENT_SUBSCRIBES {
        let uri = format!("ahp-chat:/{i}");
        tasks.push(harness.subscribe(&uri));
        requests.push(peer.expect_subscribe(&uri).await);
    }
    let extra = harness.subscribe("ahp-chat:/extra");
    assert!(peer.try_next(QUIET).await.is_none(), "bound exceeded");

    peer.reply(&requests[0], json!({})).await;
    let request_extra = peer.expect_subscribe("ahp-chat:/extra").await;
    for request in requests.iter().skip(1).chain([&request_extra]) {
        peer.reply(request, json!({})).await;
    }
    for task in tasks.into_iter().chain([extra]) {
        assert_eq!(finished(task).await, Ok(()));
    }
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn ops_on_one_channel_keep_their_order() {
    let (harness, mut peer) = Harness::connect().await;
    let first = harness.subscribe("ahp-chat:/x");
    let request_first = peer.expect_subscribe("ahp-chat:/x").await;
    let unsubscribe = {
        let (multi, host) = (harness.multi.clone(), harness.host.clone());
        tokio::spawn(async move { multi.unsubscribe(&host, "ahp-chat:/x".to_string()).await })
    };
    settle().await;
    let second = harness.subscribe("ahp-chat:/x");
    assert!(peer.try_next(QUIET).await.is_none(), "overtook subscribe");
    assert!(!unsubscribe.is_finished());

    peer.reply(&request_first, json!({})).await;
    assert_eq!(finished(first).await, Ok(()));
    let unsubscribe_message = peer.next().await;
    assert_eq!(unsubscribe_message["method"], "unsubscribe");
    assert_eq!(unsubscribe_message["params"]["channel"], "ahp-chat:/x");
    assert!(unsubscribe.await.unwrap().is_ok());
    let request_second = peer.expect_subscribe("ahp-chat:/x").await;
    peer.reply(&request_second, json!({})).await;
    assert_eq!(finished(second).await, Ok(()));
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn dispatch_waits_for_earlier_subscribes_and_holds_later_ones() {
    let (harness, mut peer) = Harness::connect().await;
    let a = harness.subscribe("ahp-chat:/a");
    let request_a = peer.expect_subscribe("ahp-chat:/a").await;
    // Queued behind a when the dispatch arrives.
    let a_again = harness.subscribe("ahp-chat:/a");
    settle().await;
    let c = harness.subscribe("ahp-chat:/c");
    let request_c = peer.expect_subscribe("ahp-chat:/c").await;
    let dispatch = harness.dispatch();
    settle().await;
    let b = harness.subscribe("ahp-chat:/b");
    assert!(peer.try_next(QUIET).await.is_none(), "dispatch overtook");

    peer.reply(&request_a, json!({})).await;
    assert_eq!(finished(a).await, Ok(()));
    let request_a_again = peer.expect_subscribe("ahp-chat:/a").await;
    peer.reply(&request_c, json!({})).await;
    assert_eq!(finished(c).await, Ok(()));
    assert!(peer.try_next(QUIET).await.is_none(), "a still running");
    peer.reply(&request_a_again, json!({})).await;
    assert_eq!(finished(a_again).await, Ok(()));
    assert_eq!(peer.next().await["method"], "dispatchAction");
    assert_eq!(finished(dispatch).await, Ok(()));
    let request_b = peer.expect_subscribe("ahp-chat:/b").await;
    peer.reply(&request_b, json!({})).await;
    assert_eq!(finished(b).await, Ok(()));
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn pending_work_fails_with_the_connection_instead_of_running_on_the_next() {
    let (mut harness, mut peer) = Harness::connect().await;
    let kept = harness.subscribe("ahp-session:/kept");
    let request = peer.expect_subscribe("ahp-session:/kept").await;
    peer.reply(&request, json!({})).await;
    assert_eq!(finished(kept).await, Ok(()));

    for round in 0..5 {
        let first = format!("ahp-chat:/r{round}-0");
        let mut tasks = vec![harness.subscribe(&first)];
        peer.expect_subscribe(&first).await;
        // Queued behind the running subscribe on the same channel.
        tasks.push(harness.subscribe(&first));
        settle().await;
        for i in 1..MAX_CONCURRENT_SUBSCRIBES {
            let uri = format!("ahp-chat:/r{round}-{i}");
            tasks.push(harness.subscribe(&uri));
            peer.expect_subscribe(&uri).await;
        }
        // Queued behind the bound.
        tasks.push(harness.subscribe(&format!("ahp-chat:/q{round}")));
        settle().await;

        drop(peer);
        for task in tasks {
            assert!(finished(task).await.is_err(), "round {round}");
        }
        let (next_peer, replayed) = harness.accept().await;
        peer = next_peer;
        assert!(
            peer.try_next(QUIET).await.is_none(),
            "round {round}: old work ran on the new connection"
        );
        assert!(replayed.contains("ahp-session:/kept"), "round {round}");
    }
}
