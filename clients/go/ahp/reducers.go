package ahp

import (
	"encoding/json"
	"time"

	"github.com/microsoft/agent-host-protocol/clients/go/ahptypes"
)

// ─── ReduceOutcome ─────────────────────────────────────────────────────

// ReduceOutcome reports what happened when a reducer was asked to
// apply an action.
type ReduceOutcome int

const (
	// ReduceOutcomeApplied indicates the action was applied and the
	// state was mutated.
	ReduceOutcomeApplied ReduceOutcome = iota
	// ReduceOutcomeNoOp indicates the action was recognized but had no
	// effect against this state (e.g. an unknown turn id).
	ReduceOutcomeNoOp
	// ReduceOutcomeOutOfScope indicates the action targets a different
	// scope (e.g. a session action passed to the root reducer).
	ReduceOutcomeOutOfScope
)

func addMillisecondsToTimestamp(timestamp string, duration int64) string {
	start, err := time.Parse(time.RFC3339Nano, timestamp)
	if err != nil {
		panic("invalid ISO 8601 timestamp: " + timestamp)
	}
	delta := time.Duration(duration) * time.Millisecond
	if int64(delta/time.Millisecond) != duration {
		panic("timestamp duration overflows time.Duration")
	}
	return start.Add(delta).UTC().Format("2006-01-02T15:04:05.000Z")
}

// ─── Status helpers ────────────────────────────────────────────────────

// statusActivityMask covers the mutually-exclusive activity bits
// (bits 0–4) of [ahptypes.SessionStatus].
const statusActivityMask ahptypes.SessionStatus = (1 << 5) - 1

func withStatusFlag(status, flag ahptypes.SessionStatus, set bool) ahptypes.SessionStatus {
	if set {
		return status | flag
	}
	return status &^ flag
}

// awaitsUser reports whether an entry blocks on the *user*.
//
// SessionInputRequestKindToolClientExecution is work delegated to a client, not
// a prompt: the call has already cleared its confirmation gate and is simply
// running somewhere else. Counting it would report a session as awaiting the
// user for the entire duration of every client tool call.
func awaitsUser(request ahptypes.SessionInputRequest) bool {
	_, isClientExecution := request.Value.(*ahptypes.SessionToolClientExecutionRequest)
	return !isClientExecution
}

// withInputNeededStatus reflects the session-level input queue into the activity
// bits of status. A queue holding any user-blocking entry promotes the activity
// to InputNeeded; draining those entries clears the input-needed-specific bit.
// Because InputNeeded implies InProgress, an unblocked turn falls back to
// InProgress while an already-idle session stays idle. Orthogonal flags
// (IsRead / IsArchived) are preserved.
func withInputNeededStatus(status ahptypes.SessionStatus, inputNeeded []ahptypes.SessionInputRequest) ahptypes.SessionStatus {
	for _, request := range inputNeeded {
		if awaitsUser(request) {
			return (status &^ statusActivityMask) | ahptypes.SessionStatusInputNeeded
		}
	}
	return status &^ (ahptypes.SessionStatusInputNeeded &^ ahptypes.SessionStatusInProgress)
}

// ─── Tool-call helpers ─────────────────────────────────────────────────

// toolCallCommon carries the fields shared by every concrete
// [ahptypes.ToolCallState] variant.
type toolCallCommon struct {
	id          string
	name        string
	displayName string
	intention   *string
	toolInput   *ahptypes.ToolInput
	contributor *ahptypes.ToolCallContributor
	meta        ahptypes.JSONObject
}

func toolCallMeta(tc ahptypes.ToolCallState) toolCallCommon {
	switch v := tc.Value.(type) {
	case *ahptypes.ToolCallStreamingState:
		return toolCallCommon{v.ToolCallId, v.ToolName, v.DisplayName, v.Intention, nil, v.Contributor, v.Meta}
	case *ahptypes.ToolCallPendingConfirmationState:
		return toolCallCommon{v.ToolCallId, v.ToolName, v.DisplayName, v.Intention, v.ToolInput, v.Contributor, v.Meta}
	case *ahptypes.ToolCallRunningState:
		return toolCallCommon{v.ToolCallId, v.ToolName, v.DisplayName, v.Intention, v.ToolInput, v.Contributor, v.Meta}
	case *ahptypes.ToolCallAuthRequiredState:
		return toolCallCommon{v.ToolCallId, v.ToolName, v.DisplayName, v.Intention, v.ToolInput, v.Contributor, v.Meta}
	case *ahptypes.ToolCallPendingResultConfirmationState:
		return toolCallCommon{v.ToolCallId, v.ToolName, v.DisplayName, v.Intention, v.ToolInput, v.Contributor, v.Meta}
	case *ahptypes.ToolCallCompletedState:
		return toolCallCommon{v.ToolCallId, v.ToolName, v.DisplayName, v.Intention, v.ToolInput, v.Contributor, v.Meta}
	case *ahptypes.ToolCallCancelledState:
		return toolCallCommon{v.ToolCallId, v.ToolName, v.DisplayName, v.Intention, v.ToolInput, v.Contributor, v.Meta}
	}
	return toolCallCommon{}
}

// toolCallInvocationMessage pulls the invocation message from a non-terminal
// tool-call variant.
func toolCallInvocationMessage(tc ahptypes.ToolCallState) ahptypes.StringOrMarkdown {
	switch v := tc.Value.(type) {
	case *ahptypes.ToolCallStreamingState:
		var im ahptypes.StringOrMarkdown
		if v.InvocationMessage != nil {
			im = *v.InvocationMessage
		}
		return im
	case *ahptypes.ToolCallPendingConfirmationState:
		return v.InvocationMessage
	case *ahptypes.ToolCallRunningState:
		return v.InvocationMessage
	case *ahptypes.ToolCallAuthRequiredState:
		return v.InvocationMessage
	case *ahptypes.ToolCallPendingResultConfirmationState:
		return v.InvocationMessage
	}
	return ahptypes.StringOrMarkdown{}
}

func toolCallID(tc ahptypes.ToolCallState) string {
	return toolCallMeta(tc).id
}

// hasBlockingToolCall reports whether the active turn has any tool call blocked
// on confirmation or MCP authentication.
func hasBlockingToolCall(state *ahptypes.ChatState) bool {
	if state.ActiveTurn == nil {
		return false
	}
	for _, part := range state.ActiveTurn.ResponseParts {
		tc, ok := part.Value.(*ahptypes.ToolCallResponsePart)
		if !ok {
			continue
		}
		switch tc.ToolCall.Value.(type) {
		case *ahptypes.ToolCallPendingConfirmationState,
			*ahptypes.ToolCallAuthRequiredState,
			*ahptypes.ToolCallPendingResultConfirmationState:
			return true
		}
	}
	return false
}

func hasOpenInputRequest(state *ahptypes.ChatState) bool {
	if state.ActiveTurn == nil {
		return false
	}
	for _, part := range state.ActiveTurn.ResponseParts {
		input, ok := part.Value.(*ahptypes.InputRequestResponsePart)
		if ok && input.Response == nil {
			return true
		}
	}
	return false
}

func hasResumableError(turn *ahptypes.MaterializedTurn) bool {
	if len(turn.ResponseParts) == 0 {
		return false
	}
	part, ok := turn.ResponseParts[len(turn.ResponseParts)-1].Value.(*ahptypes.ErrorResponsePart)
	return ok && part.Resumable != nil && *part.Resumable
}

func summaryStatus(state *ahptypes.ChatState, terminal *ahptypes.SessionStatus) ahptypes.SessionStatus {
	var activity ahptypes.SessionStatus
	switch {
	case terminal != nil:
		activity = *terminal
	case hasOpenInputRequest(state) || hasBlockingToolCall(state):
		activity = ahptypes.SessionStatusInputNeeded
	case state.ActiveTurn != nil:
		activity = ahptypes.SessionStatusInProgress
	default:
		activity = ahptypes.SessionStatusIdle
	}
	return (state.Status &^ statusActivityMask) | activity
}

func refreshSummaryStatus(state *ahptypes.ChatState) {
	state.Status = summaryStatus(state, nil)
}

// ─── Active-turn helpers ───────────────────────────────────────────────

func endTurn(state *ahptypes.ChatState, turnID string, duration int64, turnState ahptypes.TurnState, terminalStatus *ahptypes.SessionStatus, errorPart *ahptypes.ErrorResponsePart) ReduceOutcome {
	if state.ActiveTurn == nil || state.ActiveTurn.Id != turnID {
		return ReduceOutcomeNoOp
	}
	active := state.ActiveTurn
	state.ActiveTurn = nil

	parts := make([]ahptypes.ResponsePart, 0, len(active.ResponseParts))
	for _, part := range active.ResponseParts {
		tc, ok := part.Value.(*ahptypes.ToolCallResponsePart)
		if !ok {
			parts = append(parts, part)
			continue
		}
		switch tc.ToolCall.Value.(type) {
		case *ahptypes.ToolCallCompletedState, *ahptypes.ToolCallCancelledState:
			parts = append(parts, part)
			continue
		}
		common := toolCallMeta(tc.ToolCall)
		invocation := toolCallInvocationMessage(tc.ToolCall)
		cancelled := &ahptypes.ToolCallCancelledState{
			Status:            ahptypes.ToolCallStatusCancelled,
			ToolCallId:        common.id,
			ToolName:          common.name,
			DisplayName:       common.displayName,
			Intention:         common.intention,
			ToolInput:         common.toolInput,
			Contributor:       common.contributor,
			Meta:              common.meta,
			InvocationMessage: invocation,
			Reason:            ahptypes.ToolCallCancellationReasonSkipped,
		}
		parts = append(parts, ahptypes.ResponsePart{Value: &ahptypes.ToolCallResponsePart{
			Kind:     ahptypes.ResponsePartKindToolCall,
			ToolCall: ahptypes.ToolCallState{Value: cancelled},
		}})
	}
	if errorPart != nil {
		parts = append(parts, ahptypes.ResponsePart{Value: errorPart})
	}

	// Defensive clamp: duration is producer-supplied and opaque to this
	// reducer, but a negative value would be nonsensical to display.
	if duration < 0 {
		duration = 0
	}
	startedAt := active.StartedAt
	turn := ahptypes.MaterializedTurn{
		Id:            active.Id,
		StartedAt:     &startedAt,
		Duration:      &duration,
		Message:       active.Message,
		ResponseParts: parts,
		Usage:         active.Usage,
		State:         turnState,
	}

	state.Turns = append(state.Turns, ahptypes.Turn{Value: &turn})
	state.ModifiedAt = addMillisecondsToTimestamp(active.StartedAt, duration)
	state.Status = summaryStatus(state, terminalStatus)
	return ReduceOutcomeApplied
}

