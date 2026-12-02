//! Transport abstraction.
//!
//! The SDK is deliberately transport-agnostic. Any framed byte stream —
//! WebSocket, raw TCP, Unix socket, stdio, an in-memory pair for tests —
//! can back a [`Transport`] implementation. The client consumes typed
//! [`TransportMessage`]s; framing and TLS are the transport's concern.
//!
//! # Implementing a transport
//!
//! Three async methods are required: [`Transport::send`],
//! [`Transport::recv`], and (optionally) [`Transport::close`]. The
//! crate uses the `impl Future` form of async-fn-in-trait, so no
//! dynamic dispatch box is required.
//!
//! ```
//! use ahp::{Transport, TransportError, TransportMessage};
//! use std::future::Future;
//! use tokio::sync::mpsc;
//!
//! /// One half of an in-memory transport pair — handy for tests.
//! pub struct MemTransport {
//!     tx: mpsc::Sender<TransportMessage>,
//!     rx: mpsc::Receiver<TransportMessage>,
//! }
//!
//! impl Transport for MemTransport {
//!     async fn send(&mut self, msg: TransportMessage) -> Result<(), TransportError> {
//!         self.tx.send(msg).await.map_err(|_| TransportError::Closed)
//!     }
//!     async fn recv(&mut self) -> Result<Option<TransportMessage>, TransportError> {
//!         Ok(self.rx.recv().await)
//!     }
//! }
//! ```
//!
//! For ready-made transports, see the [`ahp-ws`](https://docs.rs/ahp-ws)
//! crate (WebSocket via `tokio-tungstenite`).
//!
//! # Type-erased transports
//!
//! [`Transport`] is intentionally generic and not object-safe — the
//! `impl Future` returns let it stay zero-cost on the hot path. When you
//! need to store transports of different concrete types behind one
//! handle (a registry of hosts, a transport factory that picks WebSocket
//! vs stdio at runtime, etc.), wrap each one in [`BoxedTransport`]:
//!
//! ```no_run
//! # use ahp::transport::BoxedTransport;
//! # use ahp::TransportError;
//! # async fn open_a() -> Result<BoxedTransport, TransportError> { unimplemented!() }
//! # async fn open_b() -> Result<BoxedTransport, TransportError> { unimplemented!() }
//! # async fn run() -> Result<(), TransportError> {
//! let transports: Vec<BoxedTransport> = vec![
//!     open_a().await?,
//!     open_b().await?,
//! ];
//! # let _ = transports;
//! # Ok(()) }
//! ```
//!
//! `BoxedTransport` itself implements [`Transport`], so it can be passed
//! straight to [`crate::Client::connect`].

use std::future::Future;
use std::pin::Pin;

use crate::error::TransportError;
use ahp_types::messages::JsonRpcMessage;

/// A single message flowing in or out over a [`Transport`].
///
/// This is a thin wrapper around [`JsonRpcMessage`] so transports can
/// avoid re-serializing when they already have a decoded value, while
/// remaining free to hand us raw bytes if that's more natural.
#[derive(Debug, Clone, PartialEq)]
pub enum TransportMessage {
    /// A pre-decoded JSON-RPC message.
    Parsed(JsonRpcMessage),
    /// A text frame whose payload is a JSON-RPC message encoded as
    /// UTF-8. The client will parse it.
    Text(String),
    /// A binary frame carrying a JSON-RPC message encoded as UTF-8.
    Binary(Vec<u8>),
}

impl TransportMessage {
    /// Decode this message into a typed [`JsonRpcMessage`].
    pub fn into_parsed(self) -> Result<JsonRpcMessage, TransportError> {
        match self {
            TransportMessage::Parsed(m) => Ok(m),
            TransportMessage::Text(s) => {
                serde_json::from_str(&s).map_err(|e| TransportError::Protocol(e.to_string()))
            }
            TransportMessage::Binary(b) => {
                serde_json::from_slice(&b).map_err(|e| TransportError::Protocol(e.to_string()))
            }
        }
    }

