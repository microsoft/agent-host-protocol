package hosts

import (
	"context"
	"encoding/json"
	"errors"
	"math"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/microsoft/agent-host-protocol/clients/go/ahp"
	"github.com/microsoft/agent-host-protocol/clients/go/ahptypes"
)

// fakeTransport is a tiny in-memory transport pair, mirroring the
// helper in ahp/client_test.go but exported via the test binary by
// duplication so the hosts package can use it without bouncing
// through an export.
type fakeTransport struct {
	inbox   chan ahp.TransportMessage
	outbox  chan ahp.TransportMessage
	closeMu *sync.Mutex
	closed  *bool
	closeCh chan struct{}
}

func newFakePair() (*fakeTransport, *fakeTransport) {
	a2b := make(chan ahp.TransportMessage, 16)
	b2a := make(chan ahp.TransportMessage, 16)
	closeCh := make(chan struct{})
	mu := &sync.Mutex{}
	closed := false
	return &fakeTransport{inbox: b2a, outbox: a2b, closeCh: closeCh, closeMu: mu, closed: &closed},
		&fakeTransport{inbox: a2b, outbox: b2a, closeCh: closeCh, closeMu: mu, closed: &closed}
}

func (t *fakeTransport) Send(ctx context.Context, m ahp.TransportMessage) error {
	select {
	case t.outbox <- m:
		return nil
	case <-ctx.Done():
		return ctx.Err()
	case <-t.closeCh:
		return ahp.ErrClosed
	}
}
func (t *fakeTransport) Recv(ctx context.Context) (ahp.TransportMessage, error) {
	select {
	case m := <-t.inbox:
		return m, nil
	case <-ctx.Done():
		return ahp.TransportMessage{}, ctx.Err()
	case <-t.closeCh:
		return ahp.TransportMessage{}, ahp.ErrClosed
	}
}
func (t *fakeTransport) Close(_ context.Context) error {
	t.closeMu.Lock()
	defer t.closeMu.Unlock()
	if !*t.closed {
		*t.closed = true
		close(t.closeCh)
	}
	return nil
}

// runFakeServer responds to one Initialize request with a stub
// InitializeResult. It exits when the transport closes.
func runFakeServer(t *testing.T, serverSide *fakeTransport) {
	runFakeServerWithInitializeResult(t, serverSide, ahptypes.InitializeResult{
		ProtocolVersion: ahptypes.ProtocolVersion,
	})
}

func runFakeServerWithInitializeResult(t *testing.T, serverSide *fakeTransport, initializeResult ahptypes.InitializeResult) {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()
	for {
		msg, err := serverSide.Recv(ctx)
		if err != nil {
			return
		}
		parsed, err := msg.IntoParsed()
		if err != nil {
			return
		}
		if parsed.Request == nil {
			continue
		}
		if parsed.Request.Method == "initialize" {
			result, _ := json.Marshal(initializeResult)
			resp := ahptypes.JsonRpcMessage{SuccessResponse: &ahptypes.JsonRpcSuccessResponse{
				JsonRpc: ahptypes.JsonRpcV2,
				ID:      parsed.Request.ID,
				Result:  result,
			}}
			out, _ := ahp.EncodeMessage(resp)
			_ = serverSide.Send(ctx, out)
		}
	}
}

