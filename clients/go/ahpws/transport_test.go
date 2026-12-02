package ahpws_test

import (
	"bytes"
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/coder/websocket"

	"github.com/microsoft/agent-host-protocol/clients/go/ahp"
	"github.com/microsoft/agent-host-protocol/clients/go/ahpws"
)

func startWSServer(t *testing.T, handler func(ctx context.Context, conn *websocket.Conn)) string {
	t.Helper()
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		conn, err := websocket.Accept(w, r, nil)
		if err != nil {
			return
		}
		defer conn.CloseNow()
		handler(r.Context(), conn)
	}))
	t.Cleanup(srv.Close)
	return "ws" + strings.TrimPrefix(srv.URL, "http")
}

func TestTransportTextAndBinaryRoundTrip(t *testing.T) {
	url := startWSServer(t, func(ctx context.Context, conn *websocket.Conn) {
		for i := 0; i < 2; i++ {
			mt, data, err := conn.Read(ctx)
			if err != nil {
				return
			}
			if err := conn.Write(ctx, mt, data); err != nil {
				return
			}
		}
		_ = conn.Close(websocket.StatusNormalClosure, "done")
	})

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	tr, err := ahpws.Connect(ctx, url)
	if err != nil {
		t.Fatalf("Connect: %v", err)
	}
	defer tr.Close(ctx)

	if err := tr.Send(ctx, ahp.NewTextMessage(`{"jsonrpc":"2.0","method":"ping"}`)); err != nil {
		t.Fatalf("Send text: %v", err)
	}
	gotText, err := tr.Recv(ctx)
	if err != nil {
		t.Fatalf("Recv text: %v", err)
	}
	payload, isBinary, err := gotText.Bytes()
	if err != nil || isBinary || string(payload) != `{"jsonrpc":"2.0","method":"ping"}` {
		t.Fatalf("unexpected text frame: payload=%q isBinary=%v err=%v", payload, isBinary, err)
	}

	bin := []byte(`{"jsonrpc":"2.0","id":1,"result":{}}`)
	if err := tr.Send(ctx, ahp.NewBinaryMessage(bin)); err != nil {
		t.Fatalf("Send binary: %v", err)
	}
	gotBin, err := tr.Recv(ctx)
	if err != nil {
		t.Fatalf("Recv binary: %v", err)
	}
	payload, isBinary, err = gotBin.Bytes()
	if err != nil || !isBinary || !bytes.Equal(payload, bin) {
		t.Fatalf("unexpected binary frame: payload=%q isBinary=%v err=%v", payload, isBinary, err)
	}
}

func TestTransportCleanCloseReturnsErrClosed(t *testing.T) {
	for _, code := range []websocket.StatusCode{
		websocket.StatusNormalClosure,
		websocket.StatusGoingAway,
	} {
		t.Run(code.String(), func(t *testing.T) {
			url := startWSServer(t, func(_ context.Context, conn *websocket.Conn) {
				_ = conn.Close(code, "bye")
			})

			ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
			defer cancel()

			tr, err := ahpws.Connect(ctx, url)
			if err != nil {
				t.Fatalf("Connect: %v", err)
			}
			defer tr.Close(ctx)

			_, err = tr.Recv(ctx)
			if !errors.Is(err, ahp.ErrClosed) {
				t.Fatalf("expected ahp.ErrClosed for %v, got %v", code, err)
			}
			// Subsequent Recv and Send calls must also surface ahp.ErrClosed.
			if _, err := tr.Recv(ctx); !errors.Is(err, ahp.ErrClosed) {
				t.Fatalf("subsequent Recv after remote close: expected ahp.ErrClosed, got %v", err)
			}
			if err := tr.Send(ctx, ahp.NewTextMessage(`{}`)); !errors.Is(err, ahp.ErrClosed) {
				t.Fatalf("subsequent Send after remote close: expected ahp.ErrClosed, got %v", err)
			}
			// Closing after remote close should remain clean and idempotent.
			if err := tr.Close(ctx); err != nil {
				t.Fatalf("Close after remote close: %v", err)
			}
		})
	}
}

