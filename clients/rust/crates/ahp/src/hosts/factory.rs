//! Pluggable transport factory.

use std::future::Future;
use std::pin::Pin;

use crate::transport::BoxedTransport;
use crate::TransportError;

use super::types::HostId;

/// Factory that opens (or re-opens) a transport for a host.
///
/// The supervisor calls this on every connect attempt — including
/// reconnects — so consumers can refresh tokens, rotate URLs, or pick
/// different backends per attempt.
///
/// Any closure of shape `Fn(HostId) -> impl Future<Output = Result<BoxedTransport, TransportError>>`
/// implements this trait via the blanket impl below — you only need
/// to implement it manually for stateful factories.
///
/// ```no_run
/// use ahp::hosts::HostTransportFactory;
/// use ahp::transport::BoxedTransport;
/// use ahp::TransportError;
///
/// async fn open_ws(host_id: ahp::hosts::HostId) -> Result<BoxedTransport, TransportError> {
///     // Look up the URL for `host_id`, refresh tokens, etc.
///     # let _ = host_id;
///     # unimplemented!()
/// }
///
/// // `open_ws` already implements `HostTransportFactory`.
/// fn use_factory<F: HostTransportFactory>(_: F) {}
/// use_factory(open_ws);
/// ```
pub trait HostTransportFactory: Send + Sync + 'static {
    /// Open a fresh transport for `host_id`.
    ///
    /// Errors are surfaced as the host's `last_error` and trigger the
    /// reconnect schedule (or `Failed` state if reconnects are disabled
    /// or attempts are exhausted).
    fn open_transport(
        &self,
        host_id: HostId,
    ) -> Pin<Box<dyn Future<Output = Result<BoxedTransport, TransportError>> + Send + '_>>;
}

impl<F, Fut> HostTransportFactory for F
where
    F: Fn(HostId) -> Fut + Send + Sync + 'static,
    Fut: Future<Output = Result<BoxedTransport, TransportError>> + Send + 'static,
{
    fn open_transport(
        &self,
        host_id: HostId,
    ) -> Pin<Box<dyn Future<Output = Result<BoxedTransport, TransportError>> + Send + '_>> {
        Box::pin(self(host_id))
    }
}

#[cfg(test)]
mod tests {
    use std::sync::{
        atomic::{AtomicUsize, Ordering},
        Arc, Mutex,
    };

    use super::*;
    use crate::transport::{Transport, TransportMessage};

    struct StubTransport {
        sent: Arc<Mutex<Vec<TransportMessage>>>,
    }

    impl Transport for StubTransport {
        async fn send(&mut self, msg: TransportMessage) -> Result<(), TransportError> {
            self.sent
                .lock()
                .expect("stub sent lock not poisoned")
                .push(msg);
            Ok(())
        }

        async fn recv(&mut self) -> Result<Option<TransportMessage>, TransportError> {
            Ok(None)
        }

        async fn close(&mut self) -> Result<(), TransportError> {
            Ok(())
        }
    }

    async fn open_closed_stub(_host_id: HostId) -> Result<BoxedTransport, TransportError> {
        Ok(BoxedTransport::new(StubTransport {
            sent: Arc::new(Mutex::new(Vec::new())),
        }))
    }

    #[tokio::test]
    async fn closure_blanket_impl_forwards_host_id_and_returns_usable_transport() {
        let seen_ids: Arc<Mutex<Vec<HostId>>> = Arc::new(Mutex::new(Vec::new()));
        let sent: Arc<Mutex<Vec<TransportMessage>>> = Arc::new(Mutex::new(Vec::new()));
        let calls = Arc::new(AtomicUsize::new(0));

        let factory: Arc<dyn HostTransportFactory> = {
            let seen_ids = Arc::clone(&seen_ids);
            let sent = Arc::clone(&sent);
            let calls = Arc::clone(&calls);
            Arc::new(move |host_id: HostId| {
                let seen_ids = Arc::clone(&seen_ids);
                let sent = Arc::clone(&sent);
                let calls = Arc::clone(&calls);
                async move {
                    calls.fetch_add(1, Ordering::SeqCst);
                    seen_ids
                        .lock()
                        .expect("seen_ids lock not poisoned")
                        .push(host_id);
                    Ok(BoxedTransport::new(StubTransport { sent }))
                }
            })
        };

        let mut transport = factory
            .open_transport(HostId::new("host-alpha"))
            .await
            .expect("factory should return boxed transport");
        transport
            .send(TransportMessage::Text("hello".to_owned()))
            .await
            .expect("send should succeed");
        assert!(transport
            .recv()
            .await
            .expect("recv should succeed")
            .is_none());
        transport.close().await.expect("close should succeed");

        let _second = factory
            .open_transport(HostId::new("host-beta"))
            .await
            .expect("factory should support repeated opens");

        assert_eq!(calls.load(Ordering::SeqCst), 2);
        assert_eq!(
            *seen_ids.lock().expect("seen_ids lock not poisoned"),
            vec![HostId::new("host-alpha"), HostId::new("host-beta")]
        );
        assert_eq!(
            *sent.lock().expect("sent lock not poisoned"),
            vec![TransportMessage::Text("hello".to_owned())]
        );
    }

    #[tokio::test]
    async fn async_fn_blanket_impl_opens_transport() {
        let factory: Arc<dyn HostTransportFactory> = Arc::new(open_closed_stub);
        let mut transport = factory
            .open_transport(HostId::new("local"))
            .await
            .expect("async fn factory should open transport");
        assert!(transport
            .recv()
            .await
            .expect("recv should succeed")
            .is_none());
    }

    #[tokio::test]
    async fn closure_blanket_impl_propagates_transport_error() {
        let factory: Arc<dyn HostTransportFactory> = Arc::new(|host_id: HostId| async move {
            Err(TransportError::Io(format!(
                "connection refused for {}",
                host_id.as_str()
            )))
        });

        let err = factory
            .open_transport(HostId::new("remote-1"))
            .await
            .expect_err("factory error should propagate");
        assert!(err.to_string().contains("remote-1"));
    }
}