func TestAutomationCapabilitiesUpdatedAcrossReconnect(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	multi := NewMultiHostClient()
	defer multi.Shutdown(context.Background())

	servers := make(chan *fakeTransport, 2)
	attempt := 0
	cfg := NewHostConfig("automation-host", "Automation Host", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		attempt++
		clientSide, serverSide := newFakePair()
		runHistoryLimit := int64(10)
		if attempt > 1 {
			runHistoryLimit = 25
		}
		go runFakeServerWithInitializeResult(t, serverSide, ahptypes.InitializeResult{
			ProtocolVersion: ahptypes.ProtocolVersion,
			Automations: &ahptypes.AutomationCapabilities{
				RunHistoryLimit: &runHistoryLimit,
			},
		})
		servers <- serverSide
		return clientSide, nil
	})
	cfg.ReconnectPolicy = ReconnectPolicy{
		MaxAttempts:       2,
		InitialBackoff:    time.Millisecond,
		MaxBackoff:        time.Millisecond,
		BackoffMultiplier: 1,
		ResetOnSuccess:    true,
	}

	handle, err := multi.AddHost(ctx, cfg)
	if err != nil {
		t.Fatalf("AddHost: %v", err)
	}
	if handle.Automations == nil {
		t.Fatal("initial Automations is nil")
	}
	if got := handle.Automations.RunHistoryLimit; got == nil || *got != 10 {
		t.Fatalf("initial run history limit = %v, want 10", got)
	}

	firstServer := <-servers
	if err := firstServer.Close(ctx); err != nil {
		t.Fatalf("close first server: %v", err)
	}

	for {
		handle = multi.Host(cfg.ID)
		if handle != nil &&
			handle.State.Kind == HostStateConnected &&
			handle.Automations != nil &&
			handle.Automations.RunHistoryLimit != nil &&
			*handle.Automations.RunHistoryLimit == 25 {
			break
		}
		select {
		case <-ctx.Done():
			t.Fatal("automation capabilities were not updated after reconnect")
		case <-time.After(time.Millisecond):
		}
	}
}

func TestAutomationTargetsNotSharedBetweenHandles(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	multi := NewMultiHostClient()
	defer multi.Shutdown(context.Background())

	cfg := NewHostConfig("targets-host", "Targets Host", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		clientSide, serverSide := newFakePair()
		go runFakeServerWithInitializeResult(t, serverSide, ahptypes.InitializeResult{
			ProtocolVersion: ahptypes.ProtocolVersion,
			Automations: &ahptypes.AutomationCapabilities{
				Targets: &ahptypes.AutomationTargetsCapabilities{
					PreviousSession: &ahptypes.AutomationPreviousSessionTargetCapability{},
					Chat:            &ahptypes.AutomationChatTargetCapability{},
				},
				Validate: &ahptypes.AutomationValidateCapability{},
			},
		})
		return clientSide, nil
	})

	handle, err := multi.AddHost(ctx, cfg)
	if err != nil {
		t.Fatalf("AddHost: %v", err)
	}
	handle.Automations.Targets.PreviousSession = nil
	handle.Automations.Targets.Chat = nil
	handle.Automations.Validate = nil

	got := multi.Host(cfg.ID).Automations
	if got == nil || got.Targets == nil || got.Targets.PreviousSession == nil || got.Targets.Chat == nil {
		t.Fatalf("targets = %+v, want previousSession and chat present", got)
	}
	if got.Validate == nil {
		t.Fatalf("validate = nil, want present")
	}
}

// TestSingleHostHandshake exercises the [Single] one-line constructor
// against a fake server and confirms the host transitions to the
// Connected state with a populated protocol version.
func TestSingleHostHandshake(t *testing.T) {
	clientSide, serverSide := newFakePair()
	go runFakeServer(t, serverSide)

	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()

	cfg := NewHostConfig("local", "Local", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		return clientSide, nil
	})
	multi, handle, err := Single(ctx, cfg)
	if err != nil {
		t.Fatalf("Single: %v", err)
	}
	defer multi.Shutdown(context.Background())

	if handle.State.Kind != HostStateConnected {
		t.Errorf("state = %s, want connected", handle.State.Kind)
	}
	if handle.ProtocolVersion != ahptypes.ProtocolVersion {
		t.Errorf("protocol version = %q, want %q", handle.ProtocolVersion, ahptypes.ProtocolVersion)
	}
	if handle.ClientID == "" {
		t.Error("ClientID should be auto-generated")
	}
}