func TestTransportAbnormalClosePreservesCloseError(t *testing.T) {
	url := startWSServer(t, func(_ context.Context, conn *websocket.Conn) {
		_ = conn.Close(websocket.StatusInternalError, "server failure")
	})

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	tr, err := ahpws.Connect(ctx, url)
	if err != nil {
		t.Fatalf("Connect: %v", err)
	}
	defer tr.Close(ctx)

	_, err = tr.Recv(ctx)
	if err == nil {
		t.Fatal("expected error on abnormal close")
	}
	if errors.Is(err, ahp.ErrClosed) {
		t.Fatalf("abnormal close must not be reported as clean ahp.ErrClosed: %v", err)
	}
	if got := websocket.CloseStatus(err); got != websocket.StatusInternalError {
		t.Fatalf("expected StatusInternalError, got %v (err=%v)", got, err)
	}
}

func TestTransportLocalCloseReturnsErrClosedAndIsIdempotent(t *testing.T) {
	done := make(chan struct{})
	url := startWSServer(t, func(ctx context.Context, conn *websocket.Conn) {
		defer close(done)
		_, _, _ = conn.Read(ctx)
	})

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	tr, err := ahpws.Connect(ctx, url)
	if err != nil {
		t.Fatalf("Connect: %v", err)
	}

	recvErrCh := make(chan error, 1)
	go func() {
		_, rerr := tr.Recv(ctx)
		recvErrCh <- rerr
	}()

	// Give Recv a moment to park on conn.Read before closing.
	time.Sleep(20 * time.Millisecond)

	if err := tr.Close(ctx); err != nil {
		t.Fatalf("first Close: %v", err)
	}
	if err := tr.Close(ctx); err != nil {
		t.Fatalf("second Close must be idempotent: %v", err)
	}

	select {
	case rerr := <-recvErrCh:
		if !errors.Is(rerr, ahp.ErrClosed) {
			t.Fatalf("in-flight Recv after Close: expected ahp.ErrClosed, got %v", rerr)
		}
	case <-time.After(3 * time.Second):
		t.Fatal("in-flight Recv did not unblock after Close")
	}

	if _, err := tr.Recv(ctx); !errors.Is(err, ahp.ErrClosed) {
		t.Fatalf("subsequent Recv after Close: expected ahp.ErrClosed, got %v", err)
	}
	if err := tr.Send(ctx, ahp.NewTextMessage(`{}`)); !errors.Is(err, ahp.ErrClosed) {
		t.Fatalf("subsequent Send after Close: expected ahp.ErrClosed, got %v", err)
	}

	<-done
}

func TestTransportRecvRespectsContextCancellation(t *testing.T) {
	url := startWSServer(t, func(ctx context.Context, conn *websocket.Conn) {
		_, _, _ = conn.Read(ctx)
	})

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	tr, err := ahpws.Connect(ctx, url)
	if err != nil {
		t.Fatalf("Connect: %v", err)
	}
	defer tr.Close(ctx)

	recvCtx, recvCancel := context.WithTimeout(ctx, 30*time.Millisecond)
	defer recvCancel()

	_, err = tr.Recv(recvCtx)
	if !errors.Is(err, context.DeadlineExceeded) {
		t.Fatalf("expected context.DeadlineExceeded, got %v", err)
	}
}

func TestTransportReadLimitEnforced(t *testing.T) {
	url := startWSServer(t, func(ctx context.Context, conn *websocket.Conn) {
		_ = conn.Write(ctx, websocket.MessageText, bytes.Repeat([]byte("a"), 256))
		_, _, _ = conn.Read(ctx)
	})

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	tr, err := ahpws.Connect(ctx, url, ahpws.DialOptions{ReadLimit: 64})
	if err != nil {
		t.Fatalf("Connect: %v", err)
	}
	defer tr.Close(ctx)

	_, err = tr.Recv(ctx)
	if err == nil {
		t.Fatal("expected read-limit error")
	}
	if errors.Is(err, ahp.ErrClosed) {
		t.Fatalf("read-limit violation must not be masked as ahp.ErrClosed: %v", err)
	}
}
