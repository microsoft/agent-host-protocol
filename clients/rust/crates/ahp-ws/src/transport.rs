//! WebSocket transport implementation built on `tokio-tungstenite`.

use ahp::{Transport, TransportError, TransportMessage};
use futures_util::{SinkExt, StreamExt};
use thiserror::Error;
use tokio::net::TcpStream;
use tokio_tungstenite::tungstenite::{
    error::ProtocolError, protocol::frame::coding::CloseCode, Error as WsError, Message,
};
use tokio_tungstenite::{connect_async, MaybeTlsStream, WebSocketStream};
use url::Url;

/// Errors that can occur while building a [`WebSocketTransport`].
#[derive(Debug, Error)]
pub enum WebSocketTransportError {
    /// The URL could not be parsed.
    #[error("invalid url: {0}")]
    InvalidUrl(#[from] url::ParseError),
    /// The underlying WebSocket handshake or I/O failed.
    #[error("websocket error: {0}")]
    WebSocket(#[from] tokio_tungstenite::tungstenite::Error),
}

type WsStream = WebSocketStream<MaybeTlsStream<TcpStream>>;

/// A [`Transport`] backed by a `tokio-tungstenite` WebSocket stream.
///
/// Use [`WebSocketTransport::connect`] for the common case, or
/// [`WebSocketTransport::from_stream`] when you need custom connection
/// options (custom TLS configuration, additional headers, etc.).
///
/// # Example
///
/// ```no_run
/// use ahp::{Client, ClientConfig};
/// use ahp_ws::WebSocketTransport;
///
/// # async fn run() -> Result<(), Box<dyn std::error::Error>> {
/// let transport = WebSocketTransport::connect("ws://localhost:12345").await?;
/// let client = Client::connect(transport, ClientConfig::default()).await?;
/// client.initialize("demo".into(), vec!["0.1.0".into()], vec![]).await?;
/// # Ok(()) }
/// ```
pub struct WebSocketTransport {
    inner: WsStream,
    closed: bool,
}

impl WebSocketTransport {
    /// Open a new WebSocket connection to `url`.
    ///
    /// Both `ws://` and `wss://` schemes are accepted; the `wss://` TLS
    /// backend is chosen at compile time by Cargo feature (see the crate
    /// docs), defaulting to rustls with OS-trust-store roots. The URL is
    /// parsed eagerly so malformed URLs surface as
    /// [`WebSocketTransportError::InvalidUrl`] before any network I/O.
    pub async fn connect(url: &str) -> Result<Self, WebSocketTransportError> {
        let _parsed = Url::parse(url)?; // validate early
        let (stream, _resp) = connect_async(url).await?;
        Ok(Self {
            inner: stream,
            closed: false,
        })
    }

    /// Wrap an already-connected WebSocket stream.
    ///
    /// Use this when you need to drive the `tokio-tungstenite`
    /// handshake yourself — for custom TLS configuration, request
    /// headers, or to reuse an existing socket.
    pub fn from_stream(inner: WsStream) -> Self {
        Self {
            inner,
            closed: false,
        }
    }
}

impl Transport for WebSocketTransport {
    async fn send(&mut self, msg: TransportMessage) -> Result<(), TransportError> {
        if self.closed {
            return Err(TransportError::Closed);
        }
        let frame = match msg {
            TransportMessage::Parsed(m) => {
                let s = serde_json::to_string(&m)
                    .map_err(|e| TransportError::Protocol(e.to_string()))?;
                Message::Text(s.into())
            }
            TransportMessage::Text(s) => Message::Text(s.into()),
            TransportMessage::Binary(b) => Message::Binary(b.into()),
        };
        self.inner.send(frame).await.map_err(|e| match e {
            WsError::ConnectionClosed
            | WsError::AlreadyClosed
            | WsError::Protocol(ProtocolError::SendAfterClosing) => {
                self.closed = true;
                TransportError::Closed
            }
            other => TransportError::Io(other.to_string()),
        })
    }

    async fn recv(&mut self) -> Result<Option<TransportMessage>, TransportError> {
        if self.closed {
            return Ok(None);
        }
        loop {
            match self.inner.next().await {
                None | Some(Err(WsError::ConnectionClosed | WsError::AlreadyClosed)) => {
                    self.closed = true;
                    return Ok(None);
                }
                Some(Err(e)) => return Err(TransportError::Io(e.to_string())),
                Some(Ok(Message::Text(s))) => {
                    return Ok(Some(TransportMessage::Text(s.to_string())))
                }
                Some(Ok(Message::Binary(b))) => {
                    return Ok(Some(TransportMessage::Binary(b.into())))
                }
                Some(Ok(Message::Close(frame))) => match frame {
                    None => {
                        self.closed = true;
                        return Ok(None);
                    }
                    Some(cf) if matches!(cf.code, CloseCode::Normal | CloseCode::Away) => {
                        self.closed = true;
                        return Ok(None);
                    }
                    Some(cf) => {
                        return Err(TransportError::Io(format!(
                            "websocket closed abnormally (code={:?}, reason={})",
                            cf.code, cf.reason
                        )))
                    }
                },
                // Ping, Pong, Frame: keep looping, tungstenite handles protocol-level response.
                Some(Ok(_)) => continue,
            }
        }
    }

    async fn close(&mut self) -> Result<(), TransportError> {
        if self.closed {
            return Ok(());
        }
        self.closed = true;
        match self.inner.close(None).await {
            Ok(())
            | Err(
                WsError::ConnectionClosed
                | WsError::AlreadyClosed
                | WsError::Protocol(ProtocolError::SendAfterClosing),
            ) => Ok(()),
            Err(e) => Err(TransportError::Io(e.to_string())),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use tokio::net::TcpListener;
    use tokio_tungstenite::accept_async;
    use tokio_tungstenite::tungstenite::protocol::CloseFrame;

    async fn spawn_ws_server<F, Fut>(handler: F) -> String
    where
        F: FnOnce(WebSocketStream<TcpStream>) -> Fut + Send + 'static,
        Fut: std::future::Future<Output = ()> + Send + 'static,
    {
        let listener = TcpListener::bind("127.0.0.1:0")
            .await
            .expect("bind loopback listener");
        let addr = listener.local_addr().expect("listener local_addr");
        tokio::spawn(async move {
            if let Ok((stream, _)) = listener.accept().await {
                if let Ok(ws) = accept_async(stream).await {
                    handler(ws).await;
                }
            }
        });
        format!("ws://{addr}")
    }

    #[tokio::test]
    async fn connect_rejects_invalid_url_early() {
        let err = WebSocketTransport::connect("not a valid url")
            .await
            .err()
            .expect("expected InvalidUrl error");
        assert!(matches!(err, WebSocketTransportError::InvalidUrl(_)));
    }

    #[tokio::test]
    async fn text_and_binary_round_trip_and_clean_close() {
        let url = spawn_ws_server(|mut ws| async move {
            for _ in 0..2 {
                if let Some(Ok(msg)) = ws.next().await {
                    let _ = ws.send(msg).await;
                }
            }
            let _ = ws
                .close(Some(CloseFrame {
                    code: CloseCode::Normal,
                    reason: "bye".into(),
                }))
                .await;
        })
        .await;

        let mut tr = WebSocketTransport::connect(&url)
            .await
            .expect("connect to loopback server");

        tr.send(TransportMessage::Text(r#"{"jsonrpc":"2.0"}"#.into()))
            .await
            .expect("send text");
        let got = tr.recv().await.expect("recv text");
        assert!(matches!(got, Some(TransportMessage::Text(ref s)) if s == r#"{"jsonrpc":"2.0"}"#));

        tr.send(TransportMessage::Binary(vec![1, 2, 3]))
            .await
            .expect("send binary");
        let got = tr.recv().await.expect("recv binary");
        assert!(matches!(got, Some(TransportMessage::Binary(ref b)) if b == &[1, 2, 3]));

        assert!(tr.recv().await.expect("clean close").is_none());
        // Closing after remote close is idempotent.
        tr.close().await.expect("close after remote close");
        tr.close().await.expect("second close is idempotent");
    }

    #[tokio::test]
    async fn abnormal_close_returns_transport_error() {
        let url = spawn_ws_server(|mut ws| async move {
            let _ = ws
                .close(Some(CloseFrame {
                    code: CloseCode::Error,
                    reason: "server exploded".into(),
                }))
                .await;
        })
        .await;

        let mut tr = WebSocketTransport::connect(&url)
            .await
            .expect("connect to loopback server");

        let err = tr
            .recv()
            .await
            .expect_err("abnormal close must surface as TransportError");
        assert!(
            matches!(
                &err,
                TransportError::Io(msg) if msg.contains("Error") && msg.contains("server exploded")
            ),
            "expected TransportError::Io with close code and reason, got {err:?}"
        );
    }

    #[tokio::test]
    async fn local_close_is_idempotent() {
        let url =
            spawn_ws_server(|mut ws| async move { while let Some(Ok(_)) = ws.next().await {} })
                .await;

        let mut tr = WebSocketTransport::connect(&url)
            .await
            .expect("connect to loopback server");

        tr.close().await.expect("first close");
        tr.close().await.expect("second close");
    }

    #[tokio::test]
    async fn send_after_local_close_returns_closed_and_recv_returns_none() {
        let url =
            spawn_ws_server(|mut ws| async move { while let Some(Ok(_)) = ws.next().await {} })
                .await;

        let mut tr = WebSocketTransport::connect(&url)
            .await
            .expect("connect to loopback server");

        tr.close().await.expect("close");
        let send_err = tr
            .send(TransportMessage::Text("{}".into()))
            .await
            .expect_err("send after close must fail with Closed");
        assert!(matches!(send_err, TransportError::Closed));
        assert!(tr.recv().await.expect("recv after close").is_none());
    }

    #[tokio::test]
    async fn send_after_remote_clean_close_returns_closed_and_recv_stays_none() {
        let url = spawn_ws_server(|mut ws| async move {
            let _ = ws
                .close(Some(CloseFrame {
                    code: CloseCode::Normal,
                    reason: "bye".into(),
                }))
                .await;
        })
        .await;

        let mut tr = WebSocketTransport::connect(&url)
            .await
            .expect("connect to loopback server");

        assert!(tr.recv().await.expect("clean close").is_none());
        assert!(tr
            .recv()
            .await
            .expect("second recv after clean close")
            .is_none());
        let send_err = tr
            .send(TransportMessage::Text("{}".into()))
            .await
            .expect_err("send after remote clean close must fail with Closed");
        assert!(matches!(send_err, TransportError::Closed));
    }

    #[tokio::test]
    async fn abrupt_tcp_drop_returns_transport_io_error() {
        let url = spawn_ws_server(|ws| async move {
            // Drop the accepted WebSocket stream without sending a Close frame.
            drop(ws);
        })
        .await;

        let mut tr = WebSocketTransport::connect(&url)
            .await
            .expect("connect to loopback server");

        let err = tr.recv().await.expect_err(
            "abrupt TCP EOF without close handshake must surface as TransportError::Io",
        );
        assert!(matches!(err, TransportError::Io(_)), "got {err:?}");
    }
}