// TestClientIDPersistedAcrossAdds checks that an InMemoryClientIDStore
// keeps the host's clientId stable across an AddHost → RemoveHost →
// AddHost cycle.
func TestClientIDPersistedAcrossAdds(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()

	multi := NewMultiHostClient()
	defer multi.Shutdown(context.Background())

	open := func() *fakeTransport {
		c, s := newFakePair()
		go runFakeServer(t, s)
		return c
	}

	cfg := NewHostConfig("host-a", "A", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		return open(), nil
	})

	h1, err := multi.AddHost(ctx, cfg)
	if err != nil {
		t.Fatalf("AddHost: %v", err)
	}
	firstID := h1.ClientID

	if err := multi.RemoveHost(ctx, cfg.ID); err != nil {
		t.Fatalf("RemoveHost: %v", err)
	}

	h2, err := multi.AddHost(ctx, cfg)
	if err != nil {
		t.Fatalf("AddHost again: %v", err)
	}
	if h2.ClientID != firstID {
		t.Errorf("ClientID changed across re-add: was %q got %q", firstID, h2.ClientID)
	}
}

func TestReconnectPolicyBackoffForDoesNotOverflow(t *testing.T) {
	p := DefaultReconnectPolicy()
	want := []struct {
		attempt uint32
		delay   time.Duration
	}{
		{0, time.Second},
		{1, time.Second},
		{2, 2 * time.Second},
		{3, 4 * time.Second},
		{4, 8 * time.Second},
		{5, 16 * time.Second},
		{6, 30 * time.Second},
		{35, 30 * time.Second},
		{100, 30 * time.Second},
		{1_000_000, 30 * time.Second},
		{math.MaxUint32, 30 * time.Second},
	}
	for _, tc := range want {
		if got := p.backoffFor(tc.attempt); got != tc.delay {
			t.Errorf("DefaultReconnectPolicy().backoffFor(%d) = %v, want %v", tc.attempt, got, tc.delay)
		}
	}

	unbounded := ReconnectPolicy{
		InitialBackoff:    time.Second,
		BackoffMultiplier: 2.0,
	}
	if got := unbounded.backoffFor(35); got != math.MaxInt64 {
		t.Errorf("unbounded backoffFor(35) = %v, want %v", got, time.Duration(math.MaxInt64))
	}
	if got := unbounded.backoffFor(100); got != math.MaxInt64 {
		t.Errorf("unbounded backoffFor(100) = %v, want %v", got, time.Duration(math.MaxInt64))
	}

	nanMult := ReconnectPolicy{
		InitialBackoff:    time.Second,
		MaxBackoff:        10 * time.Second,
		BackoffMultiplier: math.NaN(),
	}
	if got := nanMult.backoffFor(5); got != time.Second {
		t.Errorf("NaN multiplier backoffFor(5) = %v, want 1s", got)
	}

	infMult := ReconnectPolicy{
		InitialBackoff:    time.Second,
		MaxBackoff:        10 * time.Second,
		BackoffMultiplier: math.Inf(1),
	}
	if got := infMult.backoffFor(1); got != time.Second {
		t.Errorf("+Inf multiplier backoffFor(1) = %v, want 1s", got)
	}
	if got := infMult.backoffFor(2); got != 10*time.Second {
		t.Errorf("+Inf multiplier backoffFor(2) = %v, want 10s", got)
	}

	if got := DisabledReconnectPolicy().backoffFor(1); got != 0 {
		t.Errorf("DisabledReconnectPolicy().backoffFor(1) = %v, want 0", got)
	}
}

func TestDisabledReconnectPolicyPreventsReconnect(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()

	multi := NewMultiHostClient()
	defer multi.Shutdown(context.Background())

	var opens atomic.Int32
	servers := make(chan *fakeTransport, 2)
	cfg := NewHostConfig("disabled-host", "Disabled Host", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		opens.Add(1)
		clientSide, serverSide := newFakePair()
		go runFakeServer(t, serverSide)
		servers <- serverSide
		return clientSide, nil
	})
	cfg.ReconnectPolicy = DisabledReconnectPolicy()

	events := multi.Events()
	if _, err := multi.AddHost(ctx, cfg); err != nil {
		t.Fatalf("AddHost: %v", err)
	}

	firstServer := <-servers
	if err := firstServer.Close(ctx); err != nil {
		t.Fatalf("close server: %v", err)
	}

	for {
		select {
		case ev := <-events:
			if ev.State.Kind == HostStateReconnecting {
				t.Fatalf("unexpected reconnect attempt with DisabledReconnectPolicy: %+v", ev.State)
			}
			if ev.State.Kind == HostStateFailed {
				if got := opens.Load(); got != 1 {
					t.Fatalf("transport opened %d times, want 1", got)
				}
				return
			}
		case <-ctx.Done():
			t.Fatal("timed out waiting for HostStateFailed with DisabledReconnectPolicy")
		}
	}
}

