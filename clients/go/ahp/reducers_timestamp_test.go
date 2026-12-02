package ahp

import (
	"math"
	"testing"

	"github.com/microsoft/agent-host-protocol/clients/go/ahptypes"
)

func makeActiveChatState(startedAt string) *ahptypes.ChatState {
	return &ahptypes.ChatState{
		Status:     ahptypes.SessionStatusInProgress,
		ModifiedAt: "2026-01-01T00:00:00.000Z",
		ActiveTurn: &ahptypes.ActiveTurn{
			Id:        "turn-1",
			StartedAt: startedAt,
		},
	}
}

func TestApplyActionToChat_TurnCompleteRejectsInvalidTimestampWithoutMutatingState(t *testing.T) {
	state := makeActiveChatState("not-a-timestamp")
	action := ahptypes.StateAction{
		Value: &ahptypes.ChatTurnCompleteAction{
			Type:     ahptypes.ActionTypeChatTurnComplete,
			TurnId:   "turn-1",
			Duration: 250,
		},
	}

	outcome := ApplyActionToChat(state, action)
	if outcome != ReduceOutcomeNoOp {
		t.Fatalf("expected ReduceOutcomeNoOp, got %v", outcome)
	}
	if state.ActiveTurn == nil || state.ActiveTurn.Id != "turn-1" {
		t.Fatalf("expected ActiveTurn to remain intact, got %+v", state.ActiveTurn)
	}
	if len(state.Turns) != 0 {
		t.Fatalf("expected no materialized turns, got %d", len(state.Turns))
	}
	if state.ModifiedAt != "2026-01-01T00:00:00.000Z" {
		t.Fatalf("expected ModifiedAt unchanged, got %q", state.ModifiedAt)
	}
	if state.Status != ahptypes.SessionStatusInProgress {
		t.Fatalf("expected Status unchanged, got %v", state.Status)
	}
}

func TestApplyActionToChat_TurnCompleteRejectsDurationOverflowWithoutMutatingState(t *testing.T) {
	state := makeActiveChatState("2026-01-01T00:00:00.000Z")
	action := ahptypes.StateAction{
		Value: &ahptypes.ChatTurnCompleteAction{
			Type:     ahptypes.ActionTypeChatTurnComplete,
			TurnId:   "turn-1",
			Duration: math.MaxInt64,
		},
	}

	outcome := ApplyActionToChat(state, action)
	if outcome != ReduceOutcomeNoOp {
		t.Fatalf("expected ReduceOutcomeNoOp, got %v", outcome)
	}
	if state.ActiveTurn == nil || state.ActiveTurn.Id != "turn-1" {
		t.Fatalf("expected ActiveTurn to remain intact, got %+v", state.ActiveTurn)
	}
	if len(state.Turns) != 0 {
		t.Fatalf("expected no materialized turns, got %d", len(state.Turns))
	}
	if state.ModifiedAt != "2026-01-01T00:00:00.000Z" {
		t.Fatalf("expected ModifiedAt unchanged, got %q", state.ModifiedAt)
	}
}

func TestApplyActionToChat_TurnCancelledRejectsInvalidTimestampWithoutMutatingState(t *testing.T) {
	state := makeActiveChatState("bad-ts")
	action := ahptypes.StateAction{
		Value: &ahptypes.ChatTurnCancelledAction{
			Type:     ahptypes.ActionTypeChatTurnCancelled,
			TurnId:   "turn-1",
			Duration: 100,
		},
	}

	outcome := ApplyActionToChat(state, action)
	if outcome != ReduceOutcomeNoOp {
		t.Fatalf("expected ReduceOutcomeNoOp, got %v", outcome)
	}
	if state.ActiveTurn == nil || len(state.Turns) != 0 {
		t.Fatalf("expected state unchanged, got active=%+v turns=%d", state.ActiveTurn, len(state.Turns))
	}
}

func TestApplyActionToChat_TurnCompleteValidTimestampStillApplies(t *testing.T) {
	state := makeActiveChatState("2026-01-01T00:00:00.000Z")
	action := ahptypes.StateAction{
		Value: &ahptypes.ChatTurnCompleteAction{
			Type:     ahptypes.ActionTypeChatTurnComplete,
			TurnId:   "turn-1",
			Duration: 1500,
		},
	}

	outcome := ApplyActionToChat(state, action)
	if outcome != ReduceOutcomeApplied {
		t.Fatalf("expected ReduceOutcomeApplied, got %v", outcome)
	}
	if state.ActiveTurn != nil {
		t.Fatalf("expected ActiveTurn cleared, got %+v", state.ActiveTurn)
	}
	if len(state.Turns) != 1 {
		t.Fatalf("expected 1 turn, got %d", len(state.Turns))
	}
	if state.ModifiedAt != "2026-01-01T00:00:01.500Z" {
		t.Fatalf("expected ModifiedAt 2026-01-01T00:00:01.500Z, got %q", state.ModifiedAt)
	}
}
