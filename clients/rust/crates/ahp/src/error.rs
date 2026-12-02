//! Error types used across the SDK.
//!
//! Two error families are exposed:
//!
//! - [`TransportError`] — failures of an underlying [`crate::Transport`]
//!   implementation (closed connection, framing/IO errors).
//! - [`ClientError`] — failures of the higher-level [`crate::Client`]
//!   API: transport errors, JSON-RPC error responses, deserialization
//!   problems, shutdown, cancellation, missing subscriptions, and
//!   sequence gaps that require resubscribing.
//!
//! `ClientError` implements `From<TransportError>` and
//! `From<serde_json::Error>` so client code can use `?` freely.

use ahp_types::messages::JsonRpcError;
use thiserror::Error;

/// Errors raised by a [`crate::Transport`] implementation.
#[derive(Debug, Error)]
pub enum TransportError {
    /// The connection was closed by the remote peer or the transport
    /// reached end-of-stream.
    #[error("connection closed")]
    Closed,

    /// An I/O error occurred on the underlying transport.
    #[error("io error: {0}")]
    Io(String),

    /// The transport received bytes that could not be decoded as a
    /// JSON-RPC message.
    #[error("protocol error: {0}")]
    Protocol(String),
}

/// Errors produced by the SDK client.
#[derive(Debug, Error)]
pub enum ClientError {
    /// A transport-level error prevented the request from completing.
    #[error("transport error: {0}")]
    Transport(#[from] TransportError),

    /// The server returned a JSON-RPC error response.
    #[error("rpc error {}: {}", .0.code, .0.message)]
    Rpc(JsonRpcError),

    /// The response payload could not be decoded into the expected type.
    #[error("failed to deserialize response: {0}")]
    Deserialization(#[from] serde_json::Error),

    /// The client was shut down while the request was in flight.
    #[error("client shut down")]
    Shutdown,

    /// The request was cancelled locally, e.g. because the drop-guard
    /// associated with its handle was dropped.
    #[error("request cancelled")]
    Cancelled,

    /// The requested session or terminal subscription is not tracked by
    /// this client.
    #[error("no such subscription: {0}")]
    UnknownSubscription(String),

    /// An action envelope arrived out of sequence and recovery was
    /// required, but no snapshot was available.
    #[error("sequence gap detected; resubscribe required")]
    SequenceGap,
}

#[cfg(test)]
mod tests {
    use std::error::Error as _;

    use super::*;

    #[test]
    fn transport_error_display_messages() {
        assert_eq!(TransportError::Closed.to_string(), "connection closed");
        assert_eq!(
            TransportError::Io("reset by peer".to_owned()).to_string(),
            "io error: reset by peer"
        );
        assert_eq!(
            TransportError::Protocol("bad frame".to_owned()).to_string(),
            "protocol error: bad frame"
        );
    }

    #[test]
    fn client_error_display_and_from_conversions() {
        let from_transport: ClientError = TransportError::Closed.into();
        assert!(matches!(
            from_transport,
            ClientError::Transport(TransportError::Closed)
        ));
        assert_eq!(
            from_transport.to_string(),
            "transport error: connection closed"
        );
        assert!(from_transport.source().is_some());

        let json_err = serde_json::from_str::<serde_json::Value>("{bad")
            .expect_err("invalid json should fail");
        let from_json: ClientError = json_err.into();
        assert!(matches!(from_json, ClientError::Deserialization(_)));
        assert!(from_json
            .to_string()
            .starts_with("failed to deserialize response: "));
        assert!(from_json.source().is_some());

        let rpc = ClientError::Rpc(JsonRpcError {
            code: -32601,
            message: "method not found".to_owned(),
            data: None,
        });
        assert_eq!(rpc.to_string(), "rpc error -32601: method not found");
        assert_eq!(ClientError::Shutdown.to_string(), "client shut down");
        assert_eq!(ClientError::Cancelled.to_string(), "request cancelled");
        assert_eq!(
            ClientError::UnknownSubscription("ahp-session:/abc".to_owned()).to_string(),
            "no such subscription: ahp-session:/abc"
        );
        assert_eq!(
            ClientError::SequenceGap.to_string(),
            "sequence gap detected; resubscribe required"
        );
    }
}