func TestReconnectPolicyResetOnSuccessFalseAccumulatesAttempts(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	multi := NewMultiHostClient()
	defer multi.Shutdown(context.Background())

	servers := make(chan *fakeTransport, 4)
	cfg := NewHostConfig("no-reset-host", "No Reset Host", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		clientSide, serverSide := newFakePair()
		go runFakeServer(t, serverSide)
		servers <- serverSide
		return clientSide, nil
	})
	cfg.ReconnectPolicy = ReconnectPolicy{
		MaxAttempts:       2,
		InitialBackoff:    time.Millisecond,
		MaxBackoff:        time.Millisecond,
		BackoffMultiplier: 1,
		ResetOnSuccess:    false,
	}

	events := multi.Events()
	if _, err := multi.AddHost(ctx, cfg); err != nil {
		t.Fatalf("AddHost: %v", err)
	}

	// Drop 1 -> reconnect attempt 1 succeeds.
	if err := (<-servers).Close(ctx); err != nil {
		t.Fatalf("close server 1: %v", err)
	}
	waitForReconnectingAndConnected(t, ctx, events, 1)

	// Drop 2 -> reconnect attempt 2 succeeds (attempt counter was NOT reset).
	if err := (<-servers).Close(ctx); err != nil {
		t.Fatalf("close server 2: %v", err)
	}
	waitForReconnectingAndConnected(t, ctx, events, 2)

	// Drop 3 -> exceeds MaxAttempts (2) and fails without a 3rd reconnect.
	if err := (<-servers).Close(ctx); err != nil {
		t.Fatalf("close server 3: %v", err)
	}
	for {
		select {
		case ev := <-events:
			if ev.State.Kind == HostStateReconnecting {
				t.Fatalf("unexpected reconnect after exhausting MaxAttempts: %+v", ev.State)
			}
			if ev.State.Kind == HostStateFailed {
				return
			}
		case <-ctx.Done():
			t.Fatal("timed out waiting for HostStateFailed on 3rd drop")
		}
	}
}

func waitForReconnectingAndConnected(t *testing.T, ctx context.Context, events <-chan HostEvent, wantAttempt uint32) {
	t.Helper()
	sawReconnecting := false
	for {
		select {
		case ev := <-events:
			if ev.State.Kind == HostStateReconnecting {
				if ev.State.Attempt != wantAttempt {
					t.Fatalf("reconnect attempt = %d, want %d", ev.State.Attempt, wantAttempt)
				}
				sawReconnecting = true
			}
			if sawReconnecting && ev.State.Kind == HostStateConnected {
				return
			}
			if ev.State.Kind == HostStateFailed {
				t.Fatalf("unexpected HostStateFailed before attempt %d completed: %v", wantAttempt, ev.State.Err)
			}
		case <-ctx.Done():
			t.Fatalf("timed out waiting for reconnect attempt %d to connect", wantAttempt)
		}
	}
}

