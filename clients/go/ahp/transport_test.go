package ahp

import (
	"context"
	"errors"
	"sync"
	"sync/atomic"
	"testing"

	"github.com/microsoft/agent-host-protocol/clients/go/ahptypes"
)

type serialCheckTransport struct {
	inFlight atomic.Int32
	overlap  atomic.Bool
	sent     int
	closed   bool
}

func (t *serialCheckTransport) Send(_ context.Context, _ TransportMessage) error {
	if t.inFlight.Add(1) > 1 {
		t.overlap.Store(true)
	}
	defer t.inFlight.Add(-1)
	t.sent++
	return nil
}

func (t *serialCheckTransport) Recv(_ context.Context) (TransportMessage, error) {
	return TransportMessage{}, &TransportError{Kind: "closed", Err: ErrClosed}
}

func (t *serialCheckTransport) Close(_ context.Context) error {
	t.closed = true
	return nil
}

func TestBoxedTransportNilGuards(t *testing.T) {
	ctx := context.Background()
	cases := []struct {
		name string
		b    *BoxedTransport
	}{
		{name: "nil receiver", b: nil},
		{name: "nil inner", b: NewBoxedTransport(nil)},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			err := tc.b.Send(ctx, NewTextMessage(`{"jsonrpc":"2.0","method":"ping"}`))
			var te *TransportError
			if !errors.As(err, &te) || te.Kind != "closed" || !errors.Is(err, ErrClosed) {
				t.Fatalf("Send: expected closed TransportError wrapping ErrClosed, got %v", err)
			}

			_, err = tc.b.Recv(ctx)
			te = nil
			if !errors.As(err, &te) || te.Kind != "closed" || !errors.Is(err, ErrClosed) {
				t.Fatalf("Recv: expected closed TransportError wrapping ErrClosed, got %v", err)
			}

			if err := tc.b.Close(ctx); err != nil {
				t.Fatalf("Close: expected nil error, got %v", err)
			}
		})
	}
}

func TestBoxedTransportSerializesConcurrentSend(t *testing.T) {
	inner := &serialCheckTransport{}
	boxed := NewBoxedTransport(inner)

	const workers = 16
	const perWorker = 25
	var wg sync.WaitGroup
	wg.Add(workers)
	for range workers {
		go func() {
			defer wg.Done()
			for range perWorker {
				if err := boxed.Send(context.Background(), NewTextMessage(`{"jsonrpc":"2.0","method":"ping"}`)); err != nil {
					t.Errorf("Send failed: %v", err)
					return
				}
			}
		}()
	}
	wg.Wait()

	if inner.overlap.Load() {
		t.Fatal("expected BoxedTransport.Send to serialize concurrent writers")
	}
	if inner.sent != workers*perWorker {
		t.Fatalf("expected %d sent frames, got %d", workers*perWorker, inner.sent)
	}
	if err := boxed.Close(context.Background()); err != nil {
		t.Fatalf("Close failed: %v", err)
	}
	if !inner.closed {
		t.Fatal("expected Close to forward to inner transport")
	}
}

func TestTransportMessageConversions(t *testing.T) {
	orig := ahptypes.JsonRpcMessage{
		Notification: &ahptypes.JsonRpcNotification{
			JsonRpc: ahptypes.JsonRpcV2,
			Method:  "ping",
		},
	}

	encoded, err := EncodeMessage(orig)
	if err != nil {
		t.Fatalf("EncodeMessage failed: %v", err)
	}
	payload, isBinary, err := encoded.Bytes()
	if err != nil || isBinary {
		t.Fatalf("Bytes(text): got isBinary=%v err=%v", isBinary, err)
	}
	parsedFromText, err := encoded.IntoParsed()
	if err != nil || parsedFromText.Notification == nil || parsedFromText.Notification.Method != "ping" {
		t.Fatalf("IntoParsed(text): got %+v, err=%v", parsedFromText, err)
	}

	binMsg := NewBinaryMessage(payload)
	binBytes, isBinary, err := binMsg.Bytes()
	if err != nil || !isBinary || string(binBytes) != string(payload) {
		t.Fatalf("Bytes(binary): got isBinary=%v err=%v", isBinary, err)
	}
	parsedFromBin, err := binMsg.IntoParsed()
	if err != nil || parsedFromBin.Notification == nil || parsedFromBin.Notification.Method != "ping" {
		t.Fatalf("IntoParsed(binary): got %+v, err=%v", parsedFromBin, err)
	}

	parsedMsg := NewParsedMessage(orig)
	if _, isBinary, err := parsedMsg.Bytes(); err != nil || isBinary {
		t.Fatalf("Bytes(parsed): got isBinary=%v err=%v", isBinary, err)
	}
	if out, err := parsedMsg.IntoParsed(); err != nil || out.Notification == nil || out.Notification.Method != "ping" {
		t.Fatalf("IntoParsed(parsed): got %+v, err=%v", out, err)
	}

	var empty TransportMessage
	if _, err := empty.IntoParsed(); err == nil {
		t.Fatal("expected error for empty TransportMessage.IntoParsed")
	}
	if _, _, err := empty.Bytes(); err == nil {
		t.Fatal("expected error for empty TransportMessage.Bytes")
	}
}