    /// Build a [`TransportMessage`] carrying a JSON-encoded payload.
    pub fn encode(msg: &JsonRpcMessage) -> Result<Self, TransportError> {
        let s = serde_json::to_string(msg).map_err(|e| TransportError::Protocol(e.to_string()))?;
        Ok(TransportMessage::Text(s))
    }
}

/// Pluggable transport trait. Implementations are driven by the
/// [`crate::Client`]; they must deliver inbound messages in order and
/// accept outbound sends serially.
///
/// Transports are expected to be full-duplex and half-closable — the
/// client sends indefinitely until the underlying connection closes,
/// and `recv` signals closure by returning `None`.
pub trait Transport: Send + 'static {
    /// Send a single message.
    ///
    /// Errors returned here are typically fatal for the transport
    /// (the connection is broken). The client will surface them to
    /// the pending in-flight request(s) and shut down.
    fn send(
        &mut self,
        msg: TransportMessage,
    ) -> impl Future<Output = Result<(), TransportError>> + Send;

    /// Receive the next inbound message.
    ///
    /// Returns `Ok(None)` when the remote half of the connection has
    /// cleanly closed. Errors are treated as abnormal closure.
    fn recv(
        &mut self,
    ) -> impl Future<Output = Result<Option<TransportMessage>, TransportError>> + Send;

    /// Close the transport and release any underlying resources.
    ///
    /// Default implementation is a no-op — implementations that hold
    /// owned resources (sockets, tasks) should override.
    fn close(&mut self) -> impl Future<Output = Result<(), TransportError>> + Send {
        async { Ok(()) }
    }
}

// ─── Object-safe adapter ────────────────────────────────────────────────────

/// Object-safe sibling of [`Transport`].
///
/// This trait is what [`BoxedTransport`] stores internally. It is
/// implemented automatically for every type implementing [`Transport`],
/// so users never need to implement it directly — wrap any
/// [`Transport`] in [`BoxedTransport::new`] to type-erase it.
///
/// The futures returned here are heap-allocated, so [`BoxedTransport`]
/// is slightly more expensive than using a concrete [`Transport`].
/// Reach for it when heterogeneous storage is more important than the
/// allocation cost (typically: registries that hold one transport per
/// host).
pub trait DynTransport: Send + 'static {
    /// Object-safe analogue of [`Transport::send`].
    fn send<'a>(
        &'a mut self,
        msg: TransportMessage,
    ) -> Pin<Box<dyn Future<Output = Result<(), TransportError>> + Send + 'a>>;

    /// Object-safe analogue of [`Transport::recv`].
    fn recv<'a>(
        &'a mut self,
    ) -> Pin<Box<dyn Future<Output = Result<Option<TransportMessage>, TransportError>> + Send + 'a>>;

    /// Object-safe analogue of [`Transport::close`].
    fn close<'a>(
        &'a mut self,
    ) -> Pin<Box<dyn Future<Output = Result<(), TransportError>> + Send + 'a>>;
}

impl<T: Transport> DynTransport for T {
    fn send<'a>(
        &'a mut self,
        msg: TransportMessage,
    ) -> Pin<Box<dyn Future<Output = Result<(), TransportError>> + Send + 'a>> {
        Box::pin(<T as Transport>::send(self, msg))
    }

    fn recv<'a>(
        &'a mut self,
    ) -> Pin<Box<dyn Future<Output = Result<Option<TransportMessage>, TransportError>> + Send + 'a>>
    {
        Box::pin(<T as Transport>::recv(self))
    }

    fn close<'a>(
        &'a mut self,
    ) -> Pin<Box<dyn Future<Output = Result<(), TransportError>> + Send + 'a>> {
        Box::pin(<T as Transport>::close(self))
    }
}