func TestOpenHostCapturesNotificationsSentDuringInitialize(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()

	multi := NewMultiHostClient()
	defer multi.Shutdown(context.Background())

	subs := multi.Subscriptions()
	const removedSession ahptypes.URI = "ahp-session://early-notification"

	cfg := NewHostConfig("early-event-host", "Early Event Host", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		clientSide, serverSide := newFakePair()
		go func() {
			msg, err := serverSide.Recv(ctx)
			if err != nil {
				return
			}
			parsed, err := msg.IntoParsed()
			if err != nil || parsed.Request == nil || parsed.Request.Method != "initialize" {
				return
			}
			// Push a notification on the initially subscribed root channel
			// before sending the initialize response.
			notifParams, _ := json.Marshal(ahptypes.SessionRemovedParams{
				Channel: ahptypes.RootResourceURI,
				Session: removedSession,
			})
			notif, _ := ahp.EncodeMessage(ahptypes.JsonRpcMessage{
				Notification: &ahptypes.JsonRpcNotification{
					JsonRpc: ahptypes.JsonRpcV2,
					Method:  "root/sessionRemoved",
					Params:  notifParams,
				},
			})
			_ = serverSide.Send(ctx, notif)

			result, _ := json.Marshal(ahptypes.InitializeResult{
				ProtocolVersion: ahptypes.ProtocolVersion,
			})
			resp, _ := ahp.EncodeMessage(ahptypes.JsonRpcMessage{
				SuccessResponse: &ahptypes.JsonRpcSuccessResponse{
					JsonRpc: ahptypes.JsonRpcV2,
					ID:      parsed.Request.ID,
					Result:  result,
				},
			})
			_ = serverSide.Send(ctx, resp)
		}()
		return clientSide, nil
	})

	if _, err := multi.AddHost(ctx, cfg); err != nil {
		t.Fatalf("AddHost: %v", err)
	}

	select {
	case ev := <-subs:
		if ev.HostID != cfg.ID {
			t.Fatalf("HostID = %q, want %q", ev.HostID, cfg.ID)
		}
		if ev.Channel != ahptypes.RootResourceURI {
			t.Fatalf("Channel = %q, want %q", ev.Channel, ahptypes.RootResourceURI)
		}
		removed, ok := ev.Event.(ahp.SubscriptionEventSessionRemoved)
		if !ok {
			t.Fatalf("event type = %T, want ahp.SubscriptionEventSessionRemoved", ev.Event)
		}
		if removed.Params.Session != removedSession {
			t.Fatalf("Session = %q, want %q", removed.Params.Session, removedSession)
		}
	case <-ctx.Done():
		t.Fatal("timed out waiting for notification emitted during initialize")
	}
}

func TestClientHandleReturnsErrHostNotConnectedAfterRemoveAndShutdown(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()

	multi := NewMultiHostClient()
	defer multi.Shutdown(context.Background())

	newCfg := func(id HostID) HostConfig {
		return NewHostConfig(id, string(id), func(_ context.Context, _ HostID) (ahp.Transport, error) {
			clientSide, serverSide := newFakePair()
			go runFakeServer(t, serverSide)
			return clientSide, nil
		})
	}

	if _, err := multi.AddHost(ctx, newCfg("host-remove")); err != nil {
		t.Fatalf("AddHost host-remove: %v", err)
	}
	if _, err := multi.AddHost(ctx, newCfg("host-shutdown")); err != nil {
		t.Fatalf("AddHost host-shutdown: %v", err)
	}

	removeHandle, err := multi.ClientHandle("host-remove")
	if err != nil {
		t.Fatalf("ClientHandle host-remove: %v", err)
	}
	shutdownHandle, err := multi.ClientHandle("host-shutdown")
	if err != nil {
		t.Fatalf("ClientHandle host-shutdown: %v", err)
	}

	if err := multi.RemoveHost(ctx, "host-remove"); err != nil {
		t.Fatalf("RemoveHost: %v", err)
	}
	if _, err := removeHandle.Client(); !errors.Is(err, ErrHostNotConnected) {
		t.Fatalf("removeHandle.Client() after RemoveHost = %v, want ErrHostNotConnected", err)
	}

	if err := multi.Shutdown(ctx); err != nil {
		t.Fatalf("Shutdown: %v", err)
	}
	if _, err := shutdownHandle.Client(); !errors.Is(err, ErrHostNotConnected) {
		t.Fatalf("shutdownHandle.Client() after Shutdown = %v, want ErrHostNotConnected", err)
	}
}