func upsertInputRequest(state *ahptypes.ChatState, req ahptypes.ChatInputRequest) ReduceOutcome {
	if state.ActiveTurn == nil {
		return ReduceOutcomeNoOp
	}
	parts := state.ActiveTurn.ResponseParts
	for i := range parts {
		input, ok := parts[i].Value.(*ahptypes.InputRequestResponsePart)
		if ok && input.Response == nil && input.Request.Id == req.Id {
			if req.Answers == nil {
				req.Answers = input.Request.Answers
			}
			parts[i].Value = &ahptypes.InputRequestResponsePart{
				Kind:    ahptypes.ResponsePartKindInputRequest,
				Request: req,
			}
			state.ActiveTurn.ResponseParts = parts
			state.Status = summaryStatus(state, nil)
			state.Status = withStatusFlag(state.Status, ahptypes.SessionStatusIsRead, false)
			return ReduceOutcomeApplied
		}
	}
	state.ActiveTurn.ResponseParts = append(parts, ahptypes.ResponsePart{
		Value: &ahptypes.InputRequestResponsePart{
			Kind:    ahptypes.ResponsePartKindInputRequest,
			Request: req,
		},
	})
	state.Status = summaryStatus(state, nil)
	state.Status = withStatusFlag(state.Status, ahptypes.SessionStatusIsRead, false)
	return ReduceOutcomeApplied
}

// ─── Customization helpers ─────────────────────────────────────────────

func customizationID(c ahptypes.Customization) (string, bool) {
	switch v := c.Value.(type) {
	case *ahptypes.PluginCustomization:
		return v.Id, true
	case *ahptypes.DirectoryCustomization:
		return v.Id, true
	case *ahptypes.McpServerCustomization:
		return v.Id, true
	}
	return "", false
}

func sessionInputRequestID(r ahptypes.SessionInputRequest) (string, bool) {
	switch v := r.Value.(type) {
	case *ahptypes.SessionChatInputRequest:
		return v.Id, true
	case *ahptypes.SessionToolConfirmationRequest:
		return v.Id, true
	case *ahptypes.SessionToolClientExecutionRequest:
		return v.Id, true
	case *ahptypes.SessionToolAuthenticationRequest:
		return v.Id, true
	}
	return "", false
}

func backgroundWorkID(w ahptypes.BackgroundWork) (string, bool) {
	switch v := w.Value.(type) {
	case *ahptypes.BackgroundShellWork:
		return v.Id, true
	case *ahptypes.BackgroundSubagentWork:
		return v.Id, true
	case *ahptypes.BackgroundWorkUnknown:
		// Kinds from newer hosts still carry the common `id`, so they can be replaced and removed.
		var common struct {
			ID string `json:"id"`
		}
		if err := json.Unmarshal(v.Raw, &common); err == nil && common.ID != "" {
			return common.ID, true
		}
	}
	return "", false
}

func childCustomizationID(c ahptypes.ChildCustomization) (string, bool) {
	switch v := c.Value.(type) {
	case *ahptypes.AgentCustomization:
		return v.Id, true
	case *ahptypes.SkillCustomization:
		return v.Id, true
	case *ahptypes.PromptCustomization:
		return v.Id, true
	case *ahptypes.RuleCustomization:
		return v.Id, true
	case *ahptypes.HookCustomization:
		return v.Id, true
	case *ahptypes.McpServerCustomization:
		return v.Id, true
	}
	return "", false
}

func containerChildren(c *ahptypes.Customization) *[]ahptypes.ChildCustomization {
	switch v := c.Value.(type) {
	case *ahptypes.PluginCustomization:
		return &v.Children
	case *ahptypes.DirectoryCustomization:
		return &v.Children
	}
	return nil
}

func effectiveEnablement(enablement []ahptypes.CustomizationEnablement) bool {
	if len(enablement) == 0 {
		return true
	}
	switch decision := enablement[0].Value.(type) {
	case *ahptypes.CustomizationEnablementGlobal:
		return decision.Enabled
	case *ahptypes.CustomizationEnablementWorkspace:
		return decision.Enabled
	case *ahptypes.CustomizationEnablementSession:
		return decision.Enabled
	default:
		return true
	}
}

func applyContainerEnablement(c *ahptypes.Customization, enablement []ahptypes.CustomizationEnablement) {
	enabled := effectiveEnablement(enablement)
	provenance := append([]ahptypes.CustomizationEnablement(nil), enablement...)
	switch v := c.Value.(type) {
	case *ahptypes.PluginCustomization:
		v.Enablement = provenance
	case *ahptypes.DirectoryCustomization:
		v.Enabled = enabled
	case *ahptypes.McpServerCustomization:
		v.Enablement = provenance
	}
}

func applyChildEnablement(c *ahptypes.ChildCustomization, enablement []ahptypes.CustomizationEnablement) {
	enabled := effectiveEnablement(enablement)
	provenance := append([]ahptypes.CustomizationEnablement(nil), enablement...)
	switch v := c.Value.(type) {
	case *ahptypes.AgentCustomization:
		v.Enabled = &enabled
	case *ahptypes.SkillCustomization:
		v.Enabled = &enabled
	case *ahptypes.PromptCustomization:
		v.Enabled = &enabled
	case *ahptypes.RuleCustomization:
		v.Enabled = &enabled
	case *ahptypes.HookCustomization:
		v.Enabled = &enabled
	case *ahptypes.McpServerCustomization:
		v.Enablement = provenance
	}
}

func toggleMcpServerSkill(server *ahptypes.McpServerCustomization, id string, enablement []ahptypes.CustomizationEnablement) bool {
	for i := range server.Children {
		if server.Children[i].Id == id {
			enabled := effectiveEnablement(enablement)
			server.Children[i].Enabled = &enabled
			return true
		}
	}
	return false
}

func applyToggle(list []ahptypes.Customization, id string, enablement []ahptypes.CustomizationEnablement) bool {
	for i := range list {
		got, ok := customizationID(list[i])
		if ok && got == id {
			applyContainerEnablement(&list[i], enablement)
			return true
		}
	}
	for i := range list {
		if server, ok := list[i].Value.(*ahptypes.McpServerCustomization); ok {
			if toggleMcpServerSkill(server, id, enablement) {
				return true
			}
			continue
		}
		children := containerChildren(&list[i])
		if children == nil {
			continue
		}
		for j := range *children {
			got, ok := childCustomizationID((*children)[j])
			if ok && got == id {
				applyChildEnablement(&(*children)[j], enablement)
				return true
			}
		}
		for _, child := range *children {
			if server, ok := child.Value.(*ahptypes.McpServerCustomization); ok && toggleMcpServerSkill(server, id, enablement) {
				return true
			}
		}
	}
	return false
}

// ─── Active-turn mutation helpers ──────────────────────────────────────

func updateToolCall(state *ahptypes.ChatState, turnID, targetToolCallID string, updater func(ahptypes.ToolCallState) ahptypes.ToolCallState) ReduceOutcome {
	if state.ActiveTurn == nil || state.ActiveTurn.Id != turnID {
		return ReduceOutcomeNoOp
	}
	for i := range state.ActiveTurn.ResponseParts {
		tc, ok := state.ActiveTurn.ResponseParts[i].Value.(*ahptypes.ToolCallResponsePart)
		if !ok {
			continue
		}
		if toolCallID(tc.ToolCall) == targetToolCallID {
			tc.ToolCall = updater(tc.ToolCall)
			return ReduceOutcomeApplied
		}
	}
	return ReduceOutcomeNoOp
}

func updateResponsePart(state *ahptypes.ChatState, turnID, partID string, updater func(*ahptypes.ResponsePart)) ReduceOutcome {
	if state.ActiveTurn == nil || state.ActiveTurn.Id != turnID {
		return ReduceOutcomeNoOp
	}

	for i := range state.ActiveTurn.ResponseParts {
		part := &state.ActiveTurn.ResponseParts[i]
		var id string
		switch v := part.Value.(type) {
		case *ahptypes.ToolCallResponsePart:
			id = toolCallID(v.ToolCall)
		case *ahptypes.MarkdownResponsePart:
			id = v.Id
		case *ahptypes.ReasoningResponsePart:
			id = v.Id
		}
		if id != "" && id == partID {
			updater(part)
			return ReduceOutcomeApplied
		}
	}
	return ReduceOutcomeNoOp
}

// ─── Root Reducer ──────────────────────────────────────────────────────

// ApplyActionToRoot applies action to the [ahptypes.RootState] in
// place. Returns [ReduceOutcomeOutOfScope] for actions that target a
// different state tree.
func ApplyActionToRoot(state *ahptypes.RootState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.RootAgentsChangedAction:
		state.Agents = append([]ahptypes.AgentInfo(nil), a.Agents...)
		return ReduceOutcomeApplied
	case *ahptypes.RootActiveSessionsChangedAction:
		v := a.ActiveSessions
		state.ActiveSessions = &v
		return ReduceOutcomeApplied
	case *ahptypes.RootTerminalsChangedAction:
		state.Terminals = append([]ahptypes.TerminalInfo(nil), a.Terminals...)
		return ReduceOutcomeApplied
	case *ahptypes.RootConfigChangedAction:
		if state.Config == nil {
			return ReduceOutcomeNoOp
		}
		replace := a.Replace != nil && *a.Replace
		if replace {
			state.Config.Values = make(map[string]json.RawMessage, len(a.Config))
		} else if state.Config.Values == nil {
			state.Config.Values = make(map[string]json.RawMessage, len(a.Config))
		}
		for k, v := range a.Config {
			state.Config.Values[k] = v
		}
		return ReduceOutcomeApplied
	case *ahptypes.RootModelSourceRegisterRequestedAction:
		return ReduceOutcomeNoOp
	case *ahptypes.RootModelSourceSetAction:
		idx := modelSourceIndex(state.ModelSources, a.ModelSource.Id)
		if idx >= 0 {
			state.ModelSources[idx] = a.ModelSource
		} else {
			state.ModelSources = append(state.ModelSources, a.ModelSource)
		}
		return ReduceOutcomeApplied
	case *ahptypes.RootModelSourceRemovedAction:
		idx := modelSourceIndex(state.ModelSources, a.ModelSourceId)
		if idx < 0 {
			return ReduceOutcomeNoOp
		}
		state.ModelSources = append(state.ModelSources[:idx], state.ModelSources[idx+1:]...)
		return ReduceOutcomeApplied
	}
	return ReduceOutcomeOutOfScope
}