/// Type-erased [`Transport`].
///
/// Wraps any concrete [`Transport`] implementation in a `Box<dyn ..>`
/// while still satisfying [`Transport`] itself, so the result can be
/// passed to [`crate::Client::connect`]. Use this when a registry,
/// factory, or container needs to hold transports of different concrete
/// types behind a single handle (for example, the multi-host runtime
/// in [`crate::hosts`]).
///
/// ```
/// # async fn run() -> Result<(), ahp::TransportError> {
/// use ahp::transport::{BoxedTransport, TransportMessage};
/// use ahp::{Transport, TransportError};
/// use tokio::sync::mpsc;
///
/// struct NoopTransport;
/// impl Transport for NoopTransport {
///     async fn send(&mut self, _: TransportMessage) -> Result<(), TransportError> { Ok(()) }
///     async fn recv(&mut self) -> Result<Option<TransportMessage>, TransportError> { Ok(None) }
/// }
///
/// let boxed: BoxedTransport = BoxedTransport::new(NoopTransport);
/// // `boxed` itself implements `Transport` and can be handed to `Client::connect`.
/// # let _ = boxed;
/// # Ok(()) }
/// ```
pub struct BoxedTransport {
    inner: Box<dyn DynTransport>,
}

impl BoxedTransport {
    /// Wrap any [`Transport`] in a heap-allocated, object-safe handle.
    pub fn new<T: Transport>(transport: T) -> Self {
        Self {
            inner: Box::new(transport),
        }
    }

    /// Wrap an already-boxed object-safe transport.
    ///
    /// Useful when a factory produces `Box<dyn DynTransport>` directly
    /// (e.g. from a runtime-selected backend).
    pub fn from_dyn(inner: Box<dyn DynTransport>) -> Self {
        Self { inner }
    }
}

impl std::fmt::Debug for BoxedTransport {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("BoxedTransport").finish_non_exhaustive()
    }
}

impl Transport for BoxedTransport {
    fn send(
        &mut self,
        msg: TransportMessage,
    ) -> impl Future<Output = Result<(), TransportError>> + Send {
        self.inner.send(msg)
    }

    fn recv(
        &mut self,
    ) -> impl Future<Output = Result<Option<TransportMessage>, TransportError>> + Send {
        self.inner.recv()
    }

    fn close(&mut self) -> impl Future<Output = Result<(), TransportError>> + Send {
        self.inner.close()
    }
}

#[cfg(test)]
mod tests {
    use std::collections::VecDeque;
    use std::sync::{
        atomic::{AtomicBool, Ordering},
        Arc,
    };

    use ahp_types::messages::{JsonRpcMessage, JsonRpcSuccessResponse, JsonRpcVersion};

    use super::*;

    fn sample_message(id: u64) -> JsonRpcMessage {
        JsonRpcMessage::SuccessResponse(JsonRpcSuccessResponse {
            jsonrpc: JsonRpcVersion::V2,
            id,
            result: serde_json::json!({ "ok": true }),
        })
    }

    #[test]
    fn transport_message_roundtrips_parsed_text_and_binary() {
        let msg = sample_message(7);

        let parsed = TransportMessage::Parsed(msg.clone())
            .into_parsed()
            .expect("parsed message should decode");
        assert_eq!(parsed, msg);

        let encoded = TransportMessage::encode(&msg).expect("message should encode");
        assert!(matches!(encoded, TransportMessage::Text(_)));
        let text = match encoded {
            TransportMessage::Text(ref s) => s.clone(),
            _ => unreachable!("asserted Text variant above"),
        };
        assert_eq!(
            encoded
                .into_parsed()
                .expect("encoded text should round-trip"),
            msg
        );

        let from_binary = TransportMessage::Binary(text.into_bytes())
            .into_parsed()
            .expect("UTF-8 binary JSON should decode");
        assert_eq!(from_binary, msg);
    }

    #[test]
    fn transport_message_rejects_malformed_text_and_binary() {
        let bad_text = TransportMessage::Text("{not valid json".to_owned()).into_parsed();
        assert!(matches!(bad_text, Err(TransportError::Protocol(_))));

        let bad_json_bytes = TransportMessage::Binary(b"{\"jsonrpc\":".to_vec()).into_parsed();
        assert!(matches!(bad_json_bytes, Err(TransportError::Protocol(_))));

        let invalid_utf8 = TransportMessage::Binary(vec![0xff, 0xfe, 0xfd]).into_parsed();
        assert!(matches!(invalid_utf8, Err(TransportError::Protocol(_))));
    }