func TestClientHandleReturnsErrHostNotConnectedBetweenReconnectAttempts(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()

	multi := NewMultiHostClient()
	defer multi.Shutdown(context.Background())

	servers := make(chan *fakeTransport, 2)
	cfg := NewHostConfig("drop-host", "Drop Host", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		clientSide, serverSide := newFakePair()
		go runFakeServer(t, serverSide)
		servers <- serverSide
		return clientSide, nil
	})
	cfg.ReconnectPolicy = ReconnectPolicy{
		MaxAttempts:       1,
		InitialBackoff:    5 * time.Second,
		MaxBackoff:        5 * time.Second,
		BackoffMultiplier: 1,
		ResetOnSuccess:    true,
	}

	events := multi.Events()
	if _, err := multi.AddHost(ctx, cfg); err != nil {
		t.Fatalf("AddHost: %v", err)
	}
	handle, err := multi.ClientHandle(cfg.ID)
	if err != nil {
		t.Fatalf("ClientHandle: %v", err)
	}

	if err := (<-servers).Close(ctx); err != nil {
		t.Fatalf("close server: %v", err)
	}

	for {
		select {
		case ev := <-events:
			if ev.State.Kind == HostStateReconnecting {
				if _, err := handle.Client(); !errors.Is(err, ErrHostNotConnected) {
					t.Fatalf("handle.Client() while reconnecting = %v, want ErrHostNotConnected", err)
				}
				return
			}
		case <-ctx.Done():
			t.Fatal("timed out waiting for HostStateReconnecting")
		}
	}
}

func TestAddHostRejectsAfterShutdown(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()

	multi := NewMultiHostClient()
	if err := multi.Shutdown(ctx); err != nil {
		t.Fatalf("Shutdown: %v", err)
	}

	var opens atomic.Int32
	cfg := NewHostConfig("late-host", "Late Host", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		opens.Add(1)
		clientSide, serverSide := newFakePair()
		go runFakeServer(t, serverSide)
		return clientSide, nil
	})

	if _, err := multi.AddHost(ctx, cfg); !errors.Is(err, context.Canceled) {
		t.Fatalf("AddHost after Shutdown = %v, want context.Canceled", err)
	}
	if got := opens.Load(); got != 0 {
		t.Fatalf("transport opened %d times after Shutdown, want 0", got)
	}
}

type blockingClientIDStore struct {
	mu      sync.Mutex
	entered chan struct{}
	release chan struct{}
	data    map[HostID]string
}

func (s *blockingClientIDStore) Load(host HostID) (string, error) {
	s.entered <- struct{}{}
	<-s.release
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.data[host], nil
}

func (s *blockingClientIDStore) Store(host HostID, clientID string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.data[host] = clientID
	return nil
}

func TestAddHostRejectsConcurrentDuplicateID(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()

	store := &blockingClientIDStore{
		entered: make(chan struct{}, 2),
		release: make(chan struct{}),
		data:    make(map[HostID]string),
	}
	multi := NewMultiHostClient().WithClientIDStore(store)
	defer multi.Shutdown(context.Background())

	var opens atomic.Int32
	cfg := NewHostConfig("dup-host", "Dup Host", func(_ context.Context, _ HostID) (ahp.Transport, error) {
		opens.Add(1)
		clientSide, serverSide := newFakePair()
		go runFakeServer(t, serverSide)
		return clientSide, nil
	})

	errs := make(chan error, 2)
	for range 2 {
		go func() {
			_, err := multi.AddHost(ctx, cfg)
			errs <- err
		}()
	}

	<-store.entered
	<-store.entered
	close(store.release)

	err1 := <-errs
	err2 := <-errs
	if (err1 == nil && errors.Is(err2, ErrDuplicateHost)) || (err2 == nil && errors.Is(err1, ErrDuplicateHost)) {
		if got := opens.Load(); got != 1 {
			t.Fatalf("transport opened %d times for duplicate concurrent AddHost, want 1", got)
		}
		return
	}
	t.Fatalf("concurrent AddHost errors = (%v, %v), want one nil and one ErrDuplicateHost", err1, err2)
}
