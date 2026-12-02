package ahp

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"testing"
	"time"
)

func TestTransportErrorFormattingAndUnwrap(t *testing.T) {
	withCause := &TransportError{Kind: "io", Err: io.ErrUnexpectedEOF}
	if got, want := withCause.Error(), "ahp: transport io: unexpected EOF"; got != want {
		t.Fatalf("Error() = %q, want %q", got, want)
	}
	if !errors.Is(withCause, io.ErrUnexpectedEOF) {
		t.Fatalf("expected errors.Is(withCause, io.ErrUnexpectedEOF) to be true")
	}

	withoutCause := &TransportError{Kind: "closed"}
	if got, want := withoutCause.Error(), "ahp: transport closed"; got != want {
		t.Fatalf("Error() = %q, want %q", got, want)
	}
	if withoutCause.Unwrap() != nil {
		t.Fatalf("expected nil Unwrap(), got %v", withoutCause.Unwrap())
	}

	var nilErr *TransportError
	if got := nilErr.Error(); got != "<nil>" {
		t.Fatalf("nil TransportError.Error() = %q, want %q", got, "<nil>")
	}
	if nilErr.Unwrap() != nil {
		t.Fatalf("nil TransportError.Unwrap() = %v, want nil", nilErr.Unwrap())
	}
}

func TestRPCAndUnknownSubscriptionErrors(t *testing.T) {
	rpcErr := &RPCError{
		Code:    -32601,
		Message: "method not found",
		Data:    json.RawMessage(`{"method":"foo"}`),
	}
	if got, want := rpcErr.Error(), "ahp: rpc error -32601: method not found"; got != want {
		t.Fatalf("RPCError.Error() = %q, want %q", got, want)
	}
	var nilRPC *RPCError
	if got := nilRPC.Error(); got != "<nil>" {
		t.Fatalf("nil RPCError.Error() = %q, want %q", got, "<nil>")
	}

	subErr := &UnknownSubscriptionError{URI: "ahp-session:/s1"}
	if got, want := subErr.Error(), "ahp: no such subscription: ahp-session:/s1"; got != want {
		t.Fatalf("UnknownSubscriptionError.Error() = %q, want %q", got, want)
	}
	var nilSub *UnknownSubscriptionError
	if got := nilSub.Error(); got != "<nil>" {
		t.Fatalf("nil UnknownSubscriptionError.Error() = %q, want %q", got, "<nil>")
	}
}

func TestCtxErr(t *testing.T) {
	if got := ctxErr(context.Background()); !errors.Is(got, ErrShutdown) {
		t.Fatalf("ctxErr(Background) = %v, want ErrShutdown", got)
	}

	if got := ctxErr(nil); !errors.Is(got, ErrShutdown) {
		t.Fatalf("ctxErr(nil) = %v, want ErrShutdown", got)
	}

	canceled, cancel := context.WithCancel(context.Background())
	cancel()
	if got := ctxErr(canceled); !errors.Is(got, context.Canceled) {
		t.Fatalf("ctxErr(canceled) = %v, want context.Canceled", got)
	}

	timedOut, cancelTimeout := context.WithDeadline(context.Background(), time.Unix(0, 0))
	defer cancelTimeout()
	if got := ctxErr(timedOut); !errors.Is(got, context.DeadlineExceeded) {
		t.Fatalf("ctxErr(timedOut) = %v, want context.DeadlineExceeded", got)
	}
}