func modelSourceIndex(list []ahptypes.ModelSource, id string) int {
	for i := range list {
		if list[i].Id == id {
			return i
		}
	}
	return -1
}

// ─── Chat Reducer ──────────────────────────────────────────────────────

// ApplyActionToChat applies action to the [ahptypes.ChatState] in
// place. Returns [ReduceOutcomeOutOfScope] for actions that target a
// different state tree.
func ApplyActionToChat(state *ahptypes.ChatState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.ChatTurnStartedAction:
		return applyTurnStarted(state, a)
	case *ahptypes.ChatDeltaAction:
		return updateResponsePart(state, a.TurnId, a.PartId, func(p *ahptypes.ResponsePart) {
			if m, ok := p.Value.(*ahptypes.MarkdownResponsePart); ok {
				m.Content += a.Content
			}
		})
	case *ahptypes.ChatResponsePartAction:
		if state.ActiveTurn == nil || state.ActiveTurn.Id != a.TurnId {
			return ReduceOutcomeNoOp
		}
		if _, ok := a.Part.Value.(*ahptypes.ErrorResponsePart); ok {
			return ReduceOutcomeNoOp
		}
		state.ActiveTurn.ResponseParts = append(state.ActiveTurn.ResponseParts, a.Part)
		return ReduceOutcomeApplied
	case *ahptypes.ChatTurnCompleteAction:
		return endTurn(state, a.TurnId, a.Duration, ahptypes.TurnStateComplete, nil, nil)
	case *ahptypes.ChatTurnCancelledAction:
		return endTurn(state, a.TurnId, a.Duration, ahptypes.TurnStateCancelled, nil, nil)
	case *ahptypes.ChatErrorAction:
		errStatus := ahptypes.SessionStatusError
		return endTurn(state, a.TurnId, a.Duration, ahptypes.TurnStateError, &errStatus, &a.Part)
	case *ahptypes.ChatTurnResumeAction:
		if state.ActiveTurn != nil || len(state.Turns) == 0 {
			return ReduceOutcomeNoOp
		}
		turnIndex := len(state.Turns) - 1
		turn, ok := state.Turns[turnIndex].Materialized()
		if !ok || turn.Id != a.TurnId || turn.State != ahptypes.TurnStateError || !hasResumableError(turn) {
			return ReduceOutcomeNoOp
		}

		startedAt := state.ModifiedAt
		if turn.StartedAt != nil {
			startedAt = *turn.StartedAt
		}
		state.Turns = state.Turns[:turnIndex]
		state.ActiveTurn = &ahptypes.ActiveTurn{
			Id:            turn.Id,
			StartedAt:     startedAt,
			Message:       turn.Message,
			ResponseParts: turn.ResponseParts,
			Usage:         turn.Usage,
		}
		state.Status = withStatusFlag(summaryStatus(state, nil), ahptypes.SessionStatusIsRead, false)
		return ReduceOutcomeApplied
	case *ahptypes.ChatActivityChangedAction:
		state.Activity = a.Activity
		return ReduceOutcomeApplied
	case *ahptypes.ChatBackgroundWorkSetAction:
		id, ok := backgroundWorkID(a.Work)
		if !ok {
			return ReduceOutcomeNoOp
		}
		if state.BackgroundWork == nil {
			work := []ahptypes.BackgroundWork{}
			state.BackgroundWork = &work
		}
		work := *state.BackgroundWork
		for i := range work {
			if got, ok := backgroundWorkID(work[i]); ok && got == id {
				work[i] = a.Work
				return ReduceOutcomeApplied
			}
		}
		*state.BackgroundWork = append(work, a.Work)
		return ReduceOutcomeApplied
	case *ahptypes.ChatBackgroundWorkRemovedAction:
		if state.BackgroundWork == nil {
			return ReduceOutcomeNoOp
		}
		work := *state.BackgroundWork
		for i := range work {
			if got, ok := backgroundWorkID(work[i]); ok && got == a.Id {
				*state.BackgroundWork = append(work[:i], work[i+1:]...)
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.ChatMovableChangedAction:
		movable := a.Movable
		state.Movable = &movable
		return ReduceOutcomeApplied
	case *ahptypes.ChatChangesetsChangedAction:
		if a.Changesets == nil {
			state.Changesets = nil
		} else {
			state.Changesets = append([]ahptypes.Changeset(nil), a.Changesets...)
		}
		return ReduceOutcomeApplied
	case *ahptypes.ChatRepositoriesChangedAction:
		if a.Repositories == nil {
			state.Repositories = nil
		} else {
			state.Repositories = append([]ahptypes.Repository(nil), a.Repositories...)
		}
		return ReduceOutcomeApplied
	case *ahptypes.ChatCanvasesChangedAction:
		if a.Canvases == nil {
			state.Canvases = nil
		} else {
			state.Canvases = append([]ahptypes.CanvasReference(nil), a.Canvases...)
		}
		return ReduceOutcomeApplied
	case *ahptypes.ChatWorkingDirectorySetAction:
		for _, d := range state.WorkingDirectories {
			if d == a.Directory {
				return ReduceOutcomeNoOp
			}
		}
		state.WorkingDirectories = append(state.WorkingDirectories, a.Directory)
		return ReduceOutcomeApplied
	case *ahptypes.ChatWorkingDirectoryRemovedAction:
		for i := range state.WorkingDirectories {
			if state.WorkingDirectories[i] == a.Directory {
				state.WorkingDirectories = append(state.WorkingDirectories[:i], state.WorkingDirectories[i+1:]...)
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.ChatToolCallStartAction:
		if state.ActiveTurn == nil || state.ActiveTurn.Id != a.TurnId {
			return ReduceOutcomeNoOp
		}
		state.ActiveTurn.ResponseParts = append(state.ActiveTurn.ResponseParts, ahptypes.ResponsePart{Value: &ahptypes.ToolCallResponsePart{
			Kind: ahptypes.ResponsePartKindToolCall,
			ToolCall: ahptypes.ToolCallState{Value: &ahptypes.ToolCallStreamingState{
				Status:      ahptypes.ToolCallStatusStreaming,
				ToolCallId:  a.ToolCallId,
				ToolName:    a.ToolName,
				DisplayName: a.DisplayName,
				Intention:   a.Intention,
				Contributor: a.Contributor,
				Meta:        a.Meta,
			}},
		}})
		return ReduceOutcomeApplied
	case *ahptypes.ChatToolCallDeltaAction:
		return applyToolCallDelta(state, a)
	case *ahptypes.ChatToolCallReadyAction:
		res := applyToolCallReady(state, a)
		if res == ReduceOutcomeApplied {
			refreshSummaryStatus(state)
		}
		return res
	case *ahptypes.ChatToolCallConfirmedAction:
		res := applyToolCallConfirmed(state, a)
		if res == ReduceOutcomeApplied {
			refreshSummaryStatus(state)
		}
		return res
	case *ahptypes.ChatToolCallCompleteAction:
		res := applyToolCallComplete(state, a)
		if res == ReduceOutcomeApplied {
			refreshSummaryStatus(state)
		}
		return res
	case *ahptypes.ChatToolCallResultConfirmedAction:
		res := applyToolCallResultConfirmed(state, a)
		if res == ReduceOutcomeApplied {
			refreshSummaryStatus(state)
		}
		return res
	case *ahptypes.ChatToolCallContentChangedAction:
		return updateToolCall(state, a.TurnId, a.ToolCallId, func(tc ahptypes.ToolCallState) ahptypes.ToolCallState {
			if r, ok := tc.Value.(*ahptypes.ToolCallRunningState); ok {
				if a.Meta != nil {
					r.Meta = a.Meta
				}
				r.Content = append([]ahptypes.ToolResultContent(nil), a.Content...)
			}
			return tc
		})
	case *ahptypes.ChatToolCallAuthRequiredAction:
		res := applyToolCallAuthRequired(state, a)
		if res == ReduceOutcomeApplied {
			refreshSummaryStatus(state)
		}
		return res
	case *ahptypes.ChatToolCallAuthResolvedAction:
		res := applyToolCallAuthResolved(state, a)
		if res == ReduceOutcomeApplied {
			refreshSummaryStatus(state)
		}
		return res
	case *ahptypes.ChatUsageAction:
		if state.ActiveTurn == nil || state.ActiveTurn.Id != a.TurnId {
			return ReduceOutcomeNoOp
		}
		usage := a.Usage
		state.ActiveTurn.Usage = &usage
		return ReduceOutcomeApplied
	case *ahptypes.ChatReasoningAction:
		return updateResponsePart(state, a.TurnId, a.PartId, func(p *ahptypes.ResponsePart) {
			if r, ok := p.Value.(*ahptypes.ReasoningResponsePart); ok {
				r.Content += a.Content
				if a.StartedAt != nil {
					r.StartedAt = a.StartedAt
				}
				if a.Duration != nil {
					r.Duration = a.Duration
				}
			}
		})
	case *ahptypes.ChatTruncatedAction:
		return applyTruncated(state, a.TurnId)
	case *ahptypes.ChatTurnsLoadedAction:
		existingIds := make(map[string]struct{}, len(state.Turns))
		for _, turn := range state.Turns {
			existingIds[turn.TurnId()] = struct{}{}
		}
		olderTurns := make([]ahptypes.Turn, 0, len(a.Turns)+len(state.Turns))
		for _, turn := range a.Turns {
			if _, ok := existingIds[turn.TurnId()]; !ok {
				olderTurns = append(olderTurns, turn)
			}
		}
		state.Turns = append(olderTurns, state.Turns...)
		state.TurnsNextCursor = a.TurnsNextCursor
		return ReduceOutcomeApplied
	case *ahptypes.ChatTurnsMaterializedAction:
		return applyTurnsMaterialized(state, a.Turns)
	case *ahptypes.ChatInputRequestedAction:
		return upsertInputRequest(state, a.Request)
	case *ahptypes.ChatInputAnswerChangedAction:
		return applyInputAnswerChanged(state, a)
	case *ahptypes.ChatInputCompletedAction:
		if state.ActiveTurn == nil {
			return ReduceOutcomeNoOp
		}
		for i := range state.ActiveTurn.ResponseParts {
			input, ok := state.ActiveTurn.ResponseParts[i].Value.(*ahptypes.InputRequestResponsePart)
			if !ok || input.Response != nil || input.Request.Id != a.RequestId {
				continue
			}
			finalAnswers := map[string]ahptypes.ChatInputAnswer{}
			for k, v := range input.Request.Answers {
				finalAnswers[k] = v
			}
			for k, v := range a.Answers {
				finalAnswers[k] = v
			}
			request := input.Request
			if len(finalAnswers) == 0 {
				request.Answers = nil
			} else {
				request.Answers = finalAnswers
			}
			response := a.Response
			state.ActiveTurn.ResponseParts[i].Value = &ahptypes.InputRequestResponsePart{
				Kind:     ahptypes.ResponsePartKindInputRequest,
				Request:  request,
				Response: &response,
			}
			refreshSummaryStatus(state)
			return ReduceOutcomeApplied
		}
		return ReduceOutcomeNoOp
	case *ahptypes.ChatPendingMessageSetAction:
		kind := a.Kind
		entry := ahptypes.PendingMessage{Id: a.Id, Kind: &kind, Message: a.Message}
		if a.Kind == ahptypes.PendingMessageKindSteering {
			state.SteeringMessage = &entry
		} else if state.SteeringMessage != nil && state.SteeringMessage.Id == a.Id {
			state.SteeringMessage = nil
		}
		list := state.QueuedMessages
		for i := range list {
			if list[i].Id == entry.Id {
				list[i] = entry
				return ReduceOutcomeApplied
			}
		}
		state.QueuedMessages = append(list, entry)
		return ReduceOutcomeApplied
	case *ahptypes.ChatPendingMessageRemovedAction:
		outcome := ReduceOutcomeNoOp
		if a.Kind == ahptypes.PendingMessageKindSteering && state.SteeringMessage != nil && state.SteeringMessage.Id == a.Id {
			state.SteeringMessage = nil
			outcome = ReduceOutcomeApplied
		}
		for i, message := range state.QueuedMessages {
			kind := ahptypes.PendingMessageKindQueued
			if message.Kind != nil {
				kind = *message.Kind
			}
			if message.Id == a.Id && kind == a.Kind {
				list := state.QueuedMessages
				list = append(list[:i], list[i+1:]...)
				if len(list) == 0 {
					list = nil
				}
				state.QueuedMessages = list
				return ReduceOutcomeApplied
			}
		}
		return outcome
	case *ahptypes.ChatQueuedMessagesReorderedAction:
		if state.QueuedMessages == nil {
			return ReduceOutcomeNoOp
		}
		byID := make(map[string]ahptypes.PendingMessage, len(state.QueuedMessages))
		for _, m := range state.QueuedMessages {
			byID[m.Id] = m
		}
		reordered := make([]ahptypes.PendingMessage, 0, len(byID))
		seen := make(map[string]struct{}, len(byID))
		for _, id := range a.Order {
			if msg, ok := byID[id]; ok {
				if _, dup := seen[id]; !dup {
					seen[id] = struct{}{}
					reordered = append(reordered, msg)
				}
			}
		}
		// Append messages absent from `order`, preserving their original
		// relative order in state.QueuedMessages (mirrors the canonical
		// TypeScript reducer in types/channels-session/reducer.ts).
		for _, m := range state.QueuedMessages {
			if _, in := seen[m.Id]; !in {
				reordered = append(reordered, m)
			}
		}
		state.QueuedMessages = reordered
		return ReduceOutcomeApplied
	case *ahptypes.ChatDraftChangedAction:
		state.Draft = a.Draft
		return ReduceOutcomeApplied
	case *ahptypes.ChatIsReadChangedAction:
		state.Status = withStatusFlag(state.Status, ahptypes.SessionStatusIsRead, a.IsRead)
		return ReduceOutcomeApplied
	case *ahptypes.ChatIsArchivedChangedAction:
		state.Status = withStatusFlag(state.Status, ahptypes.SessionStatusIsArchived, a.IsArchived)
		return ReduceOutcomeApplied
	case *ahptypes.ChatConfigChangedAction:
		if state.Config == nil {
			state.Config = &ahptypes.ChatConfigState{}
		}
		if (a.Replace != nil && *a.Replace) || state.Config.Values == nil {
			state.Config.Values = make(map[string]json.RawMessage, len(a.Config))
		}
		for k, v := range a.Config {
			state.Config.Values[k] = v
		}
		return ReduceOutcomeApplied
	case *ahptypes.ChatMovedAction:
		state.Provider = a.Provider
		if state.Config != nil {
			state.Config.Schema = a.Schema
		} else if a.Schema != nil {
			state.Config = &ahptypes.ChatConfigState{Schema: a.Schema, Values: map[string]json.RawMessage{}}
		}
		return ReduceOutcomeApplied
	}
	return ReduceOutcomeOutOfScope
}

func mergeChatSummaryPartial(summary *ahptypes.ChatSummary, changes ahptypes.PartialChatSummary) {
	if changes.Title != nil {
		summary.Title = *changes.Title
	}
	if changes.Status != nil {
		summary.Status = *changes.Status
	}
	if changes.Activity != nil {
		summary.Activity = changes.Activity
	}
	if changes.ModifiedAt != nil {
		summary.ModifiedAt = *changes.ModifiedAt
	}
	if changes.Changes != nil {
		summary.Changes = changes.Changes
	}
	if changes.Origin != nil {
		summary.Origin = changes.Origin
	}
	if changes.WorkingDirectories != nil {
		summary.WorkingDirectories = changes.WorkingDirectories
	}
}

// ─── Session Reducer ───────────────────────────────────────────────────

// ApplyActionToSession applies action to the [ahptypes.SessionState]
// in place. Returns [ReduceOutcomeOutOfScope] for actions that target
// a different state tree.
func ApplyActionToSession(state *ahptypes.SessionState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.SessionReadyAction:
		state.Lifecycle = ahptypes.SessionLifecycleReady
		return ReduceOutcomeApplied
	case *ahptypes.SessionCreationFailedAction:
		state.Lifecycle = ahptypes.SessionLifecycleFailed
		errCopy := a.Error
		state.CreationError = &errCopy
		return ReduceOutcomeApplied
	case *ahptypes.SessionChatAddedAction:
		for i := range state.Chats {
			if state.Chats[i].Resource == a.Summary.Resource {
				state.Chats[i] = a.Summary
				return ReduceOutcomeApplied
			}
		}
		state.Chats = append(state.Chats, a.Summary)
		return ReduceOutcomeApplied
	case *ahptypes.SessionChatRemovedAction:
		for i := range state.Chats {
			if state.Chats[i].Resource == a.Chat {
				state.Chats = append(state.Chats[:i], state.Chats[i+1:]...)
				if state.DefaultChat != nil && *state.DefaultChat == a.Chat {
					state.DefaultChat = nil
				}
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.SessionChatUpdatedAction:
		for i := range state.Chats {
			if state.Chats[i].Resource == a.Chat {
				mergeChatSummaryPartial(&state.Chats[i], a.Changes)
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.SessionChatsReorderedAction:
		if len(a.Chats) != len(state.Chats) {
			return ReduceOutcomeNoOp
		}
		unchanged := true
		for i, resource := range a.Chats {
			if state.Chats[i].Resource != resource {
				unchanged = false
				break
			}
		}
		if unchanged {
			return ReduceOutcomeNoOp
		}
		summaries := make(map[ahptypes.URI]ahptypes.ChatSummary, len(state.Chats))
		for _, summary := range state.Chats {
			summaries[summary.Resource] = summary
		}
		seen := make(map[ahptypes.URI]struct{}, len(a.Chats))
		reordered := make([]ahptypes.ChatSummary, 0, len(a.Chats))
		for _, resource := range a.Chats {
			if _, duplicate := seen[resource]; duplicate {
				return ReduceOutcomeNoOp
			}
			summary, ok := summaries[resource]
			if !ok {
				return ReduceOutcomeNoOp
			}
			seen[resource] = struct{}{}
			reordered = append(reordered, summary)
		}
		state.Chats = reordered
		return ReduceOutcomeApplied
	case *ahptypes.SessionDefaultChatChangedAction:
		state.DefaultChat = a.DefaultChat
		return ReduceOutcomeApplied
	case *ahptypes.SessionTitleChangedAction:
		state.Title = a.Title
		return ReduceOutcomeApplied
	case *ahptypes.SessionIsReadChangedAction:
		state.Status = withStatusFlag(state.Status, ahptypes.SessionStatusIsRead, a.IsRead)
		return ReduceOutcomeApplied
	case *ahptypes.SessionIsArchivedChangedAction:
		state.Status = withStatusFlag(state.Status, ahptypes.SessionStatusIsArchived, a.IsArchived)
		return ReduceOutcomeApplied
	case *ahptypes.SessionActivityChangedAction:
		state.Activity = a.Activity
		return ReduceOutcomeApplied
	case *ahptypes.SessionChangesetsChangedAction:
		if a.Changesets == nil {
			state.Changesets = nil
		} else {
			state.Changesets = append([]ahptypes.Changeset(nil), a.Changesets...)
		}
		return ReduceOutcomeApplied
	case *ahptypes.SessionRepositoriesChangedAction:
		if a.Repositories == nil {
			state.Repositories = nil
		} else {
			state.Repositories = append([]ahptypes.Repository(nil), a.Repositories...)
		}
		return ReduceOutcomeApplied
	case *ahptypes.SessionConfigChangedAction:
		if state.Config == nil {
			return ReduceOutcomeNoOp
		}
		replace := a.Replace != nil && *a.Replace
		if replace {
			state.Config.Values = make(map[string]json.RawMessage, len(a.Config))
		} else if state.Config.Values == nil {
			state.Config.Values = make(map[string]json.RawMessage, len(a.Config))
		}
		for k, v := range a.Config {
			state.Config.Values[k] = v
		}
		return ReduceOutcomeApplied
	case *ahptypes.SessionMetaChangedAction:
		state.Meta = a.Meta
		return ReduceOutcomeApplied
	case *ahptypes.SessionServerToolsChangedAction:
		state.ServerTools = append([]ahptypes.ToolDefinition(nil), a.Tools...)
		return ReduceOutcomeApplied
	case *ahptypes.SessionActiveClientSetAction:
		for i := range state.ActiveClients {
			if state.ActiveClients[i].ClientId == a.ActiveClient.ClientId {
				state.ActiveClients[i] = a.ActiveClient
				return ReduceOutcomeApplied
			}
		}
		state.ActiveClients = append(state.ActiveClients, a.ActiveClient)
		return ReduceOutcomeApplied
	case *ahptypes.SessionActiveClientRemovedAction:
		for i := range state.ActiveClients {
			if state.ActiveClients[i].ClientId == a.ClientId {
				state.ActiveClients = append(state.ActiveClients[:i], state.ActiveClients[i+1:]...)
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.SessionWorkingDirectorySetAction:
		for _, d := range state.WorkingDirectories {
			if d == a.Directory {
				return ReduceOutcomeNoOp
			}
		}
		state.WorkingDirectories = append(state.WorkingDirectories, a.Directory)
		return ReduceOutcomeApplied
	case *ahptypes.SessionWorkingDirectoryRemovedAction:
		for i := range state.WorkingDirectories {
			if state.WorkingDirectories[i] == a.Directory {
				state.WorkingDirectories = append(state.WorkingDirectories[:i], state.WorkingDirectories[i+1:]...)
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.SessionWorkingDirectoryReplacedAction:
		idx := -1
		for i, directory := range state.WorkingDirectories {
			if directory == a.Directory {
				idx = i
				break
			}
		}
		if idx < 0 {
			return ReduceOutcomeNoOp
		}
		for i := 0; i < idx; i++ {
			if state.WorkingDirectories[i] == a.Replacement {
				state.WorkingDirectories = append(state.WorkingDirectories[:idx], state.WorkingDirectories[idx+1:]...)
				return ReduceOutcomeApplied
			}
		}
		updated := make([]ahptypes.URI, 0, len(state.WorkingDirectories))
		for i, directory := range state.WorkingDirectories {
			if i == idx {
				updated = append(updated, a.Replacement)
			} else if directory != a.Replacement {
				updated = append(updated, directory)
			}
		}
		state.WorkingDirectories = updated
		return ReduceOutcomeApplied
	case *ahptypes.SessionInputNeededSetAction:
		id, ok := sessionInputRequestID(a.Request)
		if !ok {
			return ReduceOutcomeNoOp
		}
		for i := range state.InputNeeded {
			if got, ok := sessionInputRequestID(state.InputNeeded[i]); ok && got == id {
				state.InputNeeded[i] = a.Request
				state.Status = withInputNeededStatus(state.Status, state.InputNeeded)
				return ReduceOutcomeApplied
			}
		}
		state.InputNeeded = append(state.InputNeeded, a.Request)
		state.Status = withInputNeededStatus(state.Status, state.InputNeeded)
		return ReduceOutcomeApplied
	case *ahptypes.SessionInputNeededRemovedAction:
		for i := range state.InputNeeded {
			if got, ok := sessionInputRequestID(state.InputNeeded[i]); ok && got == a.Id {
				state.InputNeeded = append(state.InputNeeded[:i], state.InputNeeded[i+1:]...)
				if len(state.InputNeeded) == 0 {
					state.InputNeeded = nil
				}
				state.Status = withInputNeededStatus(state.Status, state.InputNeeded)
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.SessionCustomizationsChangedAction:
		state.Customizations = append([]ahptypes.Customization(nil), a.Customizations...)
		return ReduceOutcomeApplied
	case *ahptypes.SessionCustomizationToggledAction:
		if state.Customizations == nil {
			return ReduceOutcomeNoOp
		}
		if applyToggle(state.Customizations, a.Id, a.Enablement) {
			return ReduceOutcomeApplied
		}
		return ReduceOutcomeNoOp
	case *ahptypes.SessionCustomizationUpdatedAction:
		actionID, ok := customizationID(a.Customization)
		if !ok {
			return ReduceOutcomeNoOp
		}
		list := state.Customizations
		idx := -1
		for i := range list {
			if got, ok := customizationID(list[i]); ok && got == actionID {
				idx = i
				break
			}
		}
		if idx >= 0 {
			list[idx] = a.Customization
		} else {
			list = append(list, a.Customization)
		}
		state.Customizations = list
		return ReduceOutcomeApplied
	case *ahptypes.SessionCustomizationRemovedAction:
		if state.Customizations == nil {
			return ReduceOutcomeNoOp
		}
		list := state.Customizations
		for i := range list {
			if got, ok := customizationID(list[i]); ok && got == a.Id {
				state.Customizations = append(list[:i], list[i+1:]...)
				return ReduceOutcomeApplied
			}
		}
		for i := range list {
			children := containerChildren(&list[i])
			if children == nil {
				continue
			}
			for j := range *children {
				if got, ok := childCustomizationID((*children)[j]); ok && got == a.Id {
					*children = append((*children)[:j], (*children)[j+1:]...)
					return ReduceOutcomeApplied
				}
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.SessionMcpServerStateChangedAction:
		return updateMcpServerCustomizationState(state, a.Id, a.State, a.Channel)
	case *ahptypes.SessionMcpServerStartRequestedAction:
		return updateMcpServerCustomizationState(state, a.Id, ahptypes.McpServerState{Value: &ahptypes.McpServerStartingState{
			Kind: ahptypes.McpServerStatusStarting,
		}}, nil)
	case *ahptypes.SessionMcpServerBackgroundRequestedAction:
		mcp := findMcpServerCustomization(state, a.Id)
		if mcp == nil {
			return ReduceOutcomeNoOp
		}
		starting, ok := mcp.State.Value.(*ahptypes.McpServerStartingState)
		if !ok || starting.Blocking == nil || !*starting.Blocking {
			return ReduceOutcomeNoOp
		}
		blocking := false
		next := *starting
		next.Blocking = &blocking
		mcp.State = ahptypes.McpServerState{Value: &next}
		return ReduceOutcomeApplied
	case *ahptypes.SessionMcpServerStopRequestedAction:
		return updateMcpServerCustomizationState(state, a.Id, ahptypes.McpServerState{Value: &ahptypes.McpServerStoppedState{
			Kind: ahptypes.McpServerStatusStopped,
		}}, nil)
	}
	return ReduceOutcomeOutOfScope
}

func applyTurnStarted(state *ahptypes.ChatState, a *ahptypes.ChatTurnStartedAction) ReduceOutcome {
	state.ActiveTurn = &ahptypes.ActiveTurn{
		Id:            a.TurnId,
		StartedAt:     a.StartedAt,
		Message:       a.Message,
		ResponseParts: []ahptypes.ResponsePart{},
	}
	state.Status = summaryStatus(state, nil)
	state.ModifiedAt = a.StartedAt
	state.Status = withStatusFlag(state.Status, ahptypes.SessionStatusIsRead, false)

	if a.QueuedMessageId != nil {
		qmid := *a.QueuedMessageId
		if state.SteeringMessage != nil && state.SteeringMessage.Id == qmid {
			state.SteeringMessage = nil
		}
		if state.QueuedMessages != nil {
			next := state.QueuedMessages[:0]
			for _, m := range state.QueuedMessages {
				if m.Id == qmid {
					continue
				}
				next = append(next, m)
			}
			if len(next) == 0 {
				state.QueuedMessages = nil
			} else {
				state.QueuedMessages = next
			}
		}
	}
	return ReduceOutcomeApplied
}

func applyToolCallDelta(state *ahptypes.ChatState, a *ahptypes.ChatToolCallDeltaAction) ReduceOutcome {
	return updateToolCall(state, a.TurnId, a.ToolCallId, func(tc ahptypes.ToolCallState) ahptypes.ToolCallState {
		s, ok := tc.Value.(*ahptypes.ToolCallStreamingState)
		if !ok {
			return tc
		}
		if a.Meta != nil {
			s.Meta = a.Meta
		}
		if a.Content != nil {
			partial := ""
			if s.PartialInput != nil {
				partial = *s.PartialInput
			}
			partial += *a.Content
			s.PartialInput = &partial
		}
		if a.InvocationMessage != nil {
			invocationMessage := *a.InvocationMessage
			s.InvocationMessage = &invocationMessage
		}
		return tc
	})
}

func refineToolCallContributor(current, next *ahptypes.ToolCallContributor) *ahptypes.ToolCallContributor {
	if next == nil {
		return current
	}
	if current != nil {
		if currentClient, ok := current.Value.(*ahptypes.ToolCallClientContributor); ok {
			if nextClient, ok := next.Value.(*ahptypes.ToolCallClientContributor); ok && nextClient.ClientId == currentClient.ClientId {
				return next
			}
			return current
		}
	}
	if _, ok := next.Value.(*ahptypes.ToolCallClientContributor); ok {
		return current
	}
	return next
}

func applyToolCallReady(state *ahptypes.ChatState, a *ahptypes.ChatToolCallReadyAction) ReduceOutcome {
	return updateToolCall(state, a.TurnId, a.ToolCallId, func(tc ahptypes.ToolCallState) ahptypes.ToolCallState {
		common := toolCallMeta(tc)
		if a.Intention != nil {
			common.intention = a.Intention
		}
		if a.ToolInput != nil {
			common.toolInput = a.ToolInput
		}
		common.contributor = refineToolCallContributor(common.contributor, a.Contributor)
		if a.Meta != nil {
			common.meta = a.Meta
		}
		var pending *ahptypes.ToolCallPendingConfirmationState
		if value, ok := tc.Value.(*ahptypes.ToolCallPendingConfirmationState); ok {
			pending = value
		}
		switch tc.Value.(type) {
		case *ahptypes.ToolCallStreamingState,
			*ahptypes.ToolCallRunningState,
			*ahptypes.ToolCallPendingConfirmationState:
			if a.Confirmed != nil {
				return ahptypes.ToolCallState{Value: &ahptypes.ToolCallRunningState{
					Status:            ahptypes.ToolCallStatusRunning,
					ToolCallId:        common.id,
					ToolName:          common.name,
					DisplayName:       common.displayName,
					Intention:         common.intention,
					ToolInput:         common.toolInput,
					Contributor:       common.contributor,
					Meta:              common.meta,
					InvocationMessage: a.InvocationMessage,
					Confirmed:         *a.Confirmed,
				}}
			}
			next := &ahptypes.ToolCallPendingConfirmationState{
				Status:            ahptypes.ToolCallStatusPendingConfirmation,
				ToolCallId:        common.id,
				ToolName:          common.name,
				DisplayName:       common.displayName,
				Intention:         common.intention,
				ToolInput:         common.toolInput,
				Contributor:       common.contributor,
				Meta:              common.meta,
				InvocationMessage: a.InvocationMessage,
				ConfirmationTitle: a.ConfirmationTitle,
				RiskAssessment:    a.RiskAssessment,
				Edits:             a.Edits,
				Editable:          a.Editable,
				Options:           a.Options,
			}
			if pending != nil {
				if next.ConfirmationTitle == nil {
					next.ConfirmationTitle = pending.ConfirmationTitle
				}
				if next.RiskAssessment == nil {
					next.RiskAssessment = pending.RiskAssessment
				}
				if next.Edits == nil {
					next.Edits = pending.Edits
				}
				if next.Editable == nil {
					next.Editable = pending.Editable
				}
				if next.Options == nil {
					next.Options = pending.Options
				}
			}
			return ahptypes.ToolCallState{Value: next}
		}
		return tc
	})
}

func resolveSelectedOption(options []ahptypes.ConfirmationOption, id *string) *ahptypes.ConfirmationOption {
	if id == nil {
		return nil
	}
	for i := range options {
		if options[i].Id == *id {
			opt := options[i]
			return &opt
		}
	}
	return nil
}

func applyToolCallConfirmed(state *ahptypes.ChatState, a *ahptypes.ChatToolCallConfirmedAction) ReduceOutcome {
	return updateToolCall(state, a.TurnId, a.ToolCallId, func(tc ahptypes.ToolCallState) ahptypes.ToolCallState {
		s, ok := tc.Value.(*ahptypes.ToolCallPendingConfirmationState)
		if !ok {
			return tc
		}
		selected := resolveSelectedOption(s.Options, a.SelectedOptionId)
		if a.Approved {
			toolInput := s.ToolInput
			if a.EditedToolInput != nil && toolInput != nil && toolInput.Inline != nil {
				inline := *a.EditedToolInput
				toolInput = &ahptypes.ToolInput{Inline: &inline}
			}
			meta := s.Meta
			if a.Meta != nil {
				meta = a.Meta
			}
			confirmed := ahptypes.ToolCallConfirmationReasonNotNeeded
			if a.Confirmed != nil {
				confirmed = *a.Confirmed
			}
			return ahptypes.ToolCallState{Value: &ahptypes.ToolCallRunningState{
				Status:            ahptypes.ToolCallStatusRunning,
				ToolCallId:        s.ToolCallId,
				ToolName:          s.ToolName,
				DisplayName:       s.DisplayName,
				Intention:         s.Intention,
				ToolInput:         toolInput,
				Contributor:       s.Contributor,
				Meta:              meta,
				InvocationMessage: s.InvocationMessage,
				Confirmed:         confirmed,
				SelectedOption:    selected,
			}}
		}
		reason := ahptypes.ToolCallCancellationReasonDenied
		if a.Reason != nil {
			reason = *a.Reason
		}
		meta := s.Meta
		if a.Meta != nil {
			meta = a.Meta
		}
		return ahptypes.ToolCallState{Value: &ahptypes.ToolCallCancelledState{
			Status:            ahptypes.ToolCallStatusCancelled,
			ToolCallId:        s.ToolCallId,
			ToolName:          s.ToolName,
			DisplayName:       s.DisplayName,
			Intention:         s.Intention,
			ToolInput:         s.ToolInput,
			Contributor:       s.Contributor,
			Meta:              meta,
			InvocationMessage: s.InvocationMessage,
			Reason:            reason,
			ReasonMessage:     a.ReasonMessage,
			UserSuggestion:    a.UserSuggestion,
			SelectedOption:    selected,
		}}
	})
}

func applyToolCallComplete(state *ahptypes.ChatState, a *ahptypes.ChatToolCallCompleteAction) ReduceOutcome {
	return updateToolCall(state, a.TurnId, a.ToolCallId, func(tc ahptypes.ToolCallState) ahptypes.ToolCallState {
		common := toolCallMeta(tc)
		if a.Meta != nil {
			common.meta = a.Meta
		}
		var (
			invocation       ahptypes.StringOrMarkdown
			toolInput        *ahptypes.ToolInput
			confirmed        = ahptypes.ToolCallConfirmationReasonNotNeeded
			selectedOption   *ahptypes.ConfirmationOption
			preAuthContent   []ahptypes.ToolResultContent
			fromAuthRequired bool
		)
		switch v := tc.Value.(type) {
		case *ahptypes.ToolCallRunningState:
			invocation = v.InvocationMessage
			toolInput = v.ToolInput
			confirmed = v.Confirmed
			selectedOption = v.SelectedOption
		case *ahptypes.ToolCallPendingConfirmationState:
			invocation = v.InvocationMessage
			toolInput = v.ToolInput
		case *ahptypes.ToolCallAuthRequiredState:
			// A client MAY cancel an auth-required MCP tool call by dispatching a
			// failed completion instead of authenticating. A successful completion
			// is invalid from auth-required — execution never resumed after the
			// challenge — and is ignored, leaving the call in auth-required. Any
			// partial content produced before the call paused for auth is
			// preserved unless the dispatched result supplies its own content.
			if a.Result.Success {
				return tc
			}
			invocation = v.InvocationMessage
			toolInput = v.ToolInput
			confirmed = v.Confirmed
			selectedOption = v.SelectedOption
			preAuthContent = v.Content
			fromAuthRequired = true
		default:
			return tc
		}
		content := a.Result.Content
		if content == nil {
			content = preAuthContent
		}
		// Cancelling from auth-required always completes terminally: the
		// pending auth challenge isn't a "pending result" the client can
		// review, so requiresResultConfirmation is ignored for this path —
		// it must never enter pending-result-confirmation.
		requiresResultConfirmation := a.RequiresResultConfirmation != nil && *a.RequiresResultConfirmation && !fromAuthRequired
		if requiresResultConfirmation {
			return ahptypes.ToolCallState{Value: &ahptypes.ToolCallPendingResultConfirmationState{
				Status:            ahptypes.ToolCallStatusPendingResultConfirmation,
				ToolCallId:        common.id,
				ToolName:          common.name,
				DisplayName:       common.displayName,
				Intention:         common.intention,
				ToolInput:         toolInput,
				Contributor:       common.contributor,
				Meta:              common.meta,
				InvocationMessage: invocation,
				Success:           a.Result.Success,
				PastTenseMessage:  a.Result.PastTenseMessage,
				Content:           append([]ahptypes.ToolResultContent(nil), content...),
				StructuredContent: a.Result.StructuredContent,
				ResultMetadata:    a.Result.ResultMetadata,
				Error:             a.Result.Error,
				Confirmed:         confirmed,
				SelectedOption:    selectedOption,
			}}
		}
		return ahptypes.ToolCallState{Value: &ahptypes.ToolCallCompletedState{
			Status:            ahptypes.ToolCallStatusCompleted,
			ToolCallId:        common.id,
			ToolName:          common.name,
			DisplayName:       common.displayName,
			Intention:         common.intention,
			ToolInput:         toolInput,
			Contributor:       common.contributor,
			Meta:              common.meta,
			InvocationMessage: invocation,
			Success:           a.Result.Success,
			PastTenseMessage:  a.Result.PastTenseMessage,
			Content:           append([]ahptypes.ToolResultContent(nil), content...),
			StructuredContent: a.Result.StructuredContent,
			ResultMetadata:    a.Result.ResultMetadata,
			Error:             a.Result.Error,
			Confirmed:         confirmed,
			SelectedOption:    selectedOption,
		}}
	})
}

func applyToolCallResultConfirmed(state *ahptypes.ChatState, a *ahptypes.ChatToolCallResultConfirmedAction) ReduceOutcome {
	return updateToolCall(state, a.TurnId, a.ToolCallId, func(tc ahptypes.ToolCallState) ahptypes.ToolCallState {
		s, ok := tc.Value.(*ahptypes.ToolCallPendingResultConfirmationState)
		if !ok {
			return tc
		}
		if a.Approved {
			meta := s.Meta
			if a.Meta != nil {
				meta = a.Meta
			}
			return ahptypes.ToolCallState{Value: &ahptypes.ToolCallCompletedState{
				Status:            ahptypes.ToolCallStatusCompleted,
				ToolCallId:        s.ToolCallId,
				ToolName:          s.ToolName,
				DisplayName:       s.DisplayName,
				Intention:         s.Intention,
				ToolInput:         s.ToolInput,
				Contributor:       s.Contributor,
				Meta:              meta,
				InvocationMessage: s.InvocationMessage,
				Success:           s.Success,
				PastTenseMessage:  s.PastTenseMessage,
				Content:           s.Content,
				StructuredContent: s.StructuredContent,
				ResultMetadata:    s.ResultMetadata,
				Error:             s.Error,
				Confirmed:         s.Confirmed,
				SelectedOption:    s.SelectedOption,
			}}
		}
		meta := s.Meta
		if a.Meta != nil {
			meta = a.Meta
		}
		return ahptypes.ToolCallState{Value: &ahptypes.ToolCallCancelledState{
			Status:            ahptypes.ToolCallStatusCancelled,
			ToolCallId:        s.ToolCallId,
			ToolName:          s.ToolName,
			DisplayName:       s.DisplayName,
			Intention:         s.Intention,
			ToolInput:         s.ToolInput,
			Contributor:       s.Contributor,
			Meta:              meta,
			InvocationMessage: s.InvocationMessage,
			Reason:            ahptypes.ToolCallCancellationReasonResultDenied,
			SelectedOption:    s.SelectedOption,
		}}
	})
}

func applyToolCallAuthRequired(state *ahptypes.ChatState, a *ahptypes.ChatToolCallAuthRequiredAction) ReduceOutcome {
	return updateToolCall(state, a.TurnId, a.ToolCallId, func(tc ahptypes.ToolCallState) ahptypes.ToolCallState {
		s, ok := tc.Value.(*ahptypes.ToolCallRunningState)
		if !ok {
			return tc
		}
		if s.Contributor == nil {
			return tc
		}
		if _, ok := s.Contributor.Value.(*ahptypes.ToolCallMcpContributor); !ok {
			return tc
		}
		meta := s.Meta
		if a.Meta != nil {
			meta = a.Meta
		}
		return ahptypes.ToolCallState{Value: &ahptypes.ToolCallAuthRequiredState{
			Status:            ahptypes.ToolCallStatusAuthRequired,
			ToolCallId:        s.ToolCallId,
			ToolName:          s.ToolName,
			DisplayName:       s.DisplayName,
			Intention:         s.Intention,
			ToolInput:         s.ToolInput,
			Contributor:       s.Contributor,
			Meta:              meta,
			InvocationMessage: s.InvocationMessage,
			Confirmed:         s.Confirmed,
			SelectedOption:    s.SelectedOption,
			Auth:              a.Auth,
			Content:           append([]ahptypes.ToolResultContent(nil), s.Content...),
		}}
	})
}

func applyToolCallAuthResolved(state *ahptypes.ChatState, a *ahptypes.ChatToolCallAuthResolvedAction) ReduceOutcome {
	return updateToolCall(state, a.TurnId, a.ToolCallId, func(tc ahptypes.ToolCallState) ahptypes.ToolCallState {
		s, ok := tc.Value.(*ahptypes.ToolCallAuthRequiredState)
		if !ok {
			return tc
		}
		meta := s.Meta
		if a.Meta != nil {
			meta = a.Meta
		}
		return ahptypes.ToolCallState{Value: &ahptypes.ToolCallRunningState{
			Status:            ahptypes.ToolCallStatusRunning,
			ToolCallId:        s.ToolCallId,
			ToolName:          s.ToolName,
			DisplayName:       s.DisplayName,
			Intention:         s.Intention,
			ToolInput:         s.ToolInput,
			Contributor:       s.Contributor,
			Meta:              meta,
			InvocationMessage: s.InvocationMessage,
			Confirmed:         s.Confirmed,
			SelectedOption:    s.SelectedOption,
			Content:           append([]ahptypes.ToolResultContent(nil), s.Content...),
		}}
	})
}

func updateMcpServerCustomizationState(state *ahptypes.SessionState, id string, nextState ahptypes.McpServerState, channel *ahptypes.URI) ReduceOutcome {
	mcp := findMcpServerCustomization(state, id)
	if mcp == nil {
		return ReduceOutcomeNoOp
	}
	mcp.State = nextState
	mcp.Channel = channel
	return ReduceOutcomeApplied
}

// findMcpServerCustomization locates the McpServerCustomization with the given
// id, searching the top-level list first and then every container's children.
// Returns nil when no entry matches or the id targets a non-MCP customization.
func findMcpServerCustomization(state *ahptypes.SessionState, id string) *ahptypes.McpServerCustomization {
	list := state.Customizations
	for i := range list {
		got, ok := customizationID(list[i])
		if !ok || got != id {
			continue
		}
		mcp, _ := list[i].Value.(*ahptypes.McpServerCustomization)
		return mcp
	}
	for i := range list {
		children := containerChildren(&list[i])
		if children == nil {
			continue
		}
		for j := range *children {
			got, ok := childCustomizationID((*children)[j])
			if !ok || got != id {
				continue
			}
			mcp, _ := (*children)[j].Value.(*ahptypes.McpServerCustomization)
			return mcp
		}
	}
	return nil
}

func applyTruncated(state *ahptypes.ChatState, turnID *string) ReduceOutcome {
	if turnID == nil {
		state.Turns = []ahptypes.Turn{}
		state.TurnsNextCursor = nil
	} else {
		idx := -1
		for i := range state.Turns {
			if state.Turns[i].TurnId() == *turnID {
				idx = i
				break
			}
		}
		if idx < 0 {
			return ReduceOutcomeNoOp
		}
		state.Turns = state.Turns[:idx+1]
	}
	state.ActiveTurn = nil
	state.Status = summaryStatus(state, nil)
	return ReduceOutcomeApplied
}

// applyTurnsMaterialized replaces deferred turns in place with the full
// turns carrying the same id. Ids that are unknown or already name a full
// turn are ignored.
func applyTurnsMaterialized(state *ahptypes.ChatState, turns []ahptypes.MaterializedTurn) ReduceOutcome {
	materialized := make(map[string]ahptypes.MaterializedTurn, len(turns))
	for _, turn := range turns {
		materialized[turn.Id] = turn
	}
	changed := false
	for i := range state.Turns {
		deferred, ok := state.Turns[i].Deferred()
		if !ok {
			continue
		}
		replacement, ok := materialized[deferred.Id]
		if !ok {
			continue
		}
		state.Turns[i] = ahptypes.Turn{Value: &replacement}
		changed = true
	}
	if !changed {
		return ReduceOutcomeNoOp
	}
	return ReduceOutcomeApplied
}

func applyInputAnswerChanged(state *ahptypes.ChatState, a *ahptypes.ChatInputAnswerChangedAction) ReduceOutcome {
	if state.ActiveTurn == nil {
		return ReduceOutcomeNoOp
	}
	for i := range state.ActiveTurn.ResponseParts {
		input, ok := state.ActiveTurn.ResponseParts[i].Value.(*ahptypes.InputRequestResponsePart)
		if !ok || input.Response != nil || input.Request.Id != a.RequestId {
			continue
		}
		req := &input.Request
		if req.Answers == nil {
			req.Answers = make(map[string]ahptypes.ChatInputAnswer)
		}
		if a.Answer == nil {
			delete(req.Answers, a.QuestionId)
		} else {
			req.Answers[a.QuestionId] = *a.Answer
		}
		if len(req.Answers) == 0 {
			req.Answers = nil
		}
		return ReduceOutcomeApplied
	}
	return ReduceOutcomeNoOp
}

// ApplyActionToCanvas replaces the live canvas state or returns OutOfScope.
func ApplyActionToCanvas(state *ahptypes.CanvasState, action ahptypes.StateAction) ReduceOutcome {
	a, ok := action.Value.(*ahptypes.CanvasStateChangedAction)
	if !ok {
		return ReduceOutcomeOutOfScope
	}
	*state = a.Canvas
	return ReduceOutcomeApplied
}

// ─── Terminal Reducer ──────────────────────────────────────────────────

// ApplyActionToTerminal applies action to the [ahptypes.TerminalState]
// in place. Returns [ReduceOutcomeOutOfScope] for actions that target a
// different state tree.
func ApplyActionToTerminal(state *ahptypes.TerminalState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.TerminalDataAction:
		appendTerminalData(state, a.Data)
		return ReduceOutcomeApplied
	case *ahptypes.TerminalInputAction:
		return ReduceOutcomeNoOp
	case *ahptypes.TerminalResizedAction:
		cols := a.Cols
		rows := a.Rows
		state.Cols = &cols
		state.Rows = &rows
		return ReduceOutcomeApplied
	case *ahptypes.TerminalClaimedAction:
		state.Claim = a.Claim
		return ReduceOutcomeApplied
	case *ahptypes.TerminalTitleChangedAction:
		state.Title = a.Title
		return ReduceOutcomeApplied
	case *ahptypes.TerminalCwdChangedAction:
		cwd := a.Cwd
		state.Cwd = &cwd
		return ReduceOutcomeApplied
	case *ahptypes.TerminalExitedAction:
		state.Lifecycle = ahptypes.TerminalLifecycleState{Value: &ahptypes.TerminalExitedLifecycleState{
			Status:   ahptypes.TerminalLifecycleStatusExited,
			ExitCode: a.ExitCode,
		}}
		return ReduceOutcomeApplied
	case *ahptypes.TerminalClearedAction:
		state.Content = []ahptypes.TerminalContentPart{}
		return ReduceOutcomeApplied
	case *ahptypes.TerminalCommandDetectionAvailableAction:
		t := true
		state.SupportsCommandDetection = &t
		return ReduceOutcomeApplied
	case *ahptypes.TerminalCommandExecutedAction:
		state.Content = append(state.Content, ahptypes.TerminalContentPart{Value: &ahptypes.TerminalCommandPart{
			Type:        "command",
			CommandId:   a.CommandId,
			CommandLine: a.CommandLine,
			Timestamp:   a.Timestamp,
			IsComplete:  false,
		}})
		t := true
		state.SupportsCommandDetection = &t
		return ReduceOutcomeApplied
	case *ahptypes.TerminalCommandFinishedAction:
		for i := range state.Content {
			c, ok := state.Content[i].Value.(*ahptypes.TerminalCommandPart)
			if !ok {
				continue
			}
			if c.CommandId == a.CommandId {
				c.IsComplete = true
				c.ExitCode = a.ExitCode
				c.DurationMs = a.DurationMs
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	}
	return ReduceOutcomeOutOfScope
}

func appendTerminalData(state *ahptypes.TerminalState, data string) {
	n := len(state.Content)
	if n > 0 {
		switch tail := state.Content[n-1].Value.(type) {
		case *ahptypes.TerminalCommandPart:
			if !tail.IsComplete {
				tail.Output += data
				return
			}
		case *ahptypes.TerminalUnclassifiedPart:
			tail.Value += data
			return
		}
	}
	state.Content = append(state.Content, ahptypes.TerminalContentPart{Value: &ahptypes.TerminalUnclassifiedPart{
		Type:  "unclassified",
		Value: data,
	}})
}

// ─── Changeset Reducer ─────────────────────────────────────────────────

// ApplyActionToChangeset applies action to the [ahptypes.ChangesetState]
// in place. Returns [ReduceOutcomeOutOfScope] for actions that target a
// different state tree.
func ApplyActionToChangeset(state *ahptypes.ChangesetState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.ChangesetStatusChangedAction:
		state.Status = a.Status
		if a.Status == ahptypes.ChangesetStatusError {
			state.Error = a.Error
		} else {
			state.Error = nil
		}
		return ReduceOutcomeApplied

	case *ahptypes.ChangesetFileSetAction:
		for i := range state.Files {
			if state.Files[i].Id == a.File.Id {
				state.Files[i] = a.File
				return ReduceOutcomeApplied
			}
		}
		state.Files = append(state.Files, a.File)
		return ReduceOutcomeApplied

	case *ahptypes.ChangesetFileRemovedAction:
		for i := range state.Files {
			if state.Files[i].Id == a.FileId {
				state.Files = append(state.Files[:i], state.Files[i+1:]...)
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp

	case *ahptypes.ChangesetFilesReviewChangedAction:
		ids := make(map[string]struct{}, len(a.Files))
		for _, id := range a.Files {
			ids[id] = struct{}{}
		}
		changed := false
		for i := range state.Files {
			if _, ok := ids[state.Files[i].Id]; !ok {
				continue
			}
			if state.Files[i].Reviewed != nil && *state.Files[i].Reviewed == a.Reviewed {
				continue
			}
			reviewed := a.Reviewed
			state.Files[i].Reviewed = &reviewed
			changed = true
		}
		if !changed {
			return ReduceOutcomeNoOp
		}
		return ReduceOutcomeApplied

	case *ahptypes.ChangesetContentChangedAction:
		state.Files = a.Files
		if a.Operations != nil {
			state.Operations = a.Operations
		}
		return ReduceOutcomeApplied

	case *ahptypes.ChangesetOperationsChangedAction:
		state.Operations = a.Operations
		return ReduceOutcomeApplied

	case *ahptypes.ChangesetOperationStatusChangedAction:
		for i := range state.Operations {
			if state.Operations[i].Id == a.OperationId {
				state.Operations[i].Status = a.Status
				if a.Status == ahptypes.ChangesetOperationStatusError {
					state.Operations[i].Error = a.Error
				} else {
					state.Operations[i].Error = nil
				}
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp

	case *ahptypes.ChangesetClearedAction:
		if len(state.Files) == 0 {
			return ReduceOutcomeNoOp
		}
		state.Files = []ahptypes.ChangesetFile{}
		return ReduceOutcomeApplied
	}
	return ReduceOutcomeOutOfScope
}

// ─── Annotations Reducer ──────────────────────────────────────────────

// ApplyActionToAnnotations applies action to the [ahptypes.AnnotationsState]
// in place. Returns [ReduceOutcomeOutOfScope] for actions that target a
// different state tree.
func ApplyActionToAnnotations(state *ahptypes.AnnotationsState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.AnnotationsSetAction:
		for i := range state.Annotations {
			if state.Annotations[i].Id == a.Annotation.Id {
				state.Annotations[i] = a.Annotation
				return ReduceOutcomeApplied
			}
		}
		state.Annotations = append(state.Annotations, a.Annotation)
		return ReduceOutcomeApplied

	case *ahptypes.AnnotationsUpdatedAction:
		for i := range state.Annotations {
			if state.Annotations[i].Id == a.AnnotationId {
				if a.Origin != nil {
					state.Annotations[i].Origin = *a.Origin
				}
				if a.Resource != nil {
					state.Annotations[i].Resource = *a.Resource
				}
				if a.Range != nil {
					state.Annotations[i].Range = a.Range
				}
				if a.Resolved != nil {
					state.Annotations[i].Resolved = *a.Resolved
				}
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp

	case *ahptypes.AnnotationsRemovedAction:
		for i := range state.Annotations {
			if state.Annotations[i].Id == a.AnnotationId {
				state.Annotations = append(state.Annotations[:i], state.Annotations[i+1:]...)
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp

	case *ahptypes.AnnotationsEntrySetAction:
		for i := range state.Annotations {
			if state.Annotations[i].Id != a.AnnotationId {
				continue
			}
			entries := state.Annotations[i].Entries
			for j := range entries {
				if entries[j].Id == a.Entry.Id {
					state.Annotations[i].Entries[j] = a.Entry
					return ReduceOutcomeApplied
				}
			}
			state.Annotations[i].Entries = append(state.Annotations[i].Entries, a.Entry)
			return ReduceOutcomeApplied
		}
		return ReduceOutcomeNoOp

	case *ahptypes.AnnotationsEntryRemovedAction:
		for i := range state.Annotations {
			if state.Annotations[i].Id != a.AnnotationId {
				continue
			}
			entries := state.Annotations[i].Entries
			for j := range entries {
				if entries[j].Id == a.EntryId {
					state.Annotations[i].Entries = append(entries[:j], entries[j+1:]...)
					return ReduceOutcomeApplied
				}
			}
			return ReduceOutcomeNoOp
		}
		return ReduceOutcomeNoOp
	}
	return ReduceOutcomeOutOfScope
}

// ─── Resource-Watch Reducer ────────────────────────────────────────────

// ApplyActionToResourceWatch applies action to the
// [ahptypes.ResourceWatchState] in place. The state captures only the
// watch descriptor set at subscription time; change events delivered
// via [ahptypes.ResourceWatchChangedAction] are pass-through and leave
// the state unchanged. Returns [ReduceOutcomeOutOfScope] for actions
// that target a different state tree.
func ApplyActionToResourceWatch(state *ahptypes.ResourceWatchState, action ahptypes.StateAction) ReduceOutcome {
	switch action.Value.(type) {
	case *ahptypes.ResourceWatchChangedAction:
		return ReduceOutcomeNoOp
	}
	return ReduceOutcomeOutOfScope
}

// ─── Search Reducer ────────────────────────────────────────────────────

// ApplyActionToSearch applies action to the [ahptypes.SearchState] in
// place. Returns [ReduceOutcomeOutOfScope] for actions that target a
// different state tree.
func ApplyActionToSearch(state *ahptypes.SearchState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.SearchQueryChangedAction:
		state.Query = a.Query
		state.Lifecycle = ahptypes.SearchLifecycleState{Value: &ahptypes.SearchPendingLifecycleState{Status: ahptypes.SearchLifecycleStatusPending}}
		return ReduceOutcomeApplied
	case *ahptypes.SearchResultsChangedAction:
		if a.Replace == nil || !*a.Replace {
			if len(a.Results) == 0 {
				return ReduceOutcomeNoOp
			}
			state.Results = append(state.Results, a.Results...)
			return ReduceOutcomeApplied
		}
		state.Results = append([]ahptypes.SearchResult{}, a.Results...)
		if _, pending := state.Lifecycle.Value.(*ahptypes.SearchPendingLifecycleState); pending {
			state.Lifecycle = ahptypes.SearchLifecycleState{Value: &ahptypes.SearchRunningLifecycleState{Status: ahptypes.SearchLifecycleStatusRunning}}
		}
		return ReduceOutcomeApplied
	case *ahptypes.SearchLifecycleChangedAction:
		state.Lifecycle = a.Lifecycle
		return ReduceOutcomeApplied
	}
	return ReduceOutcomeOutOfScope
}

// ─── Model Response Reducer ────────────────────────────────────────────

// modelResponseIsFinal reports whether the response has completed or
// failed. An unknown lifecycle variant is not final.
func modelResponseIsFinal(state *ahptypes.ModelResponseState) bool {
	switch state.Lifecycle.Value.(type) {
	case *ahptypes.ModelResponseCompletedLifecycleState, *ahptypes.ModelResponseFailedLifecycleState:
		return true
	}
	return false
}

// ApplyActionToModelResponse applies action to the
// [ahptypes.ModelResponseState] in place. Part, delta, and reasoning
// actions are no-ops once the response is completed or failed. Returns
// [ReduceOutcomeOutOfScope] for actions that target a different state
// tree.
func ApplyActionToModelResponse(state *ahptypes.ModelResponseState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.ModelResponsePartAction:
		if modelResponseIsFinal(state) {
			return ReduceOutcomeNoOp
		}
		state.Parts = append(state.Parts, a.Part)
		return ReduceOutcomeApplied
	case *ahptypes.ModelResponseDeltaAction:
		if modelResponseIsFinal(state) {
			return ReduceOutcomeNoOp
		}
		for i := range state.Parts {
			if p, ok := state.Parts[i].Value.(*ahptypes.MarkdownResponsePart); ok && p.Id == a.PartId {
				p.Content += a.Content
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.ModelResponseReasoningAction:
		if modelResponseIsFinal(state) {
			return ReduceOutcomeNoOp
		}
		for i := range state.Parts {
			if p, ok := state.Parts[i].Value.(*ahptypes.ReasoningResponsePart); ok && p.Id == a.PartId {
				p.Content += a.Content
				if a.StartedAt != nil {
					p.StartedAt = a.StartedAt
				}
				if a.Duration != nil {
					p.Duration = a.Duration
				}
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	case *ahptypes.ModelResponseLifecycleChangedAction:
		state.Lifecycle = a.Lifecycle
		return ReduceOutcomeApplied
	}
	return ReduceOutcomeOutOfScope
}

// ApplyActionToAutomation applies an action to automation catalogue state.
func ApplyActionToAutomation(state *ahptypes.AutomationState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.AutomationCreateRequestedAction, *ahptypes.AutomationUpdateRequestedAction:
		return ReduceOutcomeNoOp
	case *ahptypes.AutomationSetAction:
		for i := range state.Entries {
			if state.Entries[i].Resource == a.Automation.Resource {
				state.Entries[i] = a.Automation
				return ReduceOutcomeApplied
			}
		}
		state.Entries = append(state.Entries, a.Automation)
		return ReduceOutcomeApplied
	case *ahptypes.AutomationRemovedAction:
		for i := range state.Entries {
			if state.Entries[i].Resource == a.Resource {
				state.Entries = append(state.Entries[:i], state.Entries[i+1:]...)
				return ReduceOutcomeApplied
			}
		}
		return ReduceOutcomeNoOp
	}
	return ReduceOutcomeOutOfScope
}

// ApplyActionToAutomationRun applies an action to automation-run state.
func ApplyActionToAutomationRun(state *ahptypes.AutomationRunState, action ahptypes.StateAction) ReduceOutcome {
	switch a := action.Value.(type) {
	case *ahptypes.AutomationRunLifecycleChangedAction:
		state.Lifecycle = a.Lifecycle
		return ReduceOutcomeApplied
	case *ahptypes.AutomationRunSessionSetAction:
		for _, session := range state.Sessions {
			if session == a.Session {
				return ReduceOutcomeNoOp
			}
		}
		state.Sessions = append(state.Sessions, a.Session)
		return ReduceOutcomeApplied
	case *ahptypes.AutomationRunSessionRemovedAction:
		for i, session := range state.Sessions {
			if session != a.Session {
				continue
			}
			state.Sessions = append(state.Sessions[:i], state.Sessions[i+1:]...)
			if state.PrimarySession != nil && *state.PrimarySession == a.Session {
				state.PrimarySession = nil
			}
			return ReduceOutcomeApplied
		}
		return ReduceOutcomeNoOp
	case *ahptypes.AutomationRunPrimarySessionChangedAction:
		state.PrimarySession = a.PrimarySession
		return ReduceOutcomeApplied
	case *ahptypes.AutomationRunCancelRequestedAction:
		return ReduceOutcomeNoOp
	}
	return ReduceOutcomeOutOfScope
}