    struct RecordingTransport {
        sent: Arc<std::sync::Mutex<Vec<TransportMessage>>>,
        inbound: VecDeque<Result<Option<TransportMessage>, TransportError>>,
        closed: Arc<AtomicBool>,
        close_error: Option<String>,
    }

    impl Transport for RecordingTransport {
        async fn send(&mut self, msg: TransportMessage) -> Result<(), TransportError> {
            self.sent
                .lock()
                .expect("sent mutex should not be poisoned")
                .push(msg);
            Ok(())
        }

        async fn recv(&mut self) -> Result<Option<TransportMessage>, TransportError> {
            self.inbound.pop_front().unwrap_or(Ok(None))
        }

        async fn close(&mut self) -> Result<(), TransportError> {
            self.closed.store(true, Ordering::SeqCst);
            if let Some(reason) = &self.close_error {
                return Err(TransportError::Io(reason.clone()));
            }
            Ok(())
        }
    }

    struct DefaultCloseTransport;

    impl Transport for DefaultCloseTransport {
        async fn send(&mut self, _msg: TransportMessage) -> Result<(), TransportError> {
            Ok(())
        }

        async fn recv(&mut self) -> Result<Option<TransportMessage>, TransportError> {
            Ok(None)
        }
    }

    #[tokio::test]
    async fn boxed_transport_new_forwards_send_recv_close_and_debug() {
        let sent = Arc::new(std::sync::Mutex::new(Vec::new()));
        let closed = Arc::new(AtomicBool::new(false));
        let msg_in = TransportMessage::Parsed(sample_message(1));
        let msg_out = TransportMessage::encode(&sample_message(2)).expect("message should encode");

        let inner = RecordingTransport {
            sent: Arc::clone(&sent),
            inbound: VecDeque::from([Ok(Some(msg_in.clone())), Ok(None)]),
            closed: Arc::clone(&closed),
            close_error: None,
        };

        let mut boxed = BoxedTransport::new(inner);
        assert!(format!("{boxed:?}").contains("BoxedTransport"));

        Transport::send(&mut boxed, msg_out.clone())
            .await
            .expect("send should succeed");
        assert_eq!(
            sent.lock()
                .expect("sent mutex should not be poisoned")
                .as_slice(),
            &[msg_out]
        );

        assert_eq!(
            Transport::recv(&mut boxed)
                .await
                .expect("first recv should succeed"),
            Some(msg_in)
        );
        assert_eq!(
            Transport::recv(&mut boxed)
                .await
                .expect("EOF recv should succeed"),
            None
        );

        Transport::close(&mut boxed)
            .await
            .expect("close should succeed");
        assert!(closed.load(Ordering::SeqCst));
    }

    #[tokio::test]
    async fn boxed_transport_from_dyn_propagates_errors_and_default_close_succeeds() {
        let inner: Box<dyn DynTransport> = Box::new(RecordingTransport {
            sent: Arc::new(std::sync::Mutex::new(Vec::new())),
            inbound: VecDeque::from([Err(TransportError::Closed)]),
            closed: Arc::new(AtomicBool::new(false)),
            close_error: Some("socket reset".to_owned()),
        });
        let mut boxed = BoxedTransport::from_dyn(inner);
        assert!(matches!(
            Transport::recv(&mut boxed).await,
            Err(TransportError::Closed)
        ));
        assert!(matches!(
            Transport::close(&mut boxed).await,
            Err(TransportError::Io(ref msg)) if msg == "socket reset"
        ));

        let mut default_close = BoxedTransport::new(DefaultCloseTransport);
        Transport::close(&mut default_close)
            .await
            .expect("default close should succeed");
        assert_eq!(
            Transport::recv(&mut default_close)
                .await
                .expect("recv should return None"),
            None
        );
    }
}
