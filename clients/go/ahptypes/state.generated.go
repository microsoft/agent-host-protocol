// Generated from types/*.ts — do not edit.
//
// Regenerate with: npm run generate:go

package ahptypes

import (
	"encoding/json"
	"fmt"
	"strings"
)

// Reference the encoding/json import to keep gofmt -d from
// stripping it when a generated file has no struct that mentions
// json.RawMessage directly (rare but possible). Compiled out.
var _ = json.RawMessage(nil)

// ─── Enums ────────────────────────────────────────────────────────────

// How the server resumes sending data on a windowed subscription after
// reconnection.
//
// Stability: 1.0 - Early development.
type ChannelRecoveryKind string

const (
	// The server sends a new `channel/snapshot`, and the client replaces its state.
	ChannelRecoveryKindSnapshot ChannelRecoveryKind = "snapshot"
	// The server sends again each action with a `serverSeq` greater than `lastAppliedServerSeq`.
	ChannelRecoveryKindReplay ChannelRecoveryKind = "replay"
	// The server sends only data created after reconnection.
	ChannelRecoveryKindLive ChannelRecoveryKind = "live"
)

// Policy configuration state for a model.
type PolicyState string

const (
	PolicyStateEnabled      PolicyState = "enabled"
	PolicyStateDisabled     PolicyState = "disabled"
	PolicyStateUnconfigured PolicyState = "unconfigured"
)

// Session initialization state.
type SessionLifecycle string

const (
	SessionLifecycleCreating SessionLifecycle = "creating"
	SessionLifecycleReady    SessionLifecycle = "ready"
	SessionLifecycleFailed   SessionLifecycle = "failed"
)

// Bitset of summary-level session status flags.
//
// Use bitwise checks instead of equality for non-terminal activity. For example,
// `status & SessionStatus.InProgress` matches both ordinary in-progress turns
// and turns that are paused waiting for input.
type SessionStatus uint32

const (
	// Session is idle — no turn is active.
	SessionStatusIdle SessionStatus = 1
	// Session ended with an error.
	SessionStatusError SessionStatus = 2
	// A turn is actively streaming.
	SessionStatusInProgress SessionStatus = 8
	// A turn is in progress but blocked waiting for user input or tool confirmation.
	SessionStatusInputNeeded SessionStatus = 24
	// The client has viewed this session since its last modification.
	SessionStatusIsRead SessionStatus = 32
	// The session has been archived by the client.
	SessionStatusIsArchived SessionStatus = 64
)

// Has reports whether every flag in other is also set in s.
func (s SessionStatus) Has(other SessionStatus) bool { return s&other == other }

// Or returns s combined with the flags in other.
func (s SessionStatus) Or(other SessionStatus) SessionStatus { return s | other }

// Discriminant for {@link ChatOrigin} — how a chat came into existence.
type ChatOriginKind string

const (
	// User created the chat explicitly (e.g. via the host UI).
	ChatOriginKindUser ChatOriginKind = "user"
	// Forked from an existing chat at a specific turn.
	ChatOriginKindFork ChatOriginKind = "fork"
	// Created as an independent side conversation from a specific turn.
	ChatOriginKindSideChat ChatOriginKind = "sideChat"
	// Spawned by a tool call running in another chat (e.g. a sub-agent delegation).
	ChatOriginKindTool ChatOriginKind = "tool"
)

// How a user can interact with a chat.
//
// - `Full` — user can send messages and watch (default when absent)
// - `ReadOnly` — user can watch but not send messages (e.g. agent team workers)
// - `Hidden` — internal worker not shown in UI at all
//
// Supports the agent-team pattern where a lead chat is fully interactive and
// worker chats are read-only (visible for observability) or hidden (internal
// implementation detail). The harness sets this based on the chat's role;
// the UI uses it to show appropriate controls.
type ChatInteractivity string

const (
	// User can send messages and watch (default when absent)
	ChatInteractivityFull ChatInteractivity = "full"
	// User can watch but not send messages
	ChatInteractivityReadOnly ChatInteractivity = "read-only"
	// Internal worker not shown in UI at all
	ChatInteractivityHidden ChatInteractivity = "hidden"
)

// Discriminant for pending message kinds.
type PendingMessageKind string

const (
	// Injected into the current turn at a convenient point
	PendingMessageKindSteering PendingMessageKind = "steering"
	// Sent automatically as a new turn after the current turn finishes
	PendingMessageKindQueued PendingMessageKind = "queued"
)

// Answer lifecycle state.
type ChatInputAnswerState string

const (
	ChatInputAnswerStateDraft     ChatInputAnswerState = "draft"
	ChatInputAnswerStateSubmitted ChatInputAnswerState = "submitted"
	ChatInputAnswerStateSkipped   ChatInputAnswerState = "skipped"
)

// Answer value kind.
type ChatInputAnswerValueKind string

const (
	ChatInputAnswerValueKindText         ChatInputAnswerValueKind = "text"
	ChatInputAnswerValueKindNumber       ChatInputAnswerValueKind = "number"
	ChatInputAnswerValueKindBoolean      ChatInputAnswerValueKind = "boolean"
	ChatInputAnswerValueKindSelected     ChatInputAnswerValueKind = "selected"
	ChatInputAnswerValueKindSelectedMany ChatInputAnswerValueKind = "selected-many"
)

// Question/input control kind.
type ChatInputQuestionKind string

const (
	ChatInputQuestionKindText         ChatInputQuestionKind = "text"
	ChatInputQuestionKindNumber       ChatInputQuestionKind = "number"
	ChatInputQuestionKindInteger      ChatInputQuestionKind = "integer"
	ChatInputQuestionKindBoolean      ChatInputQuestionKind = "boolean"
	ChatInputQuestionKindSingleSelect ChatInputQuestionKind = "single-select"
	ChatInputQuestionKindMultiSelect  ChatInputQuestionKind = "multi-select"
)

// How a client completed an input request.
type ChatInputResponseKind string

const (
	ChatInputResponseKindAccept  ChatInputResponseKind = "accept"
	ChatInputResponseKindDecline ChatInputResponseKind = "decline"
	ChatInputResponseKindCancel  ChatInputResponseKind = "cancel"
)

// Discriminant for the kinds of outstanding input a session can surface in
// {@link SessionState.inputNeeded}.
//
// This is a general/typological union (not a lifecycle), so the discriminant is
// a `*Kind`.
type SessionInputRequestKind string

const (
	// A user-facing elicitation mirrored from an unresolved chat response part.
	SessionInputRequestKindChatInput SessionInputRequestKind = "chatInput"
	// A tool call awaiting parameter- or result-confirmation.
	SessionInputRequestKindToolConfirmation SessionInputRequestKind = "toolConfirmation"
	// A running tool the session wants an active client to execute.
	SessionInputRequestKindToolClientExecution SessionInputRequestKind = "toolClientExecution"
	// A tool call blocked on MCP authentication mid-execution.
	SessionInputRequestKindToolAuthentication SessionInputRequestKind = "toolAuthentication"
)

// How a turn ended.
type TurnState string

const (
	TurnStateComplete  TurnState = "complete"
	TurnStateCancelled TurnState = "cancelled"
	TurnStateError     TurnState = "error"
)

// Discriminant for {@link MessageOrigin} — identifies who produced a message.
type MessageKind string

const (
	// Sent directly by the user.
	MessageKindUser MessageKind = "user"
	// Produced by the agent itself rather than the user — for example, an agent
	// that seeds the first message of a chat it spawned.
	MessageKindAgent MessageKind = "agent"
	// Produced by a tool rather than the user — for example, a tool that spawns a
	// worker chat whose first message carries a seed prompt.
	MessageKindTool MessageKind = "tool"
	// Sent by an automation run.
	MessageKindAutomation MessageKind = "automation"
	// A system-generated notification rather than a direct user message.
	MessageKindSystemNotification MessageKind = "systemNotification"
)

// Discriminant for {@link MessageAttachment} variants.
type MessageAttachmentKind string

const (
	// A simple, opaque attachment whose representation is described by the producer.
	MessageAttachmentKindSimple MessageAttachmentKind = "simple"
	// An attachment whose data is embedded inline as a base64 string.
	MessageAttachmentKindEmbeddedResource MessageAttachmentKind = "embeddedResource"
	// An attachment that references a resource by URI.
	MessageAttachmentKindResource MessageAttachmentKind = "resource"
	// An attachment that references annotations on an annotations channel.
	MessageAttachmentKindAnnotations MessageAttachmentKind = "annotations"
	// An attachment that references a bounded transcript from another chat.
	MessageAttachmentKindChat MessageAttachmentKind = "chat"
)

// Discriminant for response part types.
type ResponsePartKind string

const (
	ResponsePartKindMarkdown           ResponsePartKind = "markdown"
	ResponsePartKindContentRef         ResponsePartKind = "contentRef"
	ResponsePartKindToolCall           ResponsePartKind = "toolCall"
	ResponsePartKindReasoning          ResponsePartKind = "reasoning"
	ResponsePartKindSystemNotification ResponsePartKind = "systemNotification"
	ResponsePartKindInputRequest       ResponsePartKind = "inputRequest"
	ResponsePartKindError              ResponsePartKind = "error"
)

// Status of a tool call in the lifecycle state machine.
type ToolCallStatus string

const (
	ToolCallStatusStreaming           ToolCallStatus = "streaming"
	ToolCallStatusPendingConfirmation ToolCallStatus = "pending-confirmation"
	ToolCallStatusRunning             ToolCallStatus = "running"
	// Running paused because the MCP server backing this call needs
	// authentication (typically step-up auth for insufficient scope,
	// surfacing mid-execution). See {@link ToolCallAuthRequiredState}.
	ToolCallStatusAuthRequired              ToolCallStatus = "auth-required"
	ToolCallStatusPendingResultConfirmation ToolCallStatus = "pending-result-confirmation"
	ToolCallStatusCompleted                 ToolCallStatus = "completed"
	ToolCallStatusCancelled                 ToolCallStatus = "cancelled"
)

// How a tool call was confirmed for execution.
//
// - `NotNeeded` — No confirmation required (auto-approved)
// - `UserAction` — User explicitly approved
// - `Setting` — Approved by a persistent user setting
type ToolCallConfirmationReason string

const (
	ToolCallConfirmationReasonNotNeeded  ToolCallConfirmationReason = "not-needed"
	ToolCallConfirmationReasonUserAction ToolCallConfirmationReason = "user-action"
	ToolCallConfirmationReasonSetting    ToolCallConfirmationReason = "setting"
)

// Identifies a model judge as the source of a confirmation requirement.
type ToolCallRiskAssessmentKind string

const (
	ToolCallRiskAssessmentKindJudge ToolCallRiskAssessmentKind = "judge"
)

// Lifecycle status of an asynchronous model-judge confirmation decision.
type ToolCallRiskAssessmentStatus string

const (
	ToolCallRiskAssessmentStatusLoading  ToolCallRiskAssessmentStatus = "loading"
	ToolCallRiskAssessmentStatusComplete ToolCallRiskAssessmentStatus = "complete"
)

// Why a tool call was cancelled.
type ToolCallCancellationReason string

const (
	ToolCallCancellationReasonDenied       ToolCallCancellationReason = "denied"
	ToolCallCancellationReasonSkipped      ToolCallCancellationReason = "skipped"
	ToolCallCancellationReasonResultDenied ToolCallCancellationReason = "result-denied"
)

// Whether a confirmation option represents an approval or denial action.
type ConfirmationOptionKind string

const (
	ConfirmationOptionKindApprove ConfirmationOptionKind = "approve"
	ConfirmationOptionKindDeny    ConfirmationOptionKind = "deny"
)

// Identifies the source of a tool call's implementation.
type ToolCallContributorKind string

const (
	ToolCallContributorKindClient ToolCallContributorKind = "client"
	ToolCallContributorKindMCP    ToolCallContributorKind = "mcp"
)

// Discriminant for tool result content types.
type ToolResultContentType string

const (
	ToolResultContentTypeText             ToolResultContentType = "text"
	ToolResultContentTypeEmbeddedResource ToolResultContentType = "embeddedResource"
	ToolResultContentTypeResource         ToolResultContentType = "resource"
	ToolResultContentTypeFileEdit         ToolResultContentType = "fileEdit"
	ToolResultContentTypeTerminal         ToolResultContentType = "terminal"
	ToolResultContentTypeSubagent         ToolResultContentType = "subagent"
)

// Discriminant for the kind of customization.
//
// Top-level entries in {@link SessionState.customizations} and
// {@link AgentInfo.customizations} are either container customizations
// ({@link CustomizationType.Plugin | `Plugin`} or
// {@link CustomizationType.Directory | `Directory`}) or
// {@link CustomizationType.McpServer | `McpServer`} entries surfaced
// directly by the host. The remaining types appear as children of a
// container; skills may also be served by an MCP server.
type CustomizationType string

const (
	CustomizationTypePlugin    CustomizationType = "plugin"
	CustomizationTypeDirectory CustomizationType = "directory"
	CustomizationTypeAgent     CustomizationType = "agent"
	CustomizationTypeSkill     CustomizationType = "skill"
	CustomizationTypePrompt    CustomizationType = "prompt"
	CustomizationTypeRule      CustomizationType = "rule"
	CustomizationTypeHook      CustomizationType = "hook"
	CustomizationTypeMcpServer CustomizationType = "mcpServer"
)

// Scope at which customization enablement is decided.
type CustomizationEnablementKind string

const (
	CustomizationEnablementKindGlobal    CustomizationEnablementKind = "global"
	CustomizationEnablementKindWorkspace CustomizationEnablementKind = "workspace"
	CustomizationEnablementKindSession   CustomizationEnablementKind = "session"
)

// Discriminant values for {@link CustomizationLoadState}.
type CustomizationLoadStatus string

const (
	CustomizationLoadStatusLoading  CustomizationLoadStatus = "loading"
	CustomizationLoadStatusLoaded   CustomizationLoadStatus = "loaded"
	CustomizationLoadStatusDegraded CustomizationLoadStatus = "degraded"
	CustomizationLoadStatusError    CustomizationLoadStatus = "error"
)

// Discriminant for terminal claim kinds.
type TerminalClaimKind string

const (
	TerminalClaimKindClient  TerminalClaimKind = "client"
	TerminalClaimKindSession TerminalClaimKind = "session"
)

// Lifecycle status of a terminal process.
type TerminalLifecycleStatus string

const (
	TerminalLifecycleStatusRunning TerminalLifecycleStatus = "running"
	TerminalLifecycleStatusExited  TerminalLifecycleStatus = "exited"
)

// Kind of {@link BackgroundWork}.
//
// This is a general/typological union (not a lifecycle), so the discriminant is
// a `*Kind`.
type BackgroundWorkKind string

const (
	// A shell command that continues after its initiating tool call returns.
	BackgroundWorkKindShell BackgroundWorkKind = "shell"
	// A subagent running in the background.
	BackgroundWorkKindSubagent BackgroundWorkKind = "subagent"
)

// Discriminant for the {@link McpServerState} union.
type McpServerStatus string

const (
	// Server has been registered but is not yet running.
	McpServerStatusStarting McpServerStatus = "starting"
	// Server is running and serving requests.
	McpServerStatusReady McpServerStatus = "ready"
	// Server is reachable but requires additional authentication before it
	// can start, or before it can serve a particular request. Carries the
	// RFC 9728 Protected Resource Metadata the client needs to obtain a
	// token; the client then pushes the token via the existing
	// `authenticate` command.
	McpServerStatusAuthRequired McpServerStatus = "authRequired"
	// Server failed to start, crashed, or otherwise transitioned to a fatal error.
	McpServerStatusError McpServerStatus = "error"
	// Server has been shut down.
	McpServerStatusStopped McpServerStatus = "stopped"
)

// Why an MCP server is currently in the {@link McpServerStatus.AuthRequired}
// state. Mirrors the three failure modes defined by the
// [MCP authorization spec](https://modelcontextprotocol.io/specification/2025-11-25/basic/authorization.md).
type McpAuthRequiredReason string

const (
	// No token has been provided yet (HTTP 401, no prior token).
	McpAuthRequiredReasonRequired McpAuthRequiredReason = "required"
	// A previously valid token expired or was revoked (HTTP 401).
	McpAuthRequiredReasonExpired McpAuthRequiredReason = "expired"
	// Step-up auth: a token is present but its scopes are insufficient for
	// the requested operation (HTTP 403 with
	// `WWW-Authenticate: Bearer error="insufficient_scope"`).
	//
	// Unlike {@link Required} and {@link Expired} — which typically surface
	// before any tool work is in flight — `InsufficientScope` is almost
	// always triggered by an MCP request issued mid-turn (a `tools/call`,
	// `resources/read`, etc.). The host SHOULD pair the
	// {@link McpServerAuthRequiredState} transition with
	// {@link SessionStatus.InputNeeded} on
	// {@link SessionSummary.status | the session} so the activity becomes
	// visible at the session-summary level, and clients SHOULD watch for
	// this kind on any
	// {@link McpServerCustomization | MCP server} backing a running tool
	// call so they can present an explicit "grant more access" affordance
	// tied to the blocked tool call.
	McpAuthRequiredReasonInsufficientScope McpAuthRequiredReason = "insufficientScope"
)

// Discriminant for the {@link ModelSourceState} union.
//
// Stability: 1.0 - Early development.
type ModelSourceStatus string

const (
	// The agent is reading and validating the definition.
	ModelSourceStatusStarting ModelSourceStatus = "starting"
	// The source is usable, and its models are in the agent's catalog.
	ModelSourceStatusReady ModelSourceStatus = "ready"
	// The source needs a credential before it can be used.
	ModelSourceStatusAuthRequired ModelSourceStatus = "authRequired"
	// The source failed, or the host declined it.
	ModelSourceStatusError ModelSourceStatus = "error"
)

// How long a registered model source lasts once its last contributing client
// leaves.
//
// Stability: 1.0 - Early development.
type ModelSourceRetentionPolicy string

const (
	// Removed when the last contributing client leaves, once running turns finish.
	ModelSourceRetentionPolicyContributingClient ModelSourceRetentionPolicy = "contributingClient"
	// Kept until a client removes it, or host policy expires it.
	ModelSourceRetentionPolicyHost ModelSourceRetentionPolicy = "host"
)

// Why a model source needs a credential. Specific to model sources: the
// shared `AuthRequiredReason` folds rejection and revocation into `expired`.
//
// Stability: 1.0 - Early development.
type ModelSourceAuthRequiredReason string

const (
	// The host holds no credential yet.
	ModelSourceAuthRequiredReasonRequired ModelSourceAuthRequiredReason = "required"
	// The credential's lifetime or lease lapsed. A client may renew it.
	ModelSourceAuthRequiredReasonExpired ModelSourceAuthRequiredReason = "expired"
	// The endpoint refused the credential. Clients don't send a credential with
	// the same {@link ModelSource.accountId} again.
	ModelSourceAuthRequiredReasonRejected ModelSourceAuthRequiredReason = "rejected"
	// A client revoked the credential. Clients don't send one again without a user's action.
	ModelSourceAuthRequiredReasonRevoked ModelSourceAuthRequiredReason = "revoked"
)

// Computation lifecycle of a {@link ChangesetState}.
type ChangesetStatus string

const (
	// The server is computing this changeset for the first time.
	ChangesetStatusComputing ChangesetStatus = "computing"
	// The server is recomputing this changeset. {@link ChangesetState.files}
	// remains the previous completed result while recomputation is in progress,
	// including when that result is an empty array.
	ChangesetStatusRecomputing ChangesetStatus = "recomputing"
	// The changeset has been fully computed and is up-to-date.
	ChangesetStatusReady ChangesetStatus = "ready"
	// Computation failed. The cause is described by
	// {@link ChangesetState.error}.
	ChangesetStatusError ChangesetStatus = "error"
)

// Bitset flags describing host-reported activity on a {@link ChangesetFile}.
type ChangesetFileStatus uint32

const (
	// The host reports an ongoing edit to this file.
	ChangesetFileStatusEditing ChangesetFileStatus = 1
)

// Has reports whether every flag in other is also set in s.
func (s ChangesetFileStatus) Has(other ChangesetFileStatus) bool { return s&other == other }

// Or returns s combined with the flags in other.
func (s ChangesetFileStatus) Or(other ChangesetFileStatus) ChangesetFileStatus { return s | other }

// Execution lifecycle of a {@link ChangesetOperation}.
//
// An operation is invoked imperatively via `invokeChangesetOperation`, but
// its progress and outcome are reflected back into changeset state so that
// every subscriber observes a consistent view (e.g. a spinner on a "Create
// Pull Request" button, or an inline error after a failed "revert").
type ChangesetOperationStatus string

const (
	// The operation is ready to be invoked. This is the default when
	// {@link ChangesetOperation.status} is omitted.
	ChangesetOperationStatusIdle ChangesetOperationStatus = "idle"
	// An invocation of this operation is currently in flight.
	ChangesetOperationStatusRunning ChangesetOperationStatus = "running"
	// The most recent invocation failed. The cause is described by
	// {@link ChangesetOperation.error}.
	ChangesetOperationStatusError ChangesetOperationStatus = "error"
	// The operation is currently disabled and cannot be invoked.
	ChangesetOperationStatusDisabled ChangesetOperationStatus = "disabled"
)

// Where a {@link ChangesetOperation} can be invoked.
type ChangesetOperationScope string

const (
	// Applies to the whole changeset.
	ChangesetOperationScopeChangeset ChangesetOperationScope = "changeset"
	// Applies to a single file within the changeset.
	ChangesetOperationScopeResource ChangesetOperationScope = "resource"
	// Applies to a line range within a single file.
	ChangesetOperationScopeRange ChangesetOperationScope = "range"
)

// Discriminant for {@link ResourceChange.type}.
type ResourceChangeType string

const (
	ResourceChangeTypeAdded   ResourceChangeType = "added"
	ResourceChangeTypeUpdated ResourceChangeType = "updated"
	ResourceChangeTypeDeleted ResourceChangeType = "deleted"
)

// Discriminant describing the durable provenance of a session.
type SessionOriginKind string

const (
	// The session was created as part of an automation run.
	SessionOriginKindAutomation SessionOriginKind = "automation"
)

// Operations the host currently permits for an automation.
//
// The list on {@link AutomationEntry.operations} is authoritative and may
// change over time. Clients MUST NOT infer permission from capabilities alone:
// capabilities describe what the host implementation can support, while
// operations describe what is allowed for this particular automation now.
type AutomationOperation string

const (
	// Replace editable fields using {@link AutomationUpdateRequestedAction | `automation/updateRequested`}.
	AutomationOperationUpdate AutomationOperation = "update"
	// Permanently remove the automation using {@link AutomationRemovedAction | `automation/removed`}.
	AutomationOperationRemove AutomationOperation = "remove"
	// Start a manual run using {@link RunAutomationParams | runAutomation}.
	AutomationOperationRun AutomationOperation = "run"
)

// How a host handles schedule occurrences missed while automatic execution was
// unavailable.
type AutomationMisfirePolicy string

const (
	// Discard missed occurrences and wait for the next future occurrence.
	AutomationMisfirePolicySkip AutomationMisfirePolicy = "skip"
	// Start at most one catch-up run when execution becomes available, regardless
	// of how many occurrences were missed.
	AutomationMisfirePolicyRunOnce AutomationMisfirePolicy = "runOnce"
)

// Discriminant for automatic trigger definitions.
type AutomationTriggerKind string

const (
	// A portable recurring {@link AutomationSchedule}.
	AutomationTriggerKindSchedule AutomationTriggerKind = "schedule"
	// A host-defined external event discovered from trigger definitions.
	AutomationTriggerKindEvent AutomationTriggerKind = "event"
	// A single {@link AutomationOneTimeTrigger.runAt | scheduled time}.
	AutomationTriggerKindOneTime AutomationTriggerKind = "oneTime"
)

// Discriminant for an {@link AutomationDisableCondition}.
type AutomationDisableConditionKind string

const (
	// Stop scheduling after a fixed number of scheduled runs.
	AutomationDisableConditionKindAfterRuns AutomationDisableConditionKind = "afterRuns"
	// Stop scheduling once a wall-clock date passes.
	AutomationDisableConditionKindAfterDate AutomationDisableConditionKind = "afterDate"
)

// Discriminant for an {@link AutomationTarget}.
type AutomationTargetKind string

const (
	// Each run creates a session.
	AutomationTargetKindNewSession AutomationTargetKind = "newSession"
	// Each run continues the session of the automation's previous run.
	AutomationTargetKindPreviousSession AutomationTargetKind = "previousSession"
	// Each run sends its message to one existing chat.
	AutomationTargetKindChat AutomationTargetKind = "chat"
)

// Lifecycle status of one automation run.
//
// `completed`, `failed`, and `cancelled` are terminal. A run remains `running`
// while its work in a linked session awaits input or client-side work; linked
// session state is authoritative for those interactions.
type AutomationRunStatus string

const (
	// The durable run record exists but execution has not started.
	AutomationRunStatusPending AutomationRunStatus = "pending"
	// The run's work in linked sessions is executing or awaiting interaction.
	AutomationRunStatusRunning AutomationRunStatus = "running"
	// Execution finished successfully.
	AutomationRunStatusCompleted AutomationRunStatus = "completed"
	// Execution ended with an error.
	AutomationRunStatusFailed AutomationRunStatus = "failed"
	// Execution ended because cancellation was accepted.
	AutomationRunStatusCancelled AutomationRunStatus = "cancelled"
)

// Discriminant describing what created an automation run.
type AutomationRunOriginKind string

const (
	// A client explicitly invoked {@link RunAutomationParams | runAutomation}.
	AutomationRunOriginKindManual AutomationRunOriginKind = "manual"
	// An automatic schedule or event trigger fired.
	AutomationRunOriginKindTrigger AutomationRunOriginKind = "trigger"
)

// Discriminant for {@link SearchTarget}.
//
// Stability: 1.0 - Early development.
type SearchTargetKind string

const (
	// File paths.
	SearchTargetKindFileNames SearchTargetKind = "fileNames"
	// The text content of files.
	SearchTargetKindFileText SearchTargetKind = "fileText"
	// The host's sessions.
	SearchTargetKindSessions SearchTargetKind = "sessions"
	// The text of chat requests and responses.
	SearchTargetKindChatMessages SearchTargetKind = "chatMessages"
)

// Discriminant for {@link SearchResult}.
//
// Stability: 1.0 - Early development.
type SearchResultKind string

const (
	SearchResultKindFileName    SearchResultKind = "fileName"
	SearchResultKindFileText    SearchResultKind = "fileText"
	SearchResultKindSession     SearchResultKind = "session"
	SearchResultKindChatMessage SearchResultKind = "chatMessage"
)

// Lifecycle status of a search.
//
// Stability: 1.0 - Early development.
type SearchLifecycleStatus string

const (
	// The query changed and the host has not replaced the results yet.
	// {@link SearchState.results} belong to the previous query.
	SearchLifecycleStatusPending SearchLifecycleStatus = "pending"
	// The host is searching.
	SearchLifecycleStatusRunning SearchLifecycleStatus = "running"
	// The host found every result for the query.
	SearchLifecycleStatusCompleted SearchLifecycleStatus = "completed"
	// The search failed.
	SearchLifecycleStatusFailed SearchLifecycleStatus = "failed"
)

// Why a search completed.
//
// Stability: 1.0 - Early development.
type SearchCompletionReason string

const (
	// The host searched every target.
	SearchCompletionReasonExhausted SearchCompletionReason = "exhausted"
	// The host stopped at the result limit. More results may exist.
	SearchCompletionReasonLimitReached SearchCompletionReason = "limitReached"
)

// Discriminant for {@link ModelMessage}.
//
// Stability: 1.0 - Early development.
type ModelMessageRole string

const (
	// Instructions for the model.
	ModelMessageRoleSystem ModelMessageRole = "system"
	// Input from the caller, including tool results.
	ModelMessageRoleUser ModelMessageRole = "user"
	// Output from a model.
	ModelMessageRoleAssistant ModelMessageRole = "assistant"
)

// Discriminant for {@link ModelUserPart}.
//
// Stability: 1.0 - Early development.
type ModelInputPartKind string

const (
	// Plain text.
	ModelInputPartKindText ModelInputPartKind = "text"
	// Inline binary content, such as an image.
	ModelInputPartKindData ModelInputPartKind = "data"
	// The result of a tool call.
	ModelInputPartKindToolResult ModelInputPartKind = "toolResult"
)

// Lifecycle status of a model response.
//
// Stability: 1.0 - Early development.
type ModelResponseLifecycleStatus string

const (
	// The model call is queued or running.
	ModelResponseLifecycleStatusRunning ModelResponseLifecycleStatus = "running"
	// The model finished. Final.
	ModelResponseLifecycleStatusCompleted ModelResponseLifecycleStatus = "completed"
	// The model call failed. Final.
	ModelResponseLifecycleStatusFailed ModelResponseLifecycleStatus = "failed"
)

// Why a model stopped.
//
// Stability: 1.0 - Early development.
type ModelStopReason string

const (
	// The model finished its answer.
	ModelStopReasonEndTurn ModelStopReason = "endTurn"
	// The model reached an output limit: `maxOutputTokens`, a host limit, or its own.
	ModelStopReasonMaxOutputTokens ModelStopReason = "maxOutputTokens"
	// The model stopped to call tools. Only when `parts` has a tool call.
	ModelStopReasonToolCalls ModelStopReason = "toolCalls"
	// The provider stopped the output with a content filter.
	ModelStopReasonContentFiltered ModelStopReason = "contentFiltered"
)

// ─── Structs ──────────────────────────────────────────────────────────

// Present when the host supports `createTcpConnection`.
//
// A client creates a connection with `createTcpConnection`, then subscribes to
// its channel with windowed delivery. A TCP channel's state is an
// {@link EmptyState}; its data is sent in `tcp/data` and `tcp/eof`
// notifications. TCP connections do not survive the loss of the AHP connection.
//
// Stability: 1.0 - Early development.
type TcpConnectionsCapability struct {
}

// Limits on data that one peer receives on a windowed subscription.
//
// All sizes are UTF-16 bytes: two bytes for each UTF-16 code unit of a JSON-RPC
// message's complete text, as sent. For a `channel/frame` notification, this
// includes its envelope and escape characters. The same size is used for the
// window, credit, and `maxFrameBytes`. There is no negotiated limit on the
// size of a complete data message. Outstanding data is always less than
// `windowBytes + maxFrameBytes`.
//
// Stability: 1.0 - Early development.
type ChannelReceiveLimits struct {
	// The target amount of outstanding data. This is a soft target.
	// The sender MUST NOT send a data message or frame while outstanding data
	// is equal to or greater than this value. The last message or frame sent
	// before the window is full can go past it, so a message that fits within
	// `maxFrameBytes` can be sent whole even when it is larger than the
	// remaining credit.
	WindowBytes int64 `json:"windowBytes"`
	// The largest JSON-RPC message that the sender can send for a data message.
	// This is a hard limit, and MUST be at least 1024. For a `channel/frame`
	// notification, it includes the envelope and escape characters. A larger data
	// message MUST be split into smaller messages or sent in frames.
	MaxFrameBytes int64 `json:"maxFrameBytes"`
}

// The limits that the server accepted for a windowed subscription.
//
// The client ID and channel URI identify the subscription. All counters start at
// zero when the subscription starts.
//
// Stability: 1.0 - Early development.
type ChannelFlowControl struct {
	// Limits for data that the server sends to the client.
	ClientReceive ChannelReceiveLimits `json:"clientReceive"`
	// Limits for data that the client sends to the server.
	HostReceive ChannelReceiveLimits `json:"hostReceive"`
}

// A windowed subscription that the server kept after reconnection.
//
// The subscription's counters start at zero on the new connection. If a
// channel that the client requested is not in the result, the subscription was
// not kept. The client discards the old subscription and, for a byte stream,
// closes the stream.
//
// Stability: 1.0 - Early development.
type ResumedChannelSubscription struct {
	// The URI of the windowed subscription.
	Channel URI `json:"channel"`
	// The limits that the server accepted for the new connection, as in a
	// `subscribe` result. The server MAY lower the limits that the client offered
	// in its request, and MUST NOT raise them.
	FlowControl ChannelFlowControl `json:"flowControl"`
	// How the server resumes sending data.
	Recovery ChannelRecoveryKind `json:"recovery"`
}

// An optionally-sized icon that can be displayed in a user interface.
type Icon struct {
	// A standard URI pointing to an icon resource. May be an HTTP/HTTPS URL or a
	// `data:` URI with Base64-encoded image data.
	//
	// Consumers SHOULD take steps to ensure URLs serving icons are from the
	// same domain as the client/server or a trusted domain.
	//
	// Consumers SHOULD take appropriate precautions when consuming SVGs as they can contain
	// executable JavaScript.
	Src URI `json:"src"`
	// Optional MIME type override if the source MIME type is missing or generic.
	// For example: `"image/png"`, `"image/jpeg"`, or `"image/svg+xml"`.
	ContentType *string `json:"contentType,omitempty"`
	// Optional array of strings that specify sizes at which the icon can be used.
	// Each string should be in WxH format (e.g., `"48x48"`, `"96x96"`) or `"any"` for scalable formats like SVG.
	//
	// If not provided, the client should assume that the icon can be used at any size.
	Sizes []string `json:"sizes,omitempty"`
	// Optional specifier for the theme this icon is designed for. `"light"` indicates
	// the icon is designed to be used with a light background, and `"dark"` indicates
	// the icon is designed to be used with a dark background.
	//
	// If not provided, the client should assume the icon can be used with any theme.
	Theme *string `json:"theme,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *Icon) UnmarshalJSON(data []byte) error {
	type wire Icon
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "src", "contentType", "sizes", "theme")
}

func (v Icon) MarshalJSON() ([]byte, error) {
	type wire Icon
	return marshalWithExtra(wire(v), v.Extra, "src", "contentType", "sizes", "theme")
}

// Describes a protected resource's authentication requirements using
// [RFC 9728](https://datatracker.ietf.org/doc/html/rfc9728) (OAuth 2.0
// Protected Resource Metadata) semantics.
//
// Field names use snake_case to match the RFC 9728 JSON format.
type ProtectedResourceMetadata struct {
	// REQUIRED. The protected resource's resource identifier, a URL using the
	// `https` scheme with no fragment component (e.g. `"https://api.github.com"`).
	Resource string `json:"resource"`
	// OPTIONAL. Human-readable name of the protected resource.
	ResourceName *string `json:"resource_name,omitempty"`
	// OPTIONAL. JSON array of OAuth authorization server identifier URLs.
	AuthorizationServers []string `json:"authorization_servers,omitempty"`
	// OPTIONAL. URL of the protected resource's JWK Set document.
	JwksUri *string `json:"jwks_uri,omitempty"`
	// RECOMMENDED. JSON array of OAuth 2.0 scope values used in authorization requests.
	ScopesSupported []string `json:"scopes_supported,omitempty"`
	// OPTIONAL. JSON array of Bearer Token presentation methods supported.
	BearerMethodsSupported []string `json:"bearer_methods_supported,omitempty"`
	// OPTIONAL. JSON array of JWS signing algorithms supported.
	ResourceSigningAlgValuesSupported []string `json:"resource_signing_alg_values_supported,omitempty"`
	// OPTIONAL. URL of human-readable documentation for the resource.
	ResourceDocumentation *string `json:"resource_documentation,omitempty"`
	// OPTIONAL. URL of the resource's data-usage policy.
	ResourcePolicyUri *string `json:"resource_policy_uri,omitempty"`
	// OPTIONAL. URL of the resource's terms of service.
	ResourceTosUri *string `json:"resource_tos_uri,omitempty"`
	// AHP extension. Whether authentication is required for this resource.
	//
	// - `true` (default) — the agent cannot be used without a valid token.
	//   The server SHOULD return `AuthRequired` (`-32007`) if the client
	//   attempts to use the agent without authenticating.
	// - `false` — the agent works without authentication but MAY offer
	//   enhanced capabilities when a token is provided.
	//
	// Clients SHOULD treat an absent field the same as `true`.
	Required *bool `json:"required,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *ProtectedResourceMetadata) UnmarshalJSON(data []byte) error {
	type wire ProtectedResourceMetadata
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "resource", "resource_name", "authorization_servers", "jwks_uri", "scopes_supported", "bearer_methods_supported", "resource_signing_alg_values_supported", "resource_documentation", "resource_policy_uri", "resource_tos_uri", "required")
}

func (v ProtectedResourceMetadata) MarshalJSON() ([]byte, error) {
	type wire ProtectedResourceMetadata
	return marshalWithExtra(wire(v), v.Extra, "resource", "resource_name", "authorization_servers", "jwks_uri", "scopes_supported", "bearer_methods_supported", "resource_signing_alg_values_supported", "resource_documentation", "resource_policy_uri", "resource_tos_uri", "required")
}

// Global state shared with every client subscribed to `ahp-root://`.
type RootState struct {
	// Available agent backends and their models
	Agents []AgentInfo `json:"agents"`
	// Number of active (non-disposed) sessions on the server
	ActiveSessions *int64 `json:"activeSessions,omitempty"`
	// Known terminals on the server. Subscribe to individual terminal URIs for full state.
	Terminals []TerminalInfo `json:"terminals,omitempty"`
	// Agent host configuration schema and current values
	Config *RootConfigState `json:"config,omitempty"`
	// Model sources on this host, keyed by `id`: the sources agents offer
	// models from, including ones clients registered. Clients use them to
	// label and group each agent's {@link AgentInfo.models}.
	//
	// Stability: 1.0 - Early development.
	ModelSources []ModelSource `json:"modelSources,omitempty"`
	// Additional implementation-defined metadata about the agent host itself.
	//
	// Clients MAY look for well-known keys here to provide enhanced UI.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Live agent-host configuration metadata.
//
// The schema describes the available configuration properties and the values
// contain the current value for each resolved property.
type RootConfigState struct {
	// JSON Schema describing available configuration properties
	Schema ConfigSchema `json:"schema"`
	// Current configuration values
	Values map[string]json.RawMessage `json:"values"`
}

type AgentInfo struct {
	// Agent provider ID (e.g. `'copilot'`)
	Provider string `json:"provider"`
	// Human-readable name
	DisplayName string `json:"displayName"`
	// Description string
	Description string `json:"description"`
	// Available models for this agent
	Models []SessionModelInfo `json:"models"`
	// Protected resources this agent requires authentication for.
	//
	// Each entry describes an OAuth 2.0 protected resource using
	// [RFC 9728](https://datatracker.ietf.org/doc/html/rfc9728) semantics.
	// Clients should obtain tokens from the declared `authorization_servers`
	// and push them via the `authenticate` command before creating sessions
	// with this agent.
	ProtectedResources []ProtectedResourceMetadata `json:"protectedResources,omitempty"`
	// Customizations associated with this agent.
	//
	// Either container customizations —
	// {@link PluginCustomization | `PluginCustomization`} entries the agent
	// bundles, plus {@link DirectoryCustomization | `DirectoryCustomization`}
	// entries it watches in any workspace it's used with — or top-level
	// {@link McpServerCustomization | `McpServerCustomization`} entries
	// the agent host declares directly. When a session is created with
	// this agent, these entries are augmented (e.g. directory URIs are
	// resolved against the workspace, children are parsed) and propagated
	// into the session's `customizations` list.
	Customizations []Customization `json:"customizations,omitempty"`
	// Static capabilities the agent advertises about itself. Clients use these
	// to gate features (multi-chat, fork) instead of switching on the provider
	// id.
	Capabilities *AgentCapabilities `json:"capabilities,omitempty"`
	// Icons for UI display, such as in an agent picker.
	Icons []Icon `json:"icons,omitempty"`
	// Additional implementation-defined metadata for this agent.
	// MUST NOT contain a credential.
	//
	// Clients MAY look for well-known keys here to provide enhanced UI.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// The model, and options, this agent recommends for small, fast utility
	// requests, such as titles and summaries. It names a model in
	// {@link models} that has {@link SessionModelInfo.modelResponses}, hidden or
	// not. Advice only: a client still names a model in each call, and the host
	// never substitutes one.
	//
	// Stability: 1.0 - Early development.
	UtilityModel *ModelSelection `json:"utilityModel,omitempty"`
}

// Static capabilities an {@link AgentInfo} advertises. Modelled after MCP
// capabilities: each field is opt-in and its presence (an empty object `{}`)
// signals support, while absence means the feature is unsupported and the
// corresponding client commands MUST NOT be used. Sub-fields carry
// per-capability options.
type AgentCapabilities struct {
	// The agent can host more than one concurrent chat per session. When absent,
	// clients MUST NOT call `createChat` to open chats beyond the default one the
	// session starts with. An empty object `{}` advertises multi-chat without
	// source-based creation; set {@link MultipleChatsCapability.fork} or
	// {@link MultipleChatsCapability.sideChat} to allow the corresponding
	// creation mode.
	MultipleChats *MultipleChatsCapability `json:"multipleChats,omitempty"`
	// The session's agent can be granted tool access to more than one working
	// directory. The directories are treated as equal peers except where the
	// agent advertises a protected primary-slot option (some backends pin or
	// replace their first directory as a process root).
	//
	// When absent, clients MUST NOT mutate a session's or chat's working-directory
	// set and MUST NOT set more than one entry in
	// {@link CreateSessionParams.workingDirectories}.
	MultipleWorkingDirectories *MultipleWorkingDirectoriesCapability `json:"multipleWorkingDirectories,omitempty"`
	// The agent serves models from registered model sources, in the listed
	// definition formats.
	//
	// Stability: 1.0 - Early development.
	ModelSourceRegistration *ModelSourceRegistrationCapability `json:"modelSourceRegistration,omitempty"`
}

// Options for the {@link AgentCapabilities.multipleChats} capability.
type MultipleChatsCapability struct {
	// The agent can fork a chat from a specific turn. When absent or `false`,
	// clients MUST NOT pass a {@link ChatSource} with `kind: "fork"` to
	// `createChat`.
	// Forking always implies multi-chat support.
	Fork *bool `json:"fork,omitempty"`
	// The agent can create a side chat from a specific turn. When absent or
	// `false`, clients MUST NOT pass a {@link ChatSource} with
	// `kind: "sideChat"` to `createChat`.
	//
	// A side chat receives the source turn as context without copying the source
	// transcript into its own visible history. The source is identified by a
	// stable `turnId`, which the host resolves against the source chat's current
	// `activeTurn` or retained history. When it names the current active turn,
	// the host snapshots the available partial assistant response at creation
	// time. Side-chat support always implies multi-chat support.
	SideChat *bool `json:"sideChat,omitempty"`
}

// Options for the {@link AgentCapabilities.multipleWorkingDirectories} capability.
type MultipleWorkingDirectoriesCapability struct {
	// The agent's **first** working directory (index `0` of
	// {@link CreateSessionParams.workingDirectories}) is an immutable primary:
	// its URI is fixed for the lifetime of the session — clients MUST NOT remove,
	// reorder, or replace it. Additional directories after it remain equal peers
	// that can be added and removed freely. When
	// {@link primaryReplacement} is also `true`, clients that recognize that
	// capability MUST instead treat the primary as protected and replaceable.
	//
	// Advertised by backends whose agent process is rooted at a single directory
	// that cannot change once the session has started. A backend MAY also
	// advertise this with {@link primaryReplacement} for compatibility with
	// clients that do not recognize the newer capability: those clients retain
	// the safe immutable-primary behavior, while newer clients allow only the
	// targeted replacement action. When both are absent or `false`, all
	// directories are equal peers.
	ImmutablePrimary *bool `json:"immutablePrimary,omitempty"`
	// The agent's first working-directory slot (index `0`) is a protected primary
	// whose URI can be atomically replaced with
	// `session/workingDirectoryReplaced`. Clients MUST NOT remove that slot with
	// generic membership actions; additional directories remain equal peers.
	//
	// Backends use this when their cwd-bearing directory can move during a
	// session. It MAY be `true` together with {@link immutablePrimary}; this
	// preserves the immutable-primary guarantee for older clients that do not
	// recognize this capability. Clients that recognize this capability MUST
	// allow a targeted replacement even when `immutablePrimary` is also `true`.
	PrimaryReplacement *bool `json:"primaryReplacement,omitempty"`
}

// Options for the {@link AgentCapabilities.modelSourceRegistration} capability.
//
// Stability: 1.0 - Early development.
type ModelSourceRegistrationCapability struct {
	// Definition formats the agent reads, most preferred first.
	Formats []ModelSourceFormatInfo `json:"formats"`
}

// A definition format an agent reads. An object so it can grow, for example
// with a JSON Schema for the format's definitions.
//
// Stability: 1.0 - Early development.
type ModelSourceFormatInfo struct {
	// A {@link ModelSourceRegistration.format} value.
	Format string `json:"format"`
}

// How a client, or the host from its own configuration, registered a model
// source.
//
// Stability: 1.0 - Early development.
type ModelSourceRegistration struct {
	// The format of `definition`: the `format` of one of the agent's
	// {@link ModelSourceRegistrationCapability.formats}.
	//
	// Agents choose the formats they read. Some may read these common names:
	//
	// - `'openaiCompatible'`: an endpoint that implements OpenAI's API.
	// - `'anthropic'`: an endpoint that implements Anthropic's Messages API.
	// - `'azureOpenai'`: an Azure OpenAI deployment.
	// - `'gemini'`: Google's Gemini API.
	//
	// Other formats are named with a namespace, such as
	// `example.com/model-source@1`, so they don't collide.
	Format string `json:"format"`
	// How to reach the source, in `format`: endpoint, wire API, models, and so
	// on. The agent reads it. Every client can read it, so it MUST NOT contain
	// a credential.
	//
	// An agent that reads one of the common format names might expect a shape
	// like `{ endpoint, wireApi?, apiVersion?, models? }`, where `endpoint` is
	// the API's base URI and each `models` entry is `{ id, name?,
	// maxContextWindow?, maxOutputTokens?, supportsVision?, supportsTools? }`,
	// named as in {@link SessionModelInfo}.
	Definition map[string]json.RawMessage `json:"definition"`
}

// A source that an agent provider offers models from, such as a service,
// subscription, or endpoint. The host lists the sources an agent provides
// itself, and clients can register more with a definition.
//
// Stability: 1.0 - Early development.
type ModelSource struct {
	// Host-unique ID, chosen by whoever registers the source. Also the
	// {@link SessionModelInfo.modelSourceId} of its models.
	Id string `json:"id"`
	// Agent provider whose agent serves the source's models.
	Provider string `json:"provider"`
	// Human-readable name.
	DisplayName string `json:"displayName"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// How the source was registered. Absent on a source the agent provides
	// itself.
	Registration *ModelSourceRegistration `json:"registration,omitempty"`
	// The source's status.
	State ModelSourceState `json:"state"`
	// RFC 9728 metadata for the endpoint a registered source's credential is
	// for. Present whenever the source takes a credential, in every state, so
	// any client can deliver or rotate one.
	//
	// `credentialResource.resource` is the endpoint URL as the definition
	// names it, in any scheme the agent supports (for example
	// `http://localhost:11434/v1`). It's the value a client passes back as
	// `authenticate({ resource })`.
	CredentialResource *ProtectedResourceMetadata `json:"credentialResource,omitempty"`
	// The {@link AuthenticateParams.accountId} sent with the credential the
	// host most recently accepted.
	AccountId *string `json:"accountId,omitempty"`
	// Additional implementation-defined metadata for this model source.
	// MUST NOT contain a credential.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// The agent is reading and validating the definition, or listing the
// source's models again after a credential change.
//
// Stability: 1.0 - Early development.
type ModelSourceStartingState struct {
	Kind ModelSourceStatus `json:"kind"`
}

// The source is usable, and its models are in the catalog of the agent named
// by the model source's `provider`. They stay listed through later `starting`
// and `authRequired` states.
//
// Stability: 1.0 - Early development.
type ModelSourceReadyState struct {
	Kind ModelSourceStatus `json:"kind"`
}

// Why a model source needs a credential before it can be ready. Deliberately
// carries no credential. The endpoint the credential is for is the
// model source's {@link ModelSource.credentialResource}.
//
// Stability: 1.0 - Early development.
type ModelSourceAuthRequirement struct {
	// Why a credential is needed.
	Reason ModelSourceAuthRequiredReason `json:"reason"`
	// Human-readable hint the host writes, for example "The endpoint rejected
	// the API key."
	Description *string `json:"description,omitempty"`
}

// The source needs a credential before it can be used. A client answers with
// `authenticate`, the model source's `credentialResource.resource`, and a
// {@link ModelSourceAuthenticateTarget}.
//
// Stability: 1.0 - Early development.
type ModelSourceAuthRequiredState struct {
	// Why a credential is needed.
	Reason ModelSourceAuthRequiredReason `json:"reason"`
	// Human-readable hint the host writes, for example "The endpoint rejected
	// the API key."
	Description *string           `json:"description,omitempty"`
	Kind        ModelSourceStatus `json:"kind"`
}

// The source failed, or the host declined it, for example by policy.
//
// Stability: 1.0 - Early development.
type ModelSourceErrorState struct {
	Kind ModelSourceStatus `json:"kind"`
	// Error details the host writes. MUST NOT contain the credential.
	Error ErrorInfo `json:"error"`
}

type SessionModelInfo struct {
	// Model identifier, unique within the agent's {@link AgentInfo.models}.
	// When several model sources serve the same upstream model, the host gives
	// each entry its own ID. A host SHOULD keep a model's ID across catalog
	// updates and MUST NOT reuse an ID for a different source or upstream model.
	Id string `json:"id"`
	// Agent provider that owns this model. Matches {@link AgentInfo.provider}.
	Provider string `json:"provider"`
	// Human-readable model name
	Name string `json:"name"`
	// Maximum context window size
	MaxContextWindow *int64 `json:"maxContextWindow,omitempty"`
	// Maximum number of output tokens the model can generate
	MaxOutputTokens *int64 `json:"maxOutputTokens,omitempty"`
	// Maximum number of prompt (input) tokens the model accepts
	MaxPromptTokens *int64 `json:"maxPromptTokens,omitempty"`
	// Whether the model supports vision
	SupportsVision *bool `json:"supportsVision,omitempty"`
	// Policy configuration state
	PolicyState *PolicyState `json:"policyState,omitempty"`
	// Configuration schema describing model-specific options (e.g. thinking
	// level). Clients present this as a form and pass the resolved values in
	// {@link ModelSelection.config} when creating or changing sessions.
	ConfigSchema *ConfigSchema `json:"configSchema,omitempty"`
	// Additional provider-specific metadata for this model.
	//
	// Clients MAY look for well-known keys here to provide enhanced UI.
	// For example, a `pricing` key may carry model pricing metadata.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Vendor of this model as the provider reports it, for example `Anthropic`
	// or `Azure OpenAI`. This is sometimes the company that serves the model
	// rather than the one that built it. Not the same as {@link provider},
	// which names the agent provider that owns this model. Absent when the
	// provider does not report a vendor. Providers MAY send any value; clients
	// SHOULD fall back to a generic presentation for values they do not
	// recognize.
	Vendor *string `json:"vendor,omitempty"`
	// The source this model comes from: the {@link ModelSource.id} of an entry
	// in {@link RootState.modelSources} whose `provider` is this model's
	// {@link provider}.
	ModelSourceId *string `json:"modelSourceId,omitempty"`
	// Present when the host can run model responses on this model with
	// `createModelResponse`, with tools. The model takes images when
	// {@link supportsVision} is `true`.
	//
	// A host omits this for any model it can't call with tools. Root state is
	// shared, so a client that negotiated a protocol version older than 1.2.0
	// still sees this field, and doesn't use it.
	//
	// Stability: 1.0 - Early development.
	ModelResponses *ModelResponsesCapability `json:"modelResponses,omitempty"`
	// Clients don't list this model in model pickers. Hosts still accept it
	// wherever a model is selected, such as turns and model responses. For
	// example, a host can offer a small model for utility requests without it
	// appearing in every picker. Applies to any model.
	//
	// Stability: 1.0 - Early development.
	IsHidden *bool `json:"isHidden,omitempty"`
}

// Presence-only capability for {@link SessionModelInfo.modelResponses}. On the
// wire it is an empty object, `{}`, which can take options later.
//
// Stability: 1.0 - Early development.
type ModelResponsesCapability struct {
}

// A model selection: the chosen model ID together with any model-specific
// configuration values whose keys correspond to the model's
// {@link SessionModelInfo.configSchema}.
type ModelSelection struct {
	// Model identifier
	Id string `json:"id"`
	// Model-specific configuration values. Values are JSON primitives: most
	// pickers produce strings, but some (e.g. a numeric context-size picker)
	// produce numbers or booleans, which are carried through as-is.
	Config map[string]json.RawMessage `json:"config,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *ModelSelection) UnmarshalJSON(data []byte) error {
	type wire ModelSelection
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "config")
}

func (v ModelSelection) MarshalJSON() ([]byte, error) {
	type wire ModelSelection
	return marshalWithExtra(wire(v), v.Extra, "id", "config")
}

// A selected custom agent for a session.
//
// The `uri` identifies a specific custom agent (matching an
// {@link AgentCustomization.uri | `AgentCustomization.uri`} exposed via
// the session's effective customizations). Consumers resolve the agent's
// display name by looking up `uri` in the session's customization tree.
//
// A message with no `agent` selected uses the provider's default behavior.
type AgentSelection struct {
	// Stable agent URI (matches an {@link AgentCustomization.uri}).
	Uri URI `json:"uri"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AgentSelection) UnmarshalJSON(data []byte) error {
	type wire AgentSelection
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "uri")
}

func (v AgentSelection) MarshalJSON() ([]byte, error) {
	type wire AgentSelection
	return marshalWithExtra(wire(v), v.Extra, "uri")
}

// A JSON Schema-compatible property descriptor with display extensions.
//
// Standard JSON Schema fields (`type`, `title`, `description`, `default`,
// `enum`) allow validators to process the schema. Display extensions
// (`enumLabels`, `enumDescriptions`) are parallel arrays that provide UI
// metadata for each `enum` value.
//
// This is the generic base type. See {@link SessionConfigPropertySchema} for
// session-specific extensions.
type ConfigPropertySchema struct {
	// JSON Schema: property type
	Type string `json:"type"`
	// JSON Schema: human-readable label for the property
	Title string `json:"title"`
	// JSON Schema: description / tooltip
	Description *string `json:"description,omitempty"`
	// JSON Schema: default value
	Default *json.RawMessage `json:"default,omitempty"`
	// JSON Schema: allowed values. May be primitives of any JSON type.
	Enum []json.RawMessage `json:"enum,omitempty"`
	// Display extension: human-readable label per enum value (parallel array)
	EnumLabels []string `json:"enumLabels,omitempty"`
	// Display extension: description per enum value (parallel array)
	EnumDescriptions []string `json:"enumDescriptions,omitempty"`
	// JSON Schema: when `true`, the property is displayed but cannot be modified by the user
	ReadOnly *bool `json:"readOnly,omitempty"`
	// JSON Schema: schema for array items (used when `type` is `'array'`)
	Items *ConfigPropertySchema `json:"items,omitempty"`
	// JSON Schema: minimum number of array items (used when `type` is `'array'`)
	MinItems *int64 `json:"minItems,omitempty"`
	// JSON Schema: maximum number of array items (used when `type` is `'array'`)
	MaxItems *int64 `json:"maxItems,omitempty"`
	// JSON Schema: property descriptors for object properties (used when `type` is `'object'`)
	Properties map[string]ConfigPropertySchema `json:"properties,omitempty"`
	// JSON Schema: list of required property ids (used when `type` is `'object'`)
	Required []string `json:"required,omitempty"`
	// JSON Schema: schema for additional properties not listed in `properties` (used when `type` is `'object'`).
	AdditionalProperties *ConfigPropertySchema `json:"additionalProperties,omitempty"`
}

// A JSON Schema object describing available configuration properties.
//
// This is the generic base type. See {@link SessionConfigSchema} for
// session-specific usage.
type ConfigSchema struct {
	// JSON Schema: always `'object'`
	Type string `json:"type"`
	// JSON Schema: property descriptors keyed by property id
	Properties map[string]ConfigPropertySchema `json:"properties"`
	// JSON Schema: list of required property ids
	Required []string `json:"required,omitempty"`
}

// Full state for a single session, loaded when a client subscribes to the session's URI.
//
// Inlines (denormalizes) every {@link SessionMetadata} field directly onto
// itself so subscribers receive one flat object instead of a nested summary.
// The lightweight catalog representation is {@link SessionSummary}, surfaced on
// the root channel; the host keeps the two in sync via
// `root/sessionSummaryChanged`.
type SessionState struct {
	// Agent provider ID
	Provider string `json:"provider"`
	// Session title
	Title string `json:"title"`
	// Current session status
	Status SessionStatus `json:"status"`
	// Human-readable description of what the session is currently doing
	Activity *string `json:"activity,omitempty"`
	// Durable {@link AutomationSessionOrigin}, when an automation run created this session.
	Origin *SessionOrigin `json:"origin,omitempty"`
	// Server-owned project for this session
	Project *ProjectInfo `json:"project,omitempty"`
	// The working directories the session's agent has tool access to, as
	// maintained by working-directory actions. Directories are equal peers except
	// when the agent advertises
	// {@link MultipleWorkingDirectoriesCapability.immutablePrimary} without
	// {@link MultipleWorkingDirectoriesCapability.primaryReplacement} (the first
	// entry is then a fixed process root), or advertises `primaryReplacement`
	// (the first entry is a protected, replaceable primary slot). Individual chats
	// MAY restrict to a subset via
	// {@link ChatSummary.workingDirectories | their own `workingDirectories`}; a
	// chat that sets none operates against this full set.
	WorkingDirectories []URI `json:"workingDirectories,omitempty"`
	// Lightweight summary of this session's inline annotations channel
	// (`ahp-annotations:/<uuid>`). Surfaced so badge UI can render
	// annotation / entry counts without subscribing. Absent when the session
	// does not expose an annotations channel.
	Annotations *AnnotationsSummary `json:"annotations,omitempty"`
	// Session initialization state
	Lifecycle SessionLifecycle `json:"lifecycle"`
	// Error details if creation failed
	CreationError *ErrorInfo `json:"creationError,omitempty"`
	// Tools provided by the server (agent host) for this session
	ServerTools []ToolDefinition `json:"serverTools,omitempty"`
	// The clients currently providing tools and interactive capabilities to this
	// session. If multiple tools or customizations are provided by the same
	// active client, an agent host MAY deduplicate them when exposed to a model,
	// with a preference given to the client that started the turn.
	//
	// Membership is host-managed: clients add (or refresh) themselves with
	// `session/activeClientSet`, and the host removes them with
	// `session/activeClientRemoved` when they unsubscribe, disconnect without
	// reconnecting in time, or reconnect without resubscribing to the session.
	ActiveClients []SessionActiveClient `json:"activeClients"`
	// Catalog of chats in this session.
	//
	// Order is host-authoritative and durable. Catalog order is independent of
	// `defaultChat`.
	Chats []ChatSummary `json:"chats"`
	// The chat that receives input when the user addresses the session without
	// selecting a specific chat. This routing designation does not determine the
	// chat's catalog position. Hosts MAY change it over the session's lifetime.
	DefaultChat *URI `json:"defaultChat,omitempty"`
	// Session configuration schema and current values
	Config *SessionConfigState `json:"config,omitempty"`
	// Top-level customizations active in this session.
	//
	// Always one of the {@link Customization} variants:
	//
	// - Container customizations ({@link PluginCustomization},
	//   {@link DirectoryCustomization}) whose children — agents, skills,
	//   prompts, rules, hooks, MCP servers — live in each container's
	//   {@link ContainerCustomizationBase.children | `children`} array.
	// - Top-level {@link McpServerCustomization} entries the host
	//   surfaces directly (for example a globally-configured MCP server
	//   that isn't bundled in a plugin or directory). MCP servers may
	//   also appear as children of a container, and may serve skills in
	//   their own {@link McpServerCustomization.children | `children`} array.
	//
	// Client-published plugins arrive via
	// {@link SessionActiveClient.customizations | `activeClients[].customizations`}
	// and the host propagates them into this list (typically with the
	// container's `clientId` set and `children` populated). Clients
	// publish in container shape only; bare MCP servers at the top level
	// are server-originated.
	Customizations []Customization `json:"customizations,omitempty"`
	// Catalogue of changesets the server can produce for this session. Each
	// entry advertises a subscribable view of file changes (uncommitted,
	// session-wide, per-turn, etc.) and the URI template the client expands
	// before subscribing. See {@link Changeset} for the full shape and
	// {@link /guide/changesets | Changesets} for an overview of the model.
	Changesets []Changeset `json:"changesets,omitempty"`
	// Git repositories this session works in. Clients expand the
	// `{repositoryId}` variable of a {@link Changeset.uriTemplate} with an
	// entry's {@link Repository.id}.
	//
	// The repository of the first working directory comes first, and clients
	// use the first entry as the default selection. Absent means the host
	// doesn't report repositories; empty means the session has none. Updated
	// with `session/repositoriesChanged`.
	//
	// Stability: 1.0 - Early development.
	Repositories []Repository `json:"repositories,omitempty"`
	// Outstanding input the session is blocked on, aggregated across every chat
	// so a client can discover and answer it from the session channel alone,
	// without subscribing to individual chats.
	//
	// Each entry is self-sufficient: it carries the owning chat's URI plus every
	// identifier the client needs to respond. A client answers by dispatching the
	// ordinary `chat/*` action to that chat's channel — see
	// {@link SessionInputRequest} for the per-variant response path. A list
	// holding any entry other than
	// {@link SessionInputRequestKind.ToolClientExecution} implies
	// {@link SessionStatus.InputNeeded} on {@link SessionSummary.status};
	// client-execution entries are work delegated to a client rather than a
	// prompt, so they leave the session's activity unchanged.
	//
	// Host-managed: the host upserts entries with `session/inputNeededSet` as
	// chats raise requests and removes them with `session/inputNeededRemoved`
	// once the underlying request resolves.
	InputNeeded []SessionInputRequest `json:"inputNeeded,omitempty"`
	// Additional provider-specific metadata for this session.
	//
	// Clients MAY look for well-known keys here to provide enhanced UI.
	// For example, a `git` key may provide extra git metadata about the session's
	// working directories.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// A client currently providing tools and interactive capabilities to a session.
//
// A session MAY have several active clients at once; entries in
// {@link SessionState.activeClients} are keyed by `clientId`. The server SHOULD
// automatically remove an active client when that client disconnects.
type SessionActiveClient struct {
	// Client identifier (matches `clientId` from `initialize`)
	ClientId string `json:"clientId"`
	// Human-readable client name (e.g. `"VS Code"`)
	DisplayName *string `json:"displayName,omitempty"`
	// Tools this client provides to the session
	Tools []ToolDefinition `json:"tools"`
	// Plugin customizations this client contributes to the session.
	//
	// Clients publish in [Open Plugins](https://open-plugins.com/) format
	// — i.e. always container-shaped plugins. They MAY synthesize virtual
	// plugins in memory and rely on the host to expand them into concrete
	// children inside {@link SessionState.customizations}.
	Customizations []ClientPluginCustomization `json:"customizations,omitempty"`
}

// A user-input elicitation surfaced at the session level, mirroring the request
// from an unresolved {@link InputRequestResponsePart} in the owning chat.
//
// Respond by dispatching `chat/inputCompleted` (or syncing drafts with
// `chat/inputAnswerChanged`) to {@link SessionInputRequestBase.chat | `chat`},
// keyed by {@link ChatInputRequest.id | `request.id`}.
type SessionChatInputRequest struct {
	// Stable key for this entry, unique within the session's
	// {@link SessionState.inputNeeded} list. The host derives it however it likes
	// (for example from the chat URI plus the underlying request or tool-call
	// id); consumers MUST treat it as opaque. It is the key for the
	// `session/inputNeededSet` / `session/inputNeededRemoved` upsert convention.
	Id string `json:"id"`
	// The chat the underlying request lives in. This is the channel a client
	// dispatches its response to — it does not need to have subscribed to that
	// chat first.
	Chat URI                     `json:"chat"`
	Kind SessionInputRequestKind `json:"kind"`
	// The mirrored chat input request.
	Request ChatInputRequest `json:"request"`
}

// A tool call blocked on confirmation — either parameter confirmation before
// execution or result confirmation after — surfaced at the session level.
//
// Respond by dispatching `chat/toolCallConfirmed` (for
// {@link ToolCallPendingConfirmationState}) or `chat/toolCallResultConfirmed`
// (for {@link ToolCallPendingResultConfirmationState}) to
// {@link SessionInputRequestBase.chat | `chat`}, keyed by `turnId` and
// `toolCall.toolCallId`.
type SessionToolConfirmationRequest struct {
	// Stable key for this entry, unique within the session's
	// {@link SessionState.inputNeeded} list. The host derives it however it likes
	// (for example from the chat URI plus the underlying request or tool-call
	// id); consumers MUST treat it as opaque. It is the key for the
	// `session/inputNeededSet` / `session/inputNeededRemoved` upsert convention.
	Id string `json:"id"`
	// The chat the underlying request lives in. This is the channel a client
	// dispatches its response to — it does not need to have subscribed to that
	// chat first.
	Chat URI                     `json:"chat"`
	Kind SessionInputRequestKind `json:"kind"`
	// The turn the tool call belongs to.
	TurnId string `json:"turnId"`
	// The tool call awaiting confirmation.
	ToolCall ToolCallConfirmationState `json:"toolCall"`
}

// A running tool whose execution is delegated to an active client. Surfaced so
// a client that provides the tool can pick up the work without subscribing to
// the owning chat.
//
// The {@link toolCall} is always a {@link ToolCallRunningState} (a
// {@link ToolCallState} in `running` status) whose
// {@link ToolCallRunningState.contributor | `contributor`} is a client
// {@link ToolCallClientContributor} whose `clientId` matches the denormalized
// {@link clientId} here. Execute and report the result by dispatching
// `chat/toolCallComplete` (and optionally streaming with
// `chat/toolCallContentChanged`) to {@link SessionInputRequestBase.chat |
// `chat`}, keyed by `turnId` and `toolCall.toolCallId`.
//
// Unlike the other variants this does **not** raise
// {@link SessionStatus.InputNeeded}: the call has already cleared its
// confirmation gate and is merely executing elsewhere, so the session stays
// {@link SessionStatus.InProgress} while it runs.
type SessionToolClientExecutionRequest struct {
	// Stable key for this entry, unique within the session's
	// {@link SessionState.inputNeeded} list. The host derives it however it likes
	// (for example from the chat URI plus the underlying request or tool-call
	// id); consumers MUST treat it as opaque. It is the key for the
	// `session/inputNeededSet` / `session/inputNeededRemoved` upsert convention.
	Id string `json:"id"`
	// The chat the underlying request lives in. This is the channel a client
	// dispatches its response to — it does not need to have subscribed to that
	// chat first.
	Chat URI                     `json:"chat"`
	Kind SessionInputRequestKind `json:"kind"`
	// The turn the tool call belongs to.
	TurnId string `json:"turnId"`
	// The `clientId` expected to execute the tool. Matches the `clientId` of the
	// tool call's client {@link ToolCallContributor}.
	ClientId string `json:"clientId"`
	// The running tool call the session wants the owning client to execute. The
	// host only ever populates this with a {@link ToolCallRunningState}.
	ToolCall ToolCallRunningState `json:"toolCall"`
}

// A tool call blocked on MCP authentication mid-execution, surfaced at the
// session level.
//
// The {@link toolCall} is always a {@link ToolCallAuthRequiredState} (a
// {@link ToolCallState} in `auth-required` status). Unlike
// {@link SessionToolConfirmationRequest}, this is **not** answered by
// dispatching a `chat/*` action directly: the client obtains a token for
// {@link ToolCallAuthRequiredState.auth | `toolCall.auth`}`.resource` and
// pushes it via the existing `authenticate` command (see
// {@link /specification/authentication | Authentication}). The host resumes
// the tool call and dispatches `chat/toolCallAuthResolved` once the token is
// accepted, at which point it also removes this entry with
// `session/inputNeededRemoved`.
type SessionToolAuthenticationRequest struct {
	// Stable key for this entry, unique within the session's
	// {@link SessionState.inputNeeded} list. The host derives it however it likes
	// (for example from the chat URI plus the underlying request or tool-call
	// id); consumers MUST treat it as opaque. It is the key for the
	// `session/inputNeededSet` / `session/inputNeededRemoved` upsert convention.
	Id string `json:"id"`
	// The chat the underlying request lives in. This is the channel a client
	// dispatches its response to — it does not need to have subscribed to that
	// chat first.
	Chat URI                     `json:"chat"`
	Kind SessionInputRequestKind `json:"kind"`
	// The turn the tool call belongs to.
	TurnId string `json:"turnId"`
	// The tool call awaiting authentication.
	ToolCall ToolCallAuthRequiredState `json:"toolCall"`
}

// Lightweight catalog entry summarizing one session. Surfaced via
// {@link RootChannelCommands.listSessions | `root/listSessions`} and
// `root/sessionAdded`/`root/sessionSummaryChanged` notifications.
//
// **Aggregation across chats.** Once a session contains more than one chat,
// several `SessionSummary` fields are derived from the underlying
// {@link SessionState.chats | chat catalog}. Producers SHOULD follow these
// rules so clients that only consume the session summary (e.g. a session
// list) still see meaningful state:
//
//   - `status`: take the activity bits (`Idle` / `InProgress` / `InputNeeded` /
//     `Error` — bits 0–4) from the
//     {@link SessionState.defaultChat | default chat} when present, else from
//     the most recently modified chat. **Promote** `InputNeeded` whenever any
//     chat in the session needs input, and **promote** `Error` whenever any
//     chat is in an error state — both override the default-chat bits. The
//     orthogonal flag bits (`IsRead`, `IsArchived`) remain session-scoped.
//   - `activity`: mirror the activity string of the default chat, or of the
//     chat currently driving the promoted status bits when a non-default chat
//     wins (e.g. the chat that raised `InputNeeded`).
//   - `modifiedAt`: the max of all chats' `modifiedAt`.
//   - `workingDirectories`: the session-level set. Individual chats MAY restrict
//     to a subset via {@link ChatSummary.workingDirectories}; aggregating these
//     up is meaningless and SHOULD NOT be attempted.
//   - `changes`: optional roll-up across all chats. Producers MAY sum the
//     per-chat {@link ChatSummary.changes | changes summaries} or report the
//     most expensive chat's stats —
//     whichever is cheaper for the host to compute.
//
// Sessions with a single chat trivially satisfy all of the above (the chat's
// values pass through unchanged). The rules only matter once a session
// carries multiple chats.
type SessionSummary struct {
	// Agent provider ID
	Provider string `json:"provider"`
	// Session title
	Title string `json:"title"`
	// Current session status
	Status SessionStatus `json:"status"`
	// Human-readable description of what the session is currently doing
	Activity *string `json:"activity,omitempty"`
	// Durable {@link AutomationSessionOrigin}, when an automation run created this session.
	Origin *SessionOrigin `json:"origin,omitempty"`
	// Server-owned project for this session
	Project *ProjectInfo `json:"project,omitempty"`
	// The working directories the session's agent has tool access to, as
	// maintained by working-directory actions. Directories are equal peers except
	// when the agent advertises
	// {@link MultipleWorkingDirectoriesCapability.immutablePrimary} without
	// {@link MultipleWorkingDirectoriesCapability.primaryReplacement} (the first
	// entry is then a fixed process root), or advertises `primaryReplacement`
	// (the first entry is a protected, replaceable primary slot). Individual chats
	// MAY restrict to a subset via
	// {@link ChatSummary.workingDirectories | their own `workingDirectories`}; a
	// chat that sets none operates against this full set.
	WorkingDirectories []URI `json:"workingDirectories,omitempty"`
	// Lightweight summary of this session's inline annotations channel
	// (`ahp-annotations:/<uuid>`). Surfaced so badge UI can render
	// annotation / entry counts without subscribing. Absent when the session
	// does not expose an annotations channel.
	Annotations *AnnotationsSummary `json:"annotations,omitempty"`
	// Session URI
	Resource URI `json:"resource"`
	// Creation timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
	CreatedAt string `json:"createdAt"`
	// Last modification timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
	ModifiedAt string `json:"modifiedAt"`
	// Aggregate summary of file changes associated with this session. Servers
	// may populate this to give clients a quick at-a-glance view of the
	// session's footprint (e.g., for list rendering) without requiring the
	// client to subscribe to a changeset.
	Changes *ChangesSummary `json:"changes,omitempty"`
	// Lightweight server-defined metadata clients may use for the session
	// presentation. The protocol does not interpret these values; producers
	// SHOULD keep the payload small because summaries appear in session lists
	// and session notifications.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Lightweight host-authoritative ordered chat catalog.
	Chats []SessionChatSummary `json:"chats,omitempty"`
	// Chat that receives input when none is selected, independent of catalog position.
	DefaultChat *URI `json:"defaultChat,omitempty"`
}

// Lightweight chat information in a session catalog.
type SessionChatSummary struct {
	// Canonical chat URI
	Resource URI `json:"resource"`
	// Human-readable chat title
	Title string `json:"title"`
	// How this chat was created, when known
	Origin *ChatOrigin `json:"origin,omitempty"`
	// How the user can interact with this chat.
	//
	// Generic clients use this to omit hidden chats and disable input for
	// read-only chats. Absence defaults to {@link ChatInteractivity.Full} for
	// backward compatibility.
	Interactivity *ChatInteractivity `json:"interactivity,omitempty"`
	// Agent provider ID backing this chat. See {@link ChatState.provider}.
	//
	// Stability: 1.0 - Early development.
	Provider *string `json:"provider,omitempty"`
	// Current chat status, matching {@link ChatSummary.status}.
	//
	// Includes the activity bits and the orthogonal {@link SessionStatus.IsRead}
	// and {@link SessionStatus.IsArchived} flags. Generic clients use these bits
	// to present read, unread, or archived chats in session lists without
	// subscribing to the session or chat channel. Absence means the host did
	// not provide the status; clients MUST treat it as unknown, not as unread
	// or unarchived.
	Status *SessionStatus `json:"status,omitempty"`
	// Aggregate summary of file changes associated with this chat.
	//
	// Servers may populate this so session lists can show per-chat change
	// counts without subscribing to the session or chat channel. Updates travel
	// with the rest of the catalog in `root/sessionSummaryChanged`.
	Changes *ChangesSummary `json:"changes,omitempty"`
}

// Aggregate counts describing the file changes associated with a session or
// chat.
//
// All fields are optional so servers can populate only the metrics they
// cheaply have available.
type ChangesSummary struct {
	// Total number of inserted lines across all changed files.
	Additions *int64 `json:"additions,omitempty"`
	// Total number of deleted lines across all changed files.
	Deletions *int64 `json:"deletions,omitempty"`
	// Number of files that have changes.
	Files *int64 `json:"files,omitempty"`
}

// Full state for a single chat, loaded when a client subscribes to the chat's
// URI.
//
// The lightweight catalog representation of a chat is {@link ChatSummary},
// carried in {@link SessionState.chats | `SessionState.chats`}. `ChatState`
// **denormalizes** every {@link ChatSummary} field directly onto itself so
// subscribers receive one flat object instead of having to merge a nested
// `summary` sub-object. Producers MUST keep the two representations
// consistent: any change to the inlined fields below SHOULD also be
// announced on the parent session via the matching
// {@link SessionChatUpdatedAction | `session/chatUpdated`} action.
type ChatState struct {
	// Chat URI
	Resource URI `json:"resource"`
	// Chat title
	Title string `json:"title"`
	// Current chat status (reuses SessionStatus shape)
	Status SessionStatus `json:"status"`
	// Human-readable description of what the chat is currently doing
	Activity *string `json:"activity,omitempty"`
	// Last modification timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
	ModifiedAt string `json:"modifiedAt"`
	// Aggregate summary of file changes associated with this chat. Servers may
	// populate this to give clients a quick at-a-glance view of the chat's
	// footprint without requiring the client to subscribe to a changeset.
	Changes *ChangesSummary `json:"changes,omitempty"`
	// How this chat came into existence
	Origin *ChatOrigin `json:"origin,omitempty"`
	// Whether this chat is eligible to be the source of `moveChat`, including
	// same-session ordering.
	//
	// The host is authoritative. Absence means `false`. A `true` value does not
	// guarantee that a particular request will succeed. A chat referenced by its
	// owning session's `defaultChat` MUST NOT be movable.
	Movable *bool `json:"movable,omitempty"`
	// How the user can interact with this chat. See {@link ChatInteractivity}.
	//
	// Supports agent-team patterns where worker chats are read-only or hidden.
	// Absence defaults to {@link ChatInteractivity.Full} for backward
	// compatibility.
	Interactivity *ChatInteractivity `json:"interactivity,omitempty"`
	// Agent provider ID backing this chat. Absent means the session's
	// {@link SessionMetadata.provider | agent provider}; hosts set it when it
	// differs. The chat's agent provider never changes, but `provider` is
	// reported relative to its session, so `chat/moved` may set or clear it.
	// `session/chatUpdated` does not carry it. Forks and side chats use the
	// source chat's agent provider.
	//
	// Stability: 1.0 - Early development.
	Provider *string `json:"provider,omitempty"`
	// The subset of the session's
	// {@link SessionState.workingDirectories | `workingDirectories`} that this
	// chat's agent has tool access to. Every entry MUST be present in the owning
	// session's `workingDirectories`; servers MUST reject a
	// `chat/workingDirectorySet` action that violates this constraint.
	//
	// When absent, the chat inherits the full session set. When present but empty
	// (not recommended), the chat has no working-directory tool access at all.
	//
	// Dispatch `chat/workingDirectorySet` / `chat/workingDirectoryRemoved` to
	// update the subset on a running chat.
	WorkingDirectories []URI `json:"workingDirectories,omitempty"`
	// Catalogue of changesets the server can produce for this chat. Each entry
	// advertises a subscribable view of file changes scoped to the chat's
	// effective working directories and the URI template the client expands
	// before subscribing. See {@link Changeset} for the full shape and
	// {@link /guide/changesets | Changesets} for an overview of the model.
	//
	// This catalogue is intentionally absent from {@link ChatSummary}; clients
	// obtain it by subscribing to the chat channel.
	Changesets []Changeset `json:"changesets,omitempty"`
	// The repositories of the owning session's
	// {@link SessionState.repositories | `repositories`} that this chat's
	// effective working directories contain, with the same ids. The repository
	// of the chat's first effective working directory comes first, and clients
	// use the first entry as the default selection. Absent means the host
	// doesn't report repositories; empty means the chat has none. Updated with
	// `chat/repositoriesChanged`.
	//
	// Like {@link ChatState.changesets | changesets}, this is intentionally
	// absent from {@link ChatSummary}.
	//
	// Stability: 1.0 - Early development.
	Repositories []Repository `json:"repositories,omitempty"`
	// Work running in the background for this chat, such as shells and
	// subagents. Only active work is listed: hosts remove an entry once the work
	// ends. An entry may have been started by an earlier turn rather than the
	// {@link ChatState.activeTurn | activeTurn}.
	//
	// Like {@link ChatState.changesets | changesets}, this is intentionally
	// absent from {@link ChatSummary}; clients obtain it by subscribing to the
	// chat channel.
	BackgroundWork *[]BackgroundWork `json:"backgroundWork,omitempty"`
	// Live canvases currently exposed by this chat.
	//
	// Entries intentionally contain only subscribable channel references.
	// Clients subscribe to each resource for the experimental presentation
	// state, including its current live source URL.
	Canvases []CanvasReference `json:"canvases,omitempty"`
	// This chat's configuration. See {@link ChatConfigState}.
	Config *ChatConfigState `json:"config,omitempty"`
	// Completed turns, oldest first.
	//
	// Entries may be {@link DeferredTurn | deferred} only for clients that
	// declared {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
	Turns []Turn `json:"turns"`
	// Cursor for loading older completed turns into this chat state.
	//
	// Presence means `turns` is a tail window and more historical turns are
	// available. Pass this opaque cursor to `fetchTurns`; the host MUST insert
	// the loaded turns into state and update or clear this cursor before
	// responding. Absence means the state contains all retained turns.
	//
	// Hosts SHOULD NOT set this for clients that declared
	// {@link ClientCapabilities.deferredTurns | `deferredTurns`}. Instead, they
	// SHOULD send every retained turn and defer the ones the client doesn't need
	// yet.
	//
	// Stability: 3 - Legacy.
	TurnsNextCursor *string `json:"turnsNextCursor,omitempty"`
	// Currently in-progress turn
	ActiveTurn *ActiveTurn `json:"activeTurn,omitempty"`
	// Legacy steering input retained only when reading old snapshots.
	SteeringMessage *PendingMessage `json:"steeringMessage,omitempty"`
	// Pending messages of both kinds, in host acceptance order unless explicitly
	// reordered.
	//
	// This raw order is not consumption priority. UIs SHOULD group steering
	// messages before queued messages, preserving relative order within each
	// group without changing the underlying array.
	QueuedMessages []PendingMessage `json:"queuedMessages,omitempty"`
	// The user's in-progress draft input for this chat — the message they are
	// composing but have not sent yet, including its
	// {@link Message.model | model} / {@link Message.agent | agent} selection
	// and attachments.
	//
	// Clients MAY periodically sync their local input state into this field so
	// a draft survives reloads and is visible to other clients viewing the same
	// chat. Eager syncing is **not** required — clients SHOULD debounce and MAY
	// sync only at convenient points. When presenting input UI for an existing
	// chat, clients SHOULD use any `draft` to initialize their input state.
	// Cleared (set to `undefined`) once the message is sent.
	Draft *Message `json:"draft,omitempty"`
	// Additional provider-specific metadata for this chat.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Stable reference to a subscribable canvas channel.
//
// Chat state intentionally carries only this reference so the experimental
// canvas presentation model can evolve without changing the stable chat
// channel shape.
type CanvasReference struct {
	// Canvas channel URI. Subscribe to this resource for the full state.
	Resource URI `json:"resource"`
}

// Full state for one live canvas, returned when a client subscribes to its
// `ahp-canvas:` URI.
//
// The client already knows the subscribed resource, so the state does not
// redundantly carry its channel URI.
type CanvasState struct {
	// Stable caller-supplied instance identifier.
	InstanceId string `json:"instanceId"`
	// Owning extension/provider identifier.
	ExtensionId string `json:"extensionId"`
	// Owning extension display name, when available.
	ExtensionName *string `json:"extensionName,omitempty"`
	// Provider-local canvas type identifier.
	CanvasId string `json:"canvasId"`
	// Provider-supplied title, when available.
	Title *string `json:"title,omitempty"`
	// Provider-supplied status text, when available.
	Status *string `json:"status,omitempty"`
	// Absolute URI of the canvas's live content, typically an HTTP(S) URL;
	// absent when the live source is unavailable. Hosts MUST clear this field
	// when the provider becomes unavailable.
	//
	// A client that can't load this URI directly, for example because it is a
	// loopback address in the host's environment or uses a scheme that the
	// client doesn't load, reads it with `resourceRead`. The client resolves the
	// relative references in its content and reads them the same way. Hosts
	// SHOULD serve reads of this URI, and of other URLs on its origin when it is
	// an HTTP(S) URL, to clients that can subscribe to the canvas. The provider
	// chooses the URI, so the host decides which sources it is willing to read.
	//
	// Source URIs MUST be redacted from diagnostic logs and MUST NOT be reused
	// from persisted state after a provider or host restart.
	Uri *URI `json:"uri,omitempty"`
}

// Lightweight catalog entry for a chat, carried in
// {@link SessionState.chats | `SessionState.chats`}. The full conversation
// lives in {@link ChatState}, which inlines (denormalizes) every field below.
type ChatSummary struct {
	// Chat URI
	Resource URI `json:"resource"`
	// Chat title
	Title string `json:"title"`
	// Current chat status (reuses SessionStatus shape)
	Status SessionStatus `json:"status"`
	// Human-readable description of what the chat is currently doing
	Activity *string `json:"activity,omitempty"`
	// Last modification timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
	ModifiedAt string `json:"modifiedAt"`
	// Aggregate summary of file changes associated with this chat. Servers may
	// populate this to give clients a quick at-a-glance view of the chat's
	// footprint without requiring the client to subscribe to a changeset.
	Changes *ChangesSummary `json:"changes,omitempty"`
	// How this chat came into existence
	Origin *ChatOrigin `json:"origin,omitempty"`
	// Whether this chat is structurally eligible to be the source of
	// `moveChat`. Absence means `false`.
	//
	// See {@link ChatState.movable} for the full semantics.
	Movable *bool `json:"movable,omitempty"`
	// How the user can interact with this chat. See {@link ChatInteractivity}.
	//
	// Supports agent-team patterns where worker chats are read-only or hidden.
	// Absence defaults to {@link ChatInteractivity.Full} for backward
	// compatibility.
	Interactivity *ChatInteractivity `json:"interactivity,omitempty"`
	// Agent provider ID backing this chat. See {@link ChatState.provider}.
	//
	// Stability: 1.0 - Early development.
	Provider *string `json:"provider,omitempty"`
	// The subset of the session's working directories this chat uses.
	// See {@link ChatState.workingDirectories} for the full semantics.
	WorkingDirectories []URI `json:"workingDirectories,omitempty"`
}

// A shell command continuing outside its initiating tool call. Covers shells
// tied to the agent's lifetime (attached) and shells that outlive it
// (detached). Whether a shell is attached is provider-specific and goes in its
// `_meta`.
type BackgroundShellWork struct {
	// Identifier of this entry, unique within the owning chat across all kinds.
	// The host derives it however it likes (for example from the kind plus the
	// agent's own task id); consumers MUST treat it as opaque. It is the key for
	// the `chat/backgroundWorkSet` / `chat/backgroundWorkRemoved` upsert
	// convention.
	Id string `json:"id"`
	// Human-readable label, such as the command's purpose or the subagent's name.
	Label string `json:"label"`
	// ISO 8601 timestamp when the work started.
	StartedAt string `json:"startedAt"`
	// Provider-specific metadata.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	Kind BackgroundWorkKind         `json:"kind"`
	// Command line, displayed as plain text.
	Command string `json:"command"`
	// Terminal carrying this shell's output. Hosts SHOULD set this whenever they
	// can show that output. Clients open it like
	// {@link ToolResultTerminalContent.resource}; `isPty` on its
	// {@link TerminalState} says whether the output is plain text.
	Terminal *URI `json:"terminal,omitempty"`
}

// A subagent running in the background. Its own state lives in its chat.
type BackgroundSubagentWork struct {
	// Identifier of this entry, unique within the owning chat across all kinds.
	// The host derives it however it likes (for example from the kind plus the
	// agent's own task id); consumers MUST treat it as opaque. It is the key for
	// the `chat/backgroundWorkSet` / `chat/backgroundWorkRemoved` upsert
	// convention.
	Id string `json:"id"`
	// Human-readable label, such as the command's purpose or the subagent's name.
	Label string `json:"label"`
	// ISO 8601 timestamp when the work started.
	StartedAt string `json:"startedAt"`
	// Provider-specific metadata.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	Kind BackgroundWorkKind         `json:"kind"`
	// The subagent's chat: the same chat the spawning tool call's
	// {@link ToolResultSubagentContent.resource} points to.
	Chat URI `json:"chat"`
}

// Immutable selected-text snapshot captured when a side chat is created.
//
// The host records this exact text when it accepts `createChat`; later changes
// to the source chat do not alter it.
type SideChatSelection struct {
	// Exact selected-text snapshot captured at `createChat` acceptance.
	//
	// MUST be non-empty.
	Text string `json:"text"`
	// Optional provenance for the response part that contained {@link text} when
	// the host took the snapshot.
	//
	// Advisory only: this is not a live range or offset and MUST NOT be used to
	// recompute `text`.
	ResponsePartId *string `json:"responsePartId,omitempty"`
}

// A message queued for future delivery to the agent.
//
// Steering messages are injected into the current turn mid-flight.
// Queued messages are automatically started as new turns after the
// current turn naturally finishes.
type PendingMessage struct {
	// Unique identifier for this pending message
	Id string `json:"id"`
	// Delivery kind, defaults to {@link PendingMessageKind.Queued}.
	Kind *PendingMessageKind `json:"kind,omitempty"`
	// The queued or steering message
	Message Message `json:"message"`
}

// Server-owned project metadata for a session.
type ProjectInfo struct {
	// Project URI
	Uri URI `json:"uri"`
	// Human-readable project name
	DisplayName string `json:"displayName"`
}

// A session configuration property descriptor.
//
// Extends the generic {@link ConfigPropertySchema} with session-specific
// display extensions.
type SessionConfigPropertySchema struct {
	// JSON Schema: property type
	Type string `json:"type"`
	// JSON Schema: human-readable label for the property
	Title string `json:"title"`
	// JSON Schema: description / tooltip
	Description *string `json:"description,omitempty"`
	// JSON Schema: default value
	Default *json.RawMessage `json:"default,omitempty"`
	// JSON Schema: allowed values. May be primitives of any JSON type.
	Enum []json.RawMessage `json:"enum,omitempty"`
	// Display extension: human-readable label per enum value (parallel array)
	EnumLabels []string `json:"enumLabels,omitempty"`
	// Display extension: description per enum value (parallel array)
	EnumDescriptions []string `json:"enumDescriptions,omitempty"`
	// JSON Schema: when `true`, the property is displayed but cannot be modified by the user
	ReadOnly *bool `json:"readOnly,omitempty"`
	// JSON Schema: schema for array items (used when `type` is `'array'`)
	Items *ConfigPropertySchema `json:"items,omitempty"`
	// JSON Schema: minimum number of array items (used when `type` is `'array'`)
	MinItems *int64 `json:"minItems,omitempty"`
	// JSON Schema: maximum number of array items (used when `type` is `'array'`)
	MaxItems *int64 `json:"maxItems,omitempty"`
	// JSON Schema: property descriptors for object properties (used when `type` is `'object'`)
	Properties map[string]ConfigPropertySchema `json:"properties,omitempty"`
	// JSON Schema: list of required property ids (used when `type` is `'object'`)
	Required []string `json:"required,omitempty"`
	// JSON Schema: schema for additional properties not listed in `properties` (used when `type` is `'object'`).
	AdditionalProperties *ConfigPropertySchema `json:"additionalProperties,omitempty"`
	// Display extension: when `true`, the full set of allowed values is too large
	// to enumerate statically. The client SHOULD use `sessionConfigCompletions`
	// to fetch matching values based on user input. Any values in `enum` are
	// seed/recent values for initial display.
	EnumDynamic *bool `json:"enumDynamic,omitempty"`
	// When `true`, the user may change this property after session creation
	SessionMutable *bool `json:"sessionMutable,omitempty"`
	// When `true`, the property may be changed per chat with
	// `chat/configChanged`, affecting only that chat.
	ChatMutable *bool `json:"chatMutable,omitempty"`
}

// A JSON Schema object describing available session configuration metadata.
type SessionConfigSchema struct {
	// JSON Schema: always `'object'`
	Type string `json:"type"`
	// JSON Schema: property descriptors keyed by property id
	Properties map[string]SessionConfigPropertySchema `json:"properties"`
	// JSON Schema: list of required property ids
	Required []string `json:"required,omitempty"`
}

// Live session configuration metadata.
//
// The schema describes the available configuration properties and the values
// contain the current value for each resolved property.
type SessionConfigState struct {
	// JSON Schema describing available configuration properties
	Schema SessionConfigSchema `json:"schema"`
	// Current configuration values
	Values map[string]json.RawMessage `json:"values"`
}

// A chat's configuration. `values` holds the chat's `chatMutable` properties
// of the effective schema. For a chat without its own `schema`, other
// properties are session-wide and come from the session's config; a chat with
// its own `schema` does not use the session's config. It does not inherit
// from the session: a chat's `values` change only through
// `chat/configChanged` on the chat.
//
// Only `chatMutable` properties can be changed with `chat/configChanged`;
// hosts reject other keys. Hosts set the initial `values` when they create
// the chat. When the session has a config, hosts set `config` on every chat.
type ChatConfigState struct {
	// Config schema for this chat's `chatMutable` properties. Absent means the
	// session's schema. Hosts set it, as the chat's own schema, when the chat's
	// {@link ChatState.provider | agent provider} differs from the session's; when
	// present, clients use it instead of the session's schema.
	//
	// Stability: 1.0 - Early development.
	Schema *SessionConfigSchema `json:"schema,omitempty"`
	// The chat's values for the `chatMutable` properties of the effective
	// schema, keyed by property id. A missing key takes that property's
	// `default`.
	Values map[string]json.RawMessage `json:"values"`
}

// A completed request/response cycle, including its full response.
type MaterializedTurn struct {
	// Turn identifier
	Id string `json:"id"`
	// ISO 8601 timestamp when this turn started.
	StartedAt *string `json:"startedAt,omitempty"`
	// Turn duration in milliseconds.
	Duration *int64 `json:"duration,omitempty"`
	// The message that initiated the turn
	Message Message `json:"message"`
	// Token usage info
	Usage *UsageInfo `json:"usage,omitempty"`
	// How the turn ended
	State TurnState `json:"state"`
	// All response content in stream order: text, tool calls, reasoning, and content refs.
	//
	// Consumers should derive display text by concatenating markdown parts,
	// and find tool calls by filtering for `ToolCall` parts.
	ResponseParts []ResponsePart `json:"responseParts"`
}

// A completed turn whose response the host has not sent yet.
//
// The turn keeps its position in {@link ChatState.turns}, so clients can show
// the initiating message and outcome without downloading the response.
// Request the response with {@link FetchDeferredTurnsParams | `fetchDeferredTurns`};
// the host replaces the entry in place with a {@link MaterializedTurn} via
// {@link ChatTurnsMaterializedAction | `chat/turnsMaterialized`}.
//
// Hosts MUST NOT send a `DeferredTurn` to a client that did not declare
// {@link ClientCapabilities.deferredTurns | `deferredTurns`}, in a snapshot,
// action, or command result. Those clients receive the corresponding
// {@link MaterializedTurn}.
//
// Stability: 1.0 - Early development.
type DeferredTurn struct {
	// Turn identifier
	Id string `json:"id"`
	// ISO 8601 timestamp when this turn started.
	StartedAt *string `json:"startedAt,omitempty"`
	// Turn duration in milliseconds.
	Duration *int64 `json:"duration,omitempty"`
	// The message that initiated the turn
	Message Message `json:"message"`
	// Token usage info
	Usage *UsageInfo `json:"usage,omitempty"`
	// How the turn ended
	State TurnState `json:"state"`
}

// An in-progress turn — the assistant is actively streaming.
type ActiveTurn struct {
	// Turn identifier
	Id string `json:"id"`
	// ISO 8601 timestamp when this turn started.
	StartedAt string `json:"startedAt"`
	// The message that initiated the turn
	Message Message `json:"message"`
	// All response content in stream order: text, tool calls, reasoning, and content refs.
	//
	// Tool call parts include `pendingPermissions` when permissions are awaiting user approval.
	ResponseParts []ResponsePart `json:"responseParts"`
	// Token usage info
	Usage *UsageInfo `json:"usage,omitempty"`
}

// A message that initiates or steers a turn. Messages can originate from the
// user, the agent, a tool, an automation, or be system-generated (see
// {@link MessageOrigin}).
//
// Attachments MAY be referenced inside {@link Message.text} via their
// {@link MessageAttachmentBase.range} field. Attachments without a range are
// still associated with the message but do not correspond to a specific span
// in the text.
type Message struct {
	// Message text
	Text string `json:"text"`
	// The origin of the message
	Origin MessageOrigin `json:"origin"`
	// File/selection attachments
	Attachments []MessageAttachment `json:"attachments,omitempty"`
	// The model this message was, or will be, sent with.
	//
	// For historic user/agent messages this records the model actually used, so
	// a client editing or resending the message can retain that selection. For a
	// {@link ChatState.draft | draft} it carries the model the user picked for
	// the message they are composing. Absent means the agent host's default
	// model applies.
	Model *ModelSelection `json:"model,omitempty"`
	// The custom agent this message was, or will be, sent with.
	//
	// For historic messages this records the agent actually used; for a
	// {@link ChatState.draft | draft} it carries the agent the user picked.
	// Absent means no custom agent — the provider's default behavior applies.
	Agent *AgentSelection `json:"agent,omitempty"`
	// Additional provider-specific metadata for this message.
	//
	// Clients MAY look for well-known keys here to provide enhanced UI, and
	// agent hosts MAY use it to carry context that does not fit any other
	// field. Mirrors the MCP `_meta` convention.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *Message) UnmarshalJSON(data []byte) error {
	type wire Message
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "text", "origin", "attachments", "model", "agent", "_meta")
}

func (v Message) MarshalJSON() ([]byte, error) {
	type wire Message
	return marshalWithExtra(wire(v), v.Extra, "text", "origin", "attachments", "model", "agent", "_meta")
}

// Identifies the origin of a {@link Message} — who produced it. For the message
// that initiates a turn ({@link Turn.message}), this is also the origin of the
// turn; for steering or queued messages it is just the origin of that message.
type MessageOrigin struct {
	// The kind of actor that produced the message.
	Kind MessageKind `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *MessageOrigin) UnmarshalJSON(data []byte) error {
	type wire MessageOrigin
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind")
}

func (v MessageOrigin) MarshalJSON() ([]byte, error) {
	type wire MessageOrigin
	return marshalWithExtra(wire(v), v.Extra, "kind")
}

// A choice in a select-style question.
type ChatInputOption struct {
	// Stable option identifier; for MCP enum values this is the enum string
	Id string `json:"id"`
	// Display label
	Label string `json:"label"`
	// Optional secondary text
	Description *string `json:"description,omitempty"`
	// Whether this option is the recommended/default choice
	Recommended *bool `json:"recommended,omitempty"`
}

// Value captured for one answer.
type ChatInputTextAnswerValue struct {
	Kind  ChatInputAnswerValueKind `json:"kind"`
	Value string                   `json:"value"`
}

type ChatInputNumberAnswerValue struct {
	Kind  ChatInputAnswerValueKind `json:"kind"`
	Value float64                  `json:"value"`
}

type ChatInputBooleanAnswerValue struct {
	Kind  ChatInputAnswerValueKind `json:"kind"`
	Value bool                     `json:"value"`
}

type ChatInputSelectedAnswerValue struct {
	Kind  ChatInputAnswerValueKind `json:"kind"`
	Value string                   `json:"value"`
	// Free-form text entered instead of selecting an option
	FreeformValues []string `json:"freeformValues,omitempty"`
}

type ChatInputSelectedManyAnswerValue struct {
	Kind  ChatInputAnswerValueKind `json:"kind"`
	Value []string                 `json:"value"`
	// Free-form text entered in addition to selected options
	FreeformValues []string `json:"freeformValues,omitempty"`
}

type ChatInputAnswered struct {
	// Answer state
	State ChatInputAnswerState `json:"state"`
	// Answer value
	Value ChatInputAnswerValue `json:"value"`
}

type ChatInputSkipped struct {
	// Answer state
	State ChatInputAnswerState `json:"state"`
	// Free-form reason or value captured while skipping, if any
	FreeformValues []string `json:"freeformValues,omitempty"`
}

// Text question within a chat input request.
type ChatInputTextQuestion struct {
	// Stable question identifier used as the key in `answers`
	Id string `json:"id"`
	// Short display title
	Title *string `json:"title,omitempty"`
	// Prompt shown to the user
	Message string `json:"message"`
	// Whether the user must answer this question to accept the request
	Required *bool                 `json:"required,omitempty"`
	Kind     ChatInputQuestionKind `json:"kind"`
	// Format hint for text questions, such as `email`, `uri`, `date`, or `date-time`
	Format *string `json:"format,omitempty"`
	// Minimum string length
	Min *int64 `json:"min,omitempty"`
	// Maximum string length
	Max *int64 `json:"max,omitempty"`
	// Default text
	DefaultValue *string `json:"defaultValue,omitempty"`
}

// Numeric question within a chat input request.
type ChatInputNumberQuestion struct {
	// Stable question identifier used as the key in `answers`
	Id string `json:"id"`
	// Short display title
	Title *string `json:"title,omitempty"`
	// Prompt shown to the user
	Message string `json:"message"`
	// Whether the user must answer this question to accept the request
	Required *bool                 `json:"required,omitempty"`
	Kind     ChatInputQuestionKind `json:"kind"`
	// Minimum value
	Min *float64 `json:"min,omitempty"`
	// Maximum value
	Max *float64 `json:"max,omitempty"`
	// Default numeric value
	DefaultValue *float64 `json:"defaultValue,omitempty"`
}

// Boolean question within a chat input request.
type ChatInputBooleanQuestion struct {
	// Stable question identifier used as the key in `answers`
	Id string `json:"id"`
	// Short display title
	Title *string `json:"title,omitempty"`
	// Prompt shown to the user
	Message string `json:"message"`
	// Whether the user must answer this question to accept the request
	Required *bool                 `json:"required,omitempty"`
	Kind     ChatInputQuestionKind `json:"kind"`
	// Default boolean value
	DefaultValue *bool `json:"defaultValue,omitempty"`
}

// Single-select question within a chat input request.
type ChatInputSingleSelectQuestion struct {
	// Stable question identifier used as the key in `answers`
	Id string `json:"id"`
	// Short display title
	Title *string `json:"title,omitempty"`
	// Prompt shown to the user
	Message string `json:"message"`
	// Whether the user must answer this question to accept the request
	Required *bool                 `json:"required,omitempty"`
	Kind     ChatInputQuestionKind `json:"kind"`
	// Options the user may select from
	Options []ChatInputOption `json:"options"`
	// Whether the user may enter text instead of selecting an option
	AllowFreeformInput *bool `json:"allowFreeformInput,omitempty"`
}

// Multi-select question within a chat input request.
type ChatInputMultiSelectQuestion struct {
	// Stable question identifier used as the key in `answers`
	Id string `json:"id"`
	// Short display title
	Title *string `json:"title,omitempty"`
	// Prompt shown to the user
	Message string `json:"message"`
	// Whether the user must answer this question to accept the request
	Required *bool                 `json:"required,omitempty"`
	Kind     ChatInputQuestionKind `json:"kind"`
	// Options the user may select from
	Options []ChatInputOption `json:"options"`
	// Whether the user may enter text in addition to selecting options
	AllowFreeformInput *bool `json:"allowFreeformInput,omitempty"`
	// Minimum selected item count
	Min *int64 `json:"min,omitempty"`
	// Maximum selected item count
	Max *int64 `json:"max,omitempty"`
}

// The request payload carried by an {@link InputRequestResponsePart}.
//
// The server creates or replaces the containing response part with
// `chat/inputRequested`. Clients sync drafts with `chat/inputAnswerChanged`
// and submit responses with `chat/inputCompleted`.
type ChatInputRequest struct {
	// Stable request identifier
	Id string `json:"id"`
	// Display message for the request as a whole
	Message *string `json:"message,omitempty"`
	// URL the user should review or open, for URL-style elicitations
	Url *URI `json:"url,omitempty"`
	// Ordered questions to ask the user
	Questions []ChatInputQuestion `json:"questions,omitempty"`
	// Current draft or submitted answers, keyed by question ID
	Answers map[string]ChatInputAnswer `json:"answers,omitempty"`
}

// A zero-based position within a textual document.
type TextPosition struct {
	// Zero-based line number.
	Line int64 `json:"line"`
	// Zero-based character offset within the line.
	Character int64 `json:"character"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *TextPosition) UnmarshalJSON(data []byte) error {
	type wire TextPosition
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "line", "character")
}

func (v TextPosition) MarshalJSON() ([]byte, error) {
	type wire TextPosition
	return marshalWithExtra(wire(v), v.Extra, "line", "character")
}

// A range within a textual document.
type TextRange struct {
	// Start position of the range.
	Start TextPosition `json:"start"`
	// End position of the range.
	End TextPosition `json:"end"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *TextRange) UnmarshalJSON(data []byte) error {
	type wire TextRange
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "start", "end")
}

func (v TextRange) MarshalJSON() ([]byte, error) {
	type wire TextRange
	return marshalWithExtra(wire(v), v.Extra, "start", "end")
}

// A selection within a textual resource.
//
// This is only meaningful for textual resources. Binary resources may still
// use resource or embedded resource attachments, but they should not use this
// text selection field.
type TextSelection struct {
	// The range covered by the selection.
	Range TextRange `json:"range"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *TextSelection) UnmarshalJSON(data []byte) error {
	type wire TextSelection
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "range")
}

func (v TextSelection) MarshalJSON() ([]byte, error) {
	type wire TextSelection
	return marshalWithExtra(wire(v), v.Extra, "range")
}

// A simple, opaque attachment whose model representation is described by
// the producer.
type SimpleMessageAttachment struct {
	// A human-readable label for the attachment (e.g. the filename of a file
	// attachment). Used for display in UI.
	Label string `json:"label"`
	// If defined, the range in {@link Message.text} that references this
	// attachment. This is a text range, not a byte range.
	Range *TextRange `json:"range,omitempty"`
	// Advisory display hint for clients rendering this attachment. Recognized
	// values include:
	//
	// - `'image'`: the attachment is an image
	// - `'document'`: the attachment is a textual document
	// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
	// - `'directory'`: the attachment is a folder
	// - `'selection'`: the attachment is a selection within a document
	//
	// Implementations MAY provide additional values; clients SHOULD fall back
	// to a reasonable default when an unknown value is encountered.
	DisplayKind *string `json:"displayKind,omitempty"`
	// Additional implementation-defined metadata for the attachment.
	//
	// If the attachment was produced by the `completions` command, the client
	// MUST preserve every property of `_meta` originally returned by the agent
	// host when sending the user message containing the accepted completion.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Discriminant
	Type MessageAttachmentKind `json:"type"`
	// Representation of the attachment as it should be shown to the model.
	//
	// If the attachment was produced by the client, this property MUST be
	// defined so the agent host can correctly interpret the attachment. This
	// property MAY be omitted when the attachment originated from a
	// `completions` response.
	ModelRepresentation *string `json:"modelRepresentation,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *SimpleMessageAttachment) UnmarshalJSON(data []byte) error {
	type wire SimpleMessageAttachment
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "label", "range", "displayKind", "_meta", "type", "modelRepresentation")
}

func (v SimpleMessageAttachment) MarshalJSON() ([]byte, error) {
	type wire SimpleMessageAttachment
	return marshalWithExtra(wire(v), v.Extra, "label", "range", "displayKind", "_meta", "type", "modelRepresentation")
}

// An attachment whose data is embedded inline as a base64 string.
//
// Use this for small binary payloads (e.g. a pasted image) that should be
// delivered with the user message itself rather than fetched separately.
type MessageEmbeddedResourceAttachment struct {
	// A human-readable label for the attachment (e.g. the filename of a file
	// attachment). Used for display in UI.
	Label string `json:"label"`
	// If defined, the range in {@link Message.text} that references this
	// attachment. This is a text range, not a byte range.
	Range *TextRange `json:"range,omitempty"`
	// Advisory display hint for clients rendering this attachment. Recognized
	// values include:
	//
	// - `'image'`: the attachment is an image
	// - `'document'`: the attachment is a textual document
	// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
	// - `'directory'`: the attachment is a folder
	// - `'selection'`: the attachment is a selection within a document
	//
	// Implementations MAY provide additional values; clients SHOULD fall back
	// to a reasonable default when an unknown value is encountered.
	DisplayKind *string `json:"displayKind,omitempty"`
	// Additional implementation-defined metadata for the attachment.
	//
	// If the attachment was produced by the `completions` command, the client
	// MUST preserve every property of `_meta` originally returned by the agent
	// host when sending the user message containing the accepted completion.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Discriminant
	Type MessageAttachmentKind `json:"type"`
	// Base64-encoded binary data
	Data string `json:"data"`
	// Content MIME type (e.g. `"image/png"`, `"application/pdf"`)
	ContentType string `json:"contentType"`
	// Optional selection within the attached textual resource.
	//
	// Only meaningful for textual resources.
	Selection *TextSelection `json:"selection,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *MessageEmbeddedResourceAttachment) UnmarshalJSON(data []byte) error {
	type wire MessageEmbeddedResourceAttachment
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "label", "range", "displayKind", "_meta", "type", "data", "contentType", "selection")
}

func (v MessageEmbeddedResourceAttachment) MarshalJSON() ([]byte, error) {
	type wire MessageEmbeddedResourceAttachment
	return marshalWithExtra(wire(v), v.Extra, "label", "range", "displayKind", "_meta", "type", "data", "contentType", "selection")
}

// An attachment that references a resource by URI. The content is not
// delivered inline; consumers can fetch it via `resourceRead` when needed.
type MessageResourceAttachment struct {
	// A human-readable label for the attachment (e.g. the filename of a file
	// attachment). Used for display in UI.
	Label string `json:"label"`
	// If defined, the range in {@link Message.text} that references this
	// attachment. This is a text range, not a byte range.
	Range *TextRange `json:"range,omitempty"`
	// Advisory display hint for clients rendering this attachment. Recognized
	// values include:
	//
	// - `'image'`: the attachment is an image
	// - `'document'`: the attachment is a textual document
	// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
	// - `'directory'`: the attachment is a folder
	// - `'selection'`: the attachment is a selection within a document
	//
	// Implementations MAY provide additional values; clients SHOULD fall back
	// to a reasonable default when an unknown value is encountered.
	DisplayKind *string `json:"displayKind,omitempty"`
	// Additional implementation-defined metadata for the attachment.
	//
	// If the attachment was produced by the `completions` command, the client
	// MUST preserve every property of `_meta` originally returned by the agent
	// host when sending the user message containing the accepted completion.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Content URI
	Uri URI `json:"uri"`
	// Approximate size in bytes
	SizeHint *int64 `json:"sizeHint,omitempty"`
	// Content MIME type
	ContentType *string `json:"contentType,omitempty"`
	// Content nonce
	Nonce *string `json:"nonce,omitempty"`
	// Discriminant
	Type MessageAttachmentKind `json:"type"`
	// Optional selection within the referenced textual resource.
	//
	// Only meaningful for textual resources.
	Selection *TextSelection `json:"selection,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *MessageResourceAttachment) UnmarshalJSON(data []byte) error {
	type wire MessageResourceAttachment
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "label", "range", "displayKind", "_meta", "uri", "sizeHint", "contentType", "nonce", "type", "selection")
}

func (v MessageResourceAttachment) MarshalJSON() ([]byte, error) {
	type wire MessageResourceAttachment
	return marshalWithExtra(wire(v), v.Extra, "label", "range", "displayKind", "_meta", "uri", "sizeHint", "contentType", "nonce", "type", "selection")
}

// An attachment that references annotations on a session's annotations
// channel (see {@link AnnotationsState}).
//
// When {@link annotationIds} is omitted the attachment references every
// annotation on the channel; when present it references only the listed
// {@link Annotation.id | annotation ids}.
type MessageAnnotationsAttachment struct {
	// A human-readable label for the attachment (e.g. the filename of a file
	// attachment). Used for display in UI.
	Label string `json:"label"`
	// If defined, the range in {@link Message.text} that references this
	// attachment. This is a text range, not a byte range.
	Range *TextRange `json:"range,omitempty"`
	// Advisory display hint for clients rendering this attachment. Recognized
	// values include:
	//
	// - `'image'`: the attachment is an image
	// - `'document'`: the attachment is a textual document
	// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
	// - `'directory'`: the attachment is a folder
	// - `'selection'`: the attachment is a selection within a document
	//
	// Implementations MAY provide additional values; clients SHOULD fall back
	// to a reasonable default when an unknown value is encountered.
	DisplayKind *string `json:"displayKind,omitempty"`
	// Additional implementation-defined metadata for the attachment.
	//
	// If the attachment was produced by the `completions` command, the client
	// MUST preserve every property of `_meta` originally returned by the agent
	// host when sending the user message containing the accepted completion.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Discriminant
	Type MessageAttachmentKind `json:"type"`
	// The annotations channel URI (`ahp-annotations:/<uuid>`).
	// Matches {@link AnnotationsSummary.resource}.
	Resource URI `json:"resource"`
	// Specific {@link Annotation.id | annotation ids} to reference. When
	// omitted, the attachment references all annotations on the channel.
	AnnotationIds []string `json:"annotationIds,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *MessageAnnotationsAttachment) UnmarshalJSON(data []byte) error {
	type wire MessageAnnotationsAttachment
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "label", "range", "displayKind", "_meta", "type", "resource", "annotationIds")
}

func (v MessageAnnotationsAttachment) MarshalJSON() ([]byte, error) {
	type wire MessageAnnotationsAttachment
	return marshalWithExtra(wire(v), v.Extra, "label", "range", "displayKind", "_meta", "type", "resource", "annotationIds")
}

// An attachment that references a chat transcript through a fixed completed
// turn.
//
// The referenced chat MAY belong to a different session than the message's
// chat. The attachment's model representation identifies the chat in a way
// that hosts can resolve regardless of the session that owns it.
//
// When `endTurn` is omitted, the host MUST resolve and pin the referenced
// chat's latest completed turn when accepting the message. This lets clients
// attach a chat without knowing its turn identifiers. When provided, `endTurn`
// MUST reference a completed, retained turn. The host resolves the transcript
// from its first retained turn through the pinned turn, inclusive. Later turns
// do not change the context represented by an already-sent attachment.
//
// When the referenced chat has no completed retained turns, the resolved
// transcript is empty and hosts MUST NOT reject the attachment on that basis.
//
// Hosts MUST NOT recursively expand chat attachments found inside the
// referenced transcript. Clients SHOULD keep rendering `label` if the
// referenced chat is later pruned, and treat opening `resource` as best-effort.
type MessageChatAttachment struct {
	// A human-readable label for the attachment (e.g. the filename of a file
	// attachment). Used for display in UI.
	Label string `json:"label"`
	// If defined, the range in {@link Message.text} that references this
	// attachment. This is a text range, not a byte range.
	Range *TextRange `json:"range,omitempty"`
	// Advisory display hint for clients rendering this attachment. Recognized
	// values include:
	//
	// - `'image'`: the attachment is an image
	// - `'document'`: the attachment is a textual document
	// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
	// - `'directory'`: the attachment is a folder
	// - `'selection'`: the attachment is a selection within a document
	//
	// Implementations MAY provide additional values; clients SHOULD fall back
	// to a reasonable default when an unknown value is encountered.
	DisplayKind *string `json:"displayKind,omitempty"`
	// Additional implementation-defined metadata for the attachment.
	//
	// If the attachment was produced by the `completions` command, the client
	// MUST preserve every property of `_meta` originally returned by the agent
	// host when sending the user message containing the accepted completion.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Discriminant
	Type MessageAttachmentKind `json:"type"`
	// URI of the referenced chat.
	Resource URI `json:"resource"`
	// Last completed turn included in the referenced transcript. When omitted,
	// the host pins the latest completed turn when accepting the message.
	EndTurn *string `json:"endTurn,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *MessageChatAttachment) UnmarshalJSON(data []byte) error {
	type wire MessageChatAttachment
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "label", "range", "displayKind", "_meta", "type", "resource", "endTurn")
}

func (v MessageChatAttachment) MarshalJSON() ([]byte, error) {
	type wire MessageChatAttachment
	return marshalWithExtra(wire(v), v.Extra, "label", "range", "displayKind", "_meta", "type", "resource", "endTurn")
}

type MarkdownResponsePart struct {
	// Discriminant
	Kind ResponsePartKind `json:"kind"`
	// Part identifier, used by `chat/delta` to target this part for content appends
	Id string `json:"id"`
	// Markdown content
	Content string `json:"content"`
}

// A reference to large content stored outside the state tree.
type ContentRef struct {
	// Content URI
	Uri URI `json:"uri"`
	// Approximate size in bytes
	SizeHint *int64 `json:"sizeHint,omitempty"`
	// Content MIME type
	ContentType *string `json:"contentType,omitempty"`
	// Content nonce
	Nonce *string `json:"nonce,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *ContentRef) UnmarshalJSON(data []byte) error {
	type wire ContentRef
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "uri", "sizeHint", "contentType", "nonce")
}

func (v ContentRef) MarshalJSON() ([]byte, error) {
	type wire ContentRef
	return marshalWithExtra(wire(v), v.Extra, "uri", "sizeHint", "contentType", "nonce")
}

// A content part that's a reference to large content stored outside the state tree.
type ResourceResponsePart struct {
	// Content URI
	Uri URI `json:"uri"`
	// Approximate size in bytes
	SizeHint *int64 `json:"sizeHint,omitempty"`
	// Content MIME type
	ContentType *string `json:"contentType,omitempty"`
	// Content nonce
	Nonce *string `json:"nonce,omitempty"`
	// Discriminant
	Kind ResponsePartKind `json:"kind"`
}

// A tool call represented as a response part.
//
// Tool calls are part of the response stream, interleaved with text and
// reasoning. The `toolCall.toolCallId` serves as the part identifier for
// actions that target this part.
type ToolCallResponsePart struct {
	// Discriminant
	Kind ResponsePartKind `json:"kind"`
	// Full tool call lifecycle state
	ToolCall ToolCallState `json:"toolCall"`
}

// Reasoning/thinking content from the model.
type ReasoningResponsePart struct {
	// Discriminant
	Kind ResponsePartKind `json:"kind"`
	// Part identifier, used by `chat/reasoning` to target this part for content appends
	Id string `json:"id"`
	// Accumulated reasoning text
	Content string `json:"content"`
	// Producer-recorded ISO 8601 start of this reasoning interval; absent when unknown.
	StartedAt *string `json:"startedAt,omitempty"`
	// Final elapsed reasoning time in non-negative integer milliseconds, measured by the producer's clock; absent while unfinished or unknown. Clients MUST NOT derive it from their own clock.
	Duration *int64 `json:"duration,omitempty"`
}

// A system notification surfaced as part of the response stream.
//
// System notifications are messages authored by the agent harness
// that need to be visible to both the agent (for situational awareness) and
// the user (for transcript continuity). Examples include "background subagent
// X completed" or "task Y was cancelled".
type SystemNotificationResponsePart struct {
	// Discriminant
	Kind ResponsePartKind `json:"kind"`
	// The text of the system notification
	Content StringOrMarkdown `json:"content"`
	// Additional provider-specific metadata for this notification.
	//
	// A host MAY attach a machine-readable descriptor of what triggered the
	// notification so clients can categorize, icon, group, filter, or localize
	// it without parsing `content`. Clients MAY look for well-known keys here to
	// provide enhanced UI, and MUST render coherently from `content` alone when
	// `_meta` is absent or unrecognized.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// A live or resolved input request (elicitation) in the turn response stream.
//
// The server inserts the part with `chat/inputRequested`. While
// {@link response} is absent, clients can update answer drafts with
// `chat/inputAnswerChanged` and submit a response with `chat/inputCompleted`.
// Completion updates this part in place so its stream position is stable and
// the full interaction remains durable and backfillable via `fetchTurns`.
//
// If the turn ends without a submitted response, the unresolved part remains
// in the completed turn transcript with {@link response} absent.
type InputRequestResponsePart struct {
	// Discriminant
	Kind ResponsePartKind `json:"kind"`
	// The request, carrying its `id`, `message`, `url`, `questions`, and current
	// draft or submitted `answers`.
	Request ChatInputRequest `json:"request"`
	// How the request was resolved. Absent until a client submits `accept`,
	// `decline`, or `cancel` with `chat/inputCompleted`.
	Response *ChatInputResponseKind `json:"response,omitempty"`
}

// An error encountered while processing a turn.
//
// This is the detailed source of truth for the error. {@link Turn.state}
// remains {@link TurnState.Error} while the turn is stopped at this error so
// clients can detect the terminal state without inspecting response parts.
//
// When {@link resumable} is `true`, a client may dispatch `chat/turnResume`
// while this is the latest turn and its state is {@link TurnState.Error}.
// Clients decide whether and how to present that affordance.
type ErrorResponsePart struct {
	// Discriminant
	Kind ResponsePartKind `json:"kind"`
	// Error details.
	Error ErrorInfo `json:"error"`
	// Whether the host can resume the turn from this error. Only `true` enables resume.
	Resumable *bool `json:"resumable,omitempty"`
}

// Tool execution result details, available after execution completes.
type ToolCallResult struct {
	// Whether the tool succeeded
	Success bool `json:"success"`
	// Past-tense description of what the tool did
	PastTenseMessage StringOrMarkdown `json:"pastTenseMessage"`
	// Unstructured result content blocks.
	//
	// This mirrors the `content` field of MCP `CallToolResult`.
	Content []ToolResultContent `json:"content,omitempty"`
	// Optional structured result object.
	//
	// This mirrors the `structuredContent` field of MCP `CallToolResult`.
	StructuredContent map[string]json.RawMessage `json:"structuredContent,omitempty"`
	// Optional result metadata.
	//
	// This mirrors the `_meta` field of MCP `CallToolResult`.
	ResultMetadata map[string]json.RawMessage `json:"resultMetadata,omitempty"`
	// Error details if the tool failed
	Error *json.RawMessage `json:"error,omitempty"`
}

// The model judge is still evaluating the tool call.
type ToolCallRiskAssessmentLoadingState struct {
	Kind   ToolCallRiskAssessmentKind   `json:"kind"`
	Status ToolCallRiskAssessmentStatus `json:"status"`
}

// The model judge has completed its evaluation.
type ToolCallRiskAssessmentCompleteState struct {
	Kind   ToolCallRiskAssessmentKind   `json:"kind"`
	Status ToolCallRiskAssessmentStatus `json:"status"`
	Reason StringOrMarkdown             `json:"reason"`
	// The judge's normalized safety score, where `0` is unsafe and `1` is safe.
	Safety float64 `json:"safety"`
}

// A confirmation option that the server offers for a tool call awaiting
// approval. Allows richer choices beyond simple approve/deny — for example,
// "Approve in this Session" or "Deny with reason."
type ConfirmationOption struct {
	// Unique identifier for the option, returned in the confirmed action
	Id string `json:"id"`
	// Human-readable label displayed to the user
	Label string `json:"label"`
	// Whether this option represents an approval or denial
	Kind ConfirmationOptionKind `json:"kind"`
	// Logical group number for visual categorisation.
	//
	// Clients SHOULD display options in the order they are defined and MAY
	// use differing group numbers to insert dividers between logical clusters
	// of options.
	Group *int64 `json:"group,omitempty"`
}

// LM is streaming the tool call parameters.
type ToolCallStreamingState struct {
	// Unique tool call identifier
	ToolCallId string `json:"toolCallId"`
	// Internal tool name (for debugging/logging)
	ToolName string `json:"toolName"`
	// Human-readable tool name
	DisplayName string `json:"displayName"`
	// Human-readable description of what the tool invocation intends to do
	Intention *string `json:"intention,omitempty"`
	// Reference to the contributor of the tool being called.
	Contributor *ToolCallContributor `json:"contributor,omitempty"`
	// Additional provider-specific metadata for this tool call.
	//
	// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
	// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
	// with the {@link contributor} to serve MCP Apps.
	Meta   map[string]json.RawMessage `json:"_meta,omitempty"`
	Status ToolCallStatus             `json:"status"`
	// Partial parameters accumulated from tool-call deltas.
	PartialInput *string `json:"partialInput,omitempty"`
	// Progress message shown while parameters are streaming
	InvocationMessage *StringOrMarkdown `json:"invocationMessage,omitempty"`
}

// Parameters are complete, or a running tool requires re-confirmation
// (e.g. a mid-execution permission check).
type ToolCallPendingConfirmationState struct {
	// Unique tool call identifier
	ToolCallId string `json:"toolCallId"`
	// Internal tool name (for debugging/logging)
	ToolName string `json:"toolName"`
	// Human-readable tool name
	DisplayName string `json:"displayName"`
	// Human-readable description of what the tool invocation intends to do
	Intention *string `json:"intention,omitempty"`
	// Reference to the contributor of the tool being called.
	Contributor *ToolCallContributor `json:"contributor,omitempty"`
	// Additional provider-specific metadata for this tool call.
	//
	// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
	// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
	// with the {@link contributor} to serve MCP Apps.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Message describing what the tool will do
	InvocationMessage StringOrMarkdown `json:"invocationMessage"`
	// Final tool input.
	//
	// Referenced input is mutable until the tool call leaves
	// `pending-confirmation`. When the client confirms with `editedToolInput`,
	// the host MUST replace the resource contents before echoing the accepted
	// confirmation action. Clients MUST NOT cache tool input across confirmation.
	ToolInput *ToolInput     `json:"toolInput,omitempty"`
	Status    ToolCallStatus `json:"status"`
	// Short title for the confirmation prompt (e.g. `"Run in terminal"`, `"Write file"`)
	ConfirmationTitle *StringOrMarkdown `json:"confirmationTitle,omitempty"`
	// Risk assessment that informed the confirmation requirement.
	RiskAssessment *ToolCallRiskAssessment `json:"riskAssessment,omitempty"`
	// File edits that this tool call will perform, for preview before confirmation
	Edits *FileEditCollection `json:"edits,omitempty"`
	// Whether the agent host allows the client to edit the tool's input parameters before confirming
	Editable *bool `json:"editable,omitempty"`
	// Options the server offers for this confirmation. When present, the client
	// SHOULD render these instead of a plain approve/deny UI. Each option
	// belongs to a {@link ConfirmationOptionGroup} so the client can still
	// categorise the choices.
	Options []ConfirmationOption `json:"options,omitempty"`
}

// Tool is actively executing.
type ToolCallRunningState struct {
	// Unique tool call identifier
	ToolCallId string `json:"toolCallId"`
	// Internal tool name (for debugging/logging)
	ToolName string `json:"toolName"`
	// Human-readable tool name
	DisplayName string `json:"displayName"`
	// Human-readable description of what the tool invocation intends to do
	Intention *string `json:"intention,omitempty"`
	// Reference to the contributor of the tool being called.
	Contributor *ToolCallContributor `json:"contributor,omitempty"`
	// Additional provider-specific metadata for this tool call.
	//
	// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
	// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
	// with the {@link contributor} to serve MCP Apps.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Message describing what the tool will do
	InvocationMessage StringOrMarkdown `json:"invocationMessage"`
	// Final tool input.
	//
	// Referenced input is mutable until the tool call leaves
	// `pending-confirmation`. When the client confirms with `editedToolInput`,
	// the host MUST replace the resource contents before echoing the accepted
	// confirmation action. Clients MUST NOT cache tool input across confirmation.
	ToolInput *ToolInput `json:"toolInput,omitempty"`
	// How the tool was confirmed for execution
	Confirmed ToolCallConfirmationReason `json:"confirmed"`
	// The confirmation option the user selected, if confirmation options were provided
	SelectedOption *ConfirmationOption `json:"selectedOption,omitempty"`
	Status         ToolCallStatus      `json:"status"`
	// Partial content produced while the tool is still executing.
	//
	// For example, a terminal content block lets clients subscribe to live
	// output before the tool completes.
	Content []ToolResultContent `json:"content,omitempty"`
}

// A running tool call is paused because the MCP server backing it needs
// authentication — most commonly {@link McpAuthRequirement.reason |
// `insufficientScope`} step-up auth triggered by the `tools/call` request
// itself. Only ever reached from {@link ToolCallRunningState}, and normally
// returns there once authenticated: `running` → `auth-required` → `running`
// → …. A client MAY instead cancel the invocation without authenticating by
// dispatching a `chat/toolCallComplete` with a **failed** result, always
// moving straight to {@link ToolCallCompletedState} —
// `requiresResultConfirmation` is ignored on this path, so it can never
// enter {@link ToolCallPendingResultConfirmationState}. A **successful**
// result dispatched from this state is invalid and MUST be rejected/ignored
// as a no-op by the reducer, since execution never resumed after the
// challenge.
//
// This is the tool-call-level counterpart to
// {@link McpServerAuthRequiredState} — that state means the MCP *server*
// cannot serve any request; this one means *this specific invocation* is
// waiting on the same kind of challenge. The two are dispatched
// independently and MAY be true at the same time, or not: an
// `insufficientScope` challenge triggered by a single tool call, for
// example, need not block the whole server.
//
// Because the challenge is always resolved by pushing a token via the
// existing `authenticate` command, this state can only originate from a
// tool call {@link ToolCallContributorKind.MCP | contributed by an MCP
// server} — `contributor` is narrowed accordingly (unlike the optional,
// multi-kind `contributor` on other tool call states).
type ToolCallAuthRequiredState struct {
	// Unique tool call identifier
	ToolCallId string `json:"toolCallId"`
	// Internal tool name (for debugging/logging)
	ToolName string `json:"toolName"`
	// Human-readable tool name
	DisplayName string `json:"displayName"`
	// Human-readable description of what the tool invocation intends to do
	Intention *string `json:"intention,omitempty"`
	// Reference to the contributor of the tool being called.
	Contributor *ToolCallContributor `json:"contributor,omitempty"`
	// Additional provider-specific metadata for this tool call.
	//
	// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
	// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
	// with the {@link contributor} to serve MCP Apps.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Message describing what the tool will do
	InvocationMessage StringOrMarkdown `json:"invocationMessage"`
	// Final tool input.
	//
	// Referenced input is mutable until the tool call leaves
	// `pending-confirmation`. When the client confirms with `editedToolInput`,
	// the host MUST replace the resource contents before echoing the accepted
	// confirmation action. Clients MUST NOT cache tool input across confirmation.
	ToolInput *ToolInput `json:"toolInput,omitempty"`
	// How the tool was confirmed for execution
	Confirmed ToolCallConfirmationReason `json:"confirmed"`
	// The confirmation option the user selected, if confirmation options were provided
	SelectedOption *ConfirmationOption `json:"selectedOption,omitempty"`
	Status         ToolCallStatus      `json:"status"`
	// The authentication challenge blocking this invocation.
	Auth McpAuthRequirement `json:"auth"`
	// Partial content produced before the call paused for authentication.
	Content []ToolResultContent `json:"content,omitempty"`
}

// Tool finished executing, waiting for client to approve the result.
type ToolCallPendingResultConfirmationState struct {
	// Unique tool call identifier
	ToolCallId string `json:"toolCallId"`
	// Internal tool name (for debugging/logging)
	ToolName string `json:"toolName"`
	// Human-readable tool name
	DisplayName string `json:"displayName"`
	// Human-readable description of what the tool invocation intends to do
	Intention *string `json:"intention,omitempty"`
	// Reference to the contributor of the tool being called.
	Contributor *ToolCallContributor `json:"contributor,omitempty"`
	// Additional provider-specific metadata for this tool call.
	//
	// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
	// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
	// with the {@link contributor} to serve MCP Apps.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Message describing what the tool will do
	InvocationMessage StringOrMarkdown `json:"invocationMessage"`
	// Final tool input.
	//
	// Referenced input is mutable until the tool call leaves
	// `pending-confirmation`. When the client confirms with `editedToolInput`,
	// the host MUST replace the resource contents before echoing the accepted
	// confirmation action. Clients MUST NOT cache tool input across confirmation.
	ToolInput *ToolInput `json:"toolInput,omitempty"`
	// Whether the tool succeeded
	Success bool `json:"success"`
	// Past-tense description of what the tool did
	PastTenseMessage StringOrMarkdown `json:"pastTenseMessage"`
	// Unstructured result content blocks.
	//
	// This mirrors the `content` field of MCP `CallToolResult`.
	Content []ToolResultContent `json:"content,omitempty"`
	// Optional structured result object.
	//
	// This mirrors the `structuredContent` field of MCP `CallToolResult`.
	StructuredContent map[string]json.RawMessage `json:"structuredContent,omitempty"`
	// Optional result metadata.
	//
	// This mirrors the `_meta` field of MCP `CallToolResult`.
	ResultMetadata map[string]json.RawMessage `json:"resultMetadata,omitempty"`
	// Error details if the tool failed
	Error *json.RawMessage `json:"error,omitempty"`
	// How the tool was confirmed for execution
	Confirmed ToolCallConfirmationReason `json:"confirmed"`
	// The confirmation option the user selected, if confirmation options were provided
	SelectedOption *ConfirmationOption `json:"selectedOption,omitempty"`
	Status         ToolCallStatus      `json:"status"`
}

// Tool completed successfully or with an error.
type ToolCallCompletedState struct {
	// Unique tool call identifier
	ToolCallId string `json:"toolCallId"`
	// Internal tool name (for debugging/logging)
	ToolName string `json:"toolName"`
	// Human-readable tool name
	DisplayName string `json:"displayName"`
	// Human-readable description of what the tool invocation intends to do
	Intention *string `json:"intention,omitempty"`
	// Reference to the contributor of the tool being called.
	Contributor *ToolCallContributor `json:"contributor,omitempty"`
	// Additional provider-specific metadata for this tool call.
	//
	// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
	// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
	// with the {@link contributor} to serve MCP Apps.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Message describing what the tool will do
	InvocationMessage StringOrMarkdown `json:"invocationMessage"`
	// Final tool input.
	//
	// Referenced input is mutable until the tool call leaves
	// `pending-confirmation`. When the client confirms with `editedToolInput`,
	// the host MUST replace the resource contents before echoing the accepted
	// confirmation action. Clients MUST NOT cache tool input across confirmation.
	ToolInput *ToolInput `json:"toolInput,omitempty"`
	// Whether the tool succeeded
	Success bool `json:"success"`
	// Past-tense description of what the tool did
	PastTenseMessage StringOrMarkdown `json:"pastTenseMessage"`
	// Unstructured result content blocks.
	//
	// This mirrors the `content` field of MCP `CallToolResult`.
	Content []ToolResultContent `json:"content,omitempty"`
	// Optional structured result object.
	//
	// This mirrors the `structuredContent` field of MCP `CallToolResult`.
	StructuredContent map[string]json.RawMessage `json:"structuredContent,omitempty"`
	// Optional result metadata.
	//
	// This mirrors the `_meta` field of MCP `CallToolResult`.
	ResultMetadata map[string]json.RawMessage `json:"resultMetadata,omitempty"`
	// Error details if the tool failed
	Error *json.RawMessage `json:"error,omitempty"`
	// How the tool was confirmed for execution
	Confirmed ToolCallConfirmationReason `json:"confirmed"`
	// The confirmation option the user selected, if confirmation options were provided
	SelectedOption *ConfirmationOption `json:"selectedOption,omitempty"`
	Status         ToolCallStatus      `json:"status"`
}

// Tool call was cancelled before execution.
type ToolCallCancelledState struct {
	// Unique tool call identifier
	ToolCallId string `json:"toolCallId"`
	// Internal tool name (for debugging/logging)
	ToolName string `json:"toolName"`
	// Human-readable tool name
	DisplayName string `json:"displayName"`
	// Human-readable description of what the tool invocation intends to do
	Intention *string `json:"intention,omitempty"`
	// Reference to the contributor of the tool being called.
	Contributor *ToolCallContributor `json:"contributor,omitempty"`
	// Additional provider-specific metadata for this tool call.
	//
	// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
	// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
	// with the {@link contributor} to serve MCP Apps.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Message describing what the tool will do
	InvocationMessage StringOrMarkdown `json:"invocationMessage"`
	// Final tool input.
	//
	// Referenced input is mutable until the tool call leaves
	// `pending-confirmation`. When the client confirms with `editedToolInput`,
	// the host MUST replace the resource contents before echoing the accepted
	// confirmation action. Clients MUST NOT cache tool input across confirmation.
	ToolInput *ToolInput     `json:"toolInput,omitempty"`
	Status    ToolCallStatus `json:"status"`
	// Why the tool was cancelled
	Reason ToolCallCancellationReason `json:"reason"`
	// Optional message explaining the cancellation
	ReasonMessage *StringOrMarkdown `json:"reasonMessage,omitempty"`
	// What the user suggested doing instead
	UserSuggestion *Message `json:"userSuggestion,omitempty"`
	// The confirmation option the user selected, if confirmation options were provided
	SelectedOption *ConfirmationOption `json:"selectedOption,omitempty"`
}

// Describes a tool available in a session, provided by either the server or the active client.
type ToolDefinition struct {
	// Unique tool identifier
	Name string `json:"name"`
	// Human-readable display name
	Title *string `json:"title,omitempty"`
	// Description of what the tool does
	Description *string `json:"description,omitempty"`
	// JSON Schema defining the expected input parameters.
	//
	// Optional because client-provided tools may not have formal schemas.
	// Mirrors MCP `Tool.inputSchema`.
	InputSchema *json.RawMessage `json:"inputSchema,omitempty"`
	// JSON Schema defining the structure of the tool's output.
	//
	// Mirrors MCP `Tool.outputSchema`.
	OutputSchema *json.RawMessage `json:"outputSchema,omitempty"`
	// Behavioral hints about the tool. All properties are advisory.
	Annotations *ToolAnnotations `json:"annotations,omitempty"`
	// Additional provider-specific metadata.
	//
	// Mirrors the MCP `_meta` convention.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Behavioral hints about a tool. All properties are advisory and not
// guaranteed to faithfully describe tool behavior.
//
// Mirrors MCP `ToolAnnotations` from the Model Context Protocol specification.
type ToolAnnotations struct {
	// Alternate human-readable title
	Title *string `json:"title,omitempty"`
	// Tool does not modify its environment (default: false)
	ReadOnlyHint *bool `json:"readOnlyHint,omitempty"`
	// Tool may perform destructive updates (default: true)
	DestructiveHint *bool `json:"destructiveHint,omitempty"`
	// Repeated calls with the same arguments have no additional effect (default: false)
	IdempotentHint *bool `json:"idempotentHint,omitempty"`
	// Tool may interact with external entities (default: true)
	OpenWorldHint *bool `json:"openWorldHint,omitempty"`
}

// Text content in a tool result.
//
// Mirrors MCP `TextContent`.
type ToolResultTextContent struct {
	Type ToolResultContentType `json:"type"`
	// The text content
	Text string `json:"text"`
}

// Base64-encoded binary content embedded in a tool result.
//
// Mirrors MCP `EmbeddedResource` for inline binary data.
type ToolResultEmbeddedResourceContent struct {
	Type ToolResultContentType `json:"type"`
	// Base64-encoded data
	Data string `json:"data"`
	// Content type (e.g. `"image/png"`, `"application/pdf"`)
	ContentType string `json:"contentType"`
}

// A reference to a resource stored outside the tool result.
//
// Wraps {@link ContentRef} for lazy-loading large results.
type ToolResultResourceContent struct {
	// Content URI
	Uri URI `json:"uri"`
	// Approximate size in bytes
	SizeHint *int64 `json:"sizeHint,omitempty"`
	// Content MIME type
	ContentType *string `json:"contentType,omitempty"`
	// Content nonce
	Nonce *string               `json:"nonce,omitempty"`
	Type  ToolResultContentType `json:"type"`
}

// Describes a file modification performed by a tool.
type ToolResultFileEditContent struct {
	// The file state before the edit. Absent for file creations or for in-place file edits.
	Before *FileEditSide `json:"before,omitempty"`
	// The file state after the edit. Absent for file deletions.
	After *FileEditSide `json:"after,omitempty"`
	// Optional diff display metadata
	Diff *FileEditDiffStats    `json:"diff,omitempty"`
	Type ToolResultContentType `json:"type"`
}

// A reference to a terminal whose output is relevant to this tool result.
//
// Clients can subscribe to the terminal's URI to stream its output in real
// time, providing live feedback while a tool is executing. The same URI
// remains subscribable for historical results: when the referenced resource's
// lifecycle is `exited`, subscribing returns an exited {@link TerminalState}
// containing the retained terminal content. Servers may reconstruct that state
// lazily and do not need to retain a live terminal process.
//
// When the command exits, {@link result} is filled in on the completed
// result, retaining the outcome for clients that did not subscribe. This
// records the command's exit, not the terminal's — the terminal may keep
// running afterwards.
type ToolResultTerminalContent struct {
	Type ToolResultContentType `json:"type"`
	// Terminal URI (subscribable for live or retained terminal state)
	Resource URI `json:"resource"`
	// Display title for the terminal content
	Title string `json:"title"`
	// Whether this terminal-style resource is backed by a pseudoterminal.
	// When `false`, output is plain text and clients do not need to parse
	// VT sequences.
	IsPty *bool `json:"isPty,omitempty"`
	// Outcome of the command, present once it has exited.
	Result *TerminalCommandResult `json:"result,omitempty"`
}

// A reference, embedded in a tool result, to a worker chat spawned by the tool
// call (a sub-agent delegation), referenced by a chat URI (`ahp-chat:/...`).
//
// This is the spawning tool call's forward view of the worker. The worker chat
// records the same edge in reverse via its {@link ChatOrigin} (`kind: 'tool'`),
// whose `toolCallId` identifies the tool call that emitted this content.
type ToolResultSubagentContent struct {
	Type ToolResultContentType `json:"type"`
	// Worker chat URI (subscribable for full chat state)
	Resource URI `json:"resource"`
	// Display title for the subagent
	Title string `json:"title"`
	// Internal agent name
	AgentName *string `json:"agentName,omitempty"`
	// Human-readable description of the subagent's task
	Description *string `json:"description,omitempty"`
}

// Container is being loaded by the host.
type CustomizationLoadingState struct {
	Kind CustomizationLoadStatus `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *CustomizationLoadingState) UnmarshalJSON(data []byte) error {
	type wire CustomizationLoadingState
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind")
}

func (v CustomizationLoadingState) MarshalJSON() ([]byte, error) {
	type wire CustomizationLoadingState
	return marshalWithExtra(wire(v), v.Extra, "kind")
}

// Container loaded successfully.
type CustomizationLoadedState struct {
	Kind CustomizationLoadStatus `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *CustomizationLoadedState) UnmarshalJSON(data []byte) error {
	type wire CustomizationLoadedState
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind")
}

func (v CustomizationLoadedState) MarshalJSON() ([]byte, error) {
	type wire CustomizationLoadedState
	return marshalWithExtra(wire(v), v.Extra, "kind")
}

// Container partially loaded but has warnings.
type CustomizationDegradedState struct {
	Kind CustomizationLoadStatus `json:"kind"`
	// Human-readable description of the warning.
	Message string `json:"message"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *CustomizationDegradedState) UnmarshalJSON(data []byte) error {
	type wire CustomizationDegradedState
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "message")
}

func (v CustomizationDegradedState) MarshalJSON() ([]byte, error) {
	type wire CustomizationDegradedState
	return marshalWithExtra(wire(v), v.Extra, "kind", "message")
}

// Container failed to load.
type CustomizationErrorState struct {
	Kind CustomizationLoadStatus `json:"kind"`
	// Human-readable error message.
	Message string `json:"message"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *CustomizationErrorState) UnmarshalJSON(data []byte) error {
	type wire CustomizationErrorState
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "message")
}

func (v CustomizationErrorState) MarshalJSON() ([]byte, error) {
	type wire CustomizationErrorState
	return marshalWithExtra(wire(v), v.Extra, "kind", "message")
}

// An [Open Plugins](https://open-plugins.com/) plugin.
type PluginCustomization struct {
	// Session-unique opaque identifier. Used by every action that targets a
	// specific customization. Minted by whoever publishes the customization
	// (typically the agent host).
	Id string `json:"id"`
	// Source URI for this customization. A plugin URL, a file URI, or a
	// directory URI.
	//
	// For declarations that live inside a larger file — e.g. an MCP
	// server declared inline in a `plugins.json` manifest — `uri` points
	// to the containing file and {@link CustomizationBase.range | `range`}
	// narrows it to the declaration's span.
	Uri URI `json:"uri"`
	// Human-readable name.
	Name string `json:"name"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// Optional span within {@link CustomizationBase.uri | `uri`} when this
	// customization is a subset of a larger file (for example, one entry
	// in an inline `mcpServers` block of a `plugins.json` manifest).
	// Absent when the customization covers the whole resource.
	Range *TextRange `json:"range,omitempty"`
	// Additional provider-specific metadata for this customization.
	//
	// Mirrors the MCP `_meta` convention. Optional and opaque to the
	// protocol; producers and consumers agree on its contents
	// out-of-band.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// `clientId` of the client that contributed this container. Absent for
	// server-originated entries.
	ClientId *string `json:"clientId,omitempty"`
	// Host-reported load state. Absent means the host has not yet reported
	// a load state for this container.
	Load *CustomizationLoadState `json:"load,omitempty"`
	// Children discovered inside this container.
	//
	// Absent means the host has not parsed this container yet. An empty
	// array means the host parsed the container and it contributes
	// nothing.
	Children []ChildCustomization `json:"children,omitempty"`
	Type     CustomizationType    `json:"type"`
	// Explicit enablement decisions. See {@link McpServerCustomization.enablement}.
	Enablement []CustomizationEnablement `json:"enablement,omitempty"`
	// Version of the plugin, sourced from the
	// [Open Plugins](https://open-plugins.com/) manifest's optional
	// `version` field (semver, e.g. `"1.2.0"`). Absent when the manifest
	// declares no version — the field is optional there — or the source
	// has no version concept. Provenance / display only: the host neither
	// parses nor enforces it.
	Version *string `json:"version,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *PluginCustomization) UnmarshalJSON(data []byte) error {
	type wire PluginCustomization
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "uri", "name", "icons", "range", "_meta", "clientId", "load", "children", "type", "enablement", "version")
}

func (v PluginCustomization) MarshalJSON() ([]byte, error) {
	type wire PluginCustomization
	return marshalWithExtra(wire(v), v.Extra, "id", "uri", "name", "icons", "range", "_meta", "clientId", "load", "children", "type", "enablement", "version")
}

// A {@link PluginCustomization} as published by a client. Extends the
// server-facing shape with an opaque `nonce` so the host can detect when
// the client's view of a plugin has changed and re-parse only as needed.
//
// Clients SHOULD include a `nonce`. Server-side fields like
// {@link ContainerCustomizationBase.children | `children`} and
// {@link ContainerCustomizationBase.load | `load`} are typically left
// absent on publication and populated by the host when the resolved
// plugin appears in {@link SessionState.customizations}.
type ClientPluginCustomization struct {
	// Session-unique opaque identifier. Used by every action that targets a
	// specific customization. Minted by whoever publishes the customization
	// (typically the agent host).
	Id string `json:"id"`
	// Source URI for this customization. A plugin URL, a file URI, or a
	// directory URI.
	//
	// For declarations that live inside a larger file — e.g. an MCP
	// server declared inline in a `plugins.json` manifest — `uri` points
	// to the containing file and {@link CustomizationBase.range | `range`}
	// narrows it to the declaration's span.
	Uri URI `json:"uri"`
	// Human-readable name.
	Name string `json:"name"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// Optional span within {@link CustomizationBase.uri | `uri`} when this
	// customization is a subset of a larger file (for example, one entry
	// in an inline `mcpServers` block of a `plugins.json` manifest).
	// Absent when the customization covers the whole resource.
	Range *TextRange `json:"range,omitempty"`
	// Additional provider-specific metadata for this customization.
	//
	// Mirrors the MCP `_meta` convention. Optional and opaque to the
	// protocol; producers and consumers agree on its contents
	// out-of-band.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// `clientId` of the client that contributed this container. Absent for
	// server-originated entries.
	ClientId *string `json:"clientId,omitempty"`
	// Host-reported load state. Absent means the host has not yet reported
	// a load state for this container.
	Load *CustomizationLoadState `json:"load,omitempty"`
	// Children discovered inside this container.
	//
	// Absent means the host has not parsed this container yet. An empty
	// array means the host parsed the container and it contributes
	// nothing.
	Children []ChildCustomization `json:"children,omitempty"`
	Type     CustomizationType    `json:"type"`
	// Explicit enablement decisions. See {@link McpServerCustomization.enablement}.
	Enablement []CustomizationEnablement `json:"enablement,omitempty"`
	// Version of the plugin, sourced from the
	// [Open Plugins](https://open-plugins.com/) manifest's optional
	// `version` field (semver, e.g. `"1.2.0"`). Absent when the manifest
	// declares no version — the field is optional there — or the source
	// has no version concept. Provenance / display only: the host neither
	// parses nor enforces it.
	Version *string `json:"version,omitempty"`
	// Opaque version token used by the host to detect changes.
	Nonce *string `json:"nonce,omitempty"`
	// Explicit enablement decisions for children this plugin contributes,
	// keyed by child name (for MCP servers, the server name as it appears in
	// the bundled `.mcp.json`).
	//
	// Bundled children are discovered by the host rather than published by the
	// client, so the client cannot attach `enablement` to them directly. This
	// carries the client's global decision for each one; the host applies it
	// under the child's durable key.
	ChildEnablement map[string][]CustomizationEnablement `json:"childEnablement,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *ClientPluginCustomization) UnmarshalJSON(data []byte) error {
	type wire ClientPluginCustomization
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "uri", "name", "icons", "range", "_meta", "clientId", "load", "children", "type", "enablement", "version", "nonce", "childEnablement")
}

func (v ClientPluginCustomization) MarshalJSON() ([]byte, error) {
	type wire ClientPluginCustomization
	return marshalWithExtra(wire(v), v.Extra, "id", "uri", "name", "icons", "range", "_meta", "clientId", "load", "children", "type", "enablement", "version", "nonce", "childEnablement")
}

// A directory the host watches for this session.
//
// Presence in the customization list signals that the host may discover
// customizations from this directory. When `writable` is `true`, clients
// MAY persist new customizations into the directory using
// [`resourceWrite`](/reference/common#resourcewrite); the host will
// then surface the resulting child via the customization actions.
//
// The directory may not yet exist on disk.
type DirectoryCustomization struct {
	// Session-unique opaque identifier. Used by every action that targets a
	// specific customization. Minted by whoever publishes the customization
	// (typically the agent host).
	Id string `json:"id"`
	// Source URI for this customization. A plugin URL, a file URI, or a
	// directory URI.
	//
	// For declarations that live inside a larger file — e.g. an MCP
	// server declared inline in a `plugins.json` manifest — `uri` points
	// to the containing file and {@link CustomizationBase.range | `range`}
	// narrows it to the declaration's span.
	Uri URI `json:"uri"`
	// Human-readable name.
	Name string `json:"name"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// Optional span within {@link CustomizationBase.uri | `uri`} when this
	// customization is a subset of a larger file (for example, one entry
	// in an inline `mcpServers` block of a `plugins.json` manifest).
	// Absent when the customization covers the whole resource.
	Range *TextRange `json:"range,omitempty"`
	// Additional provider-specific metadata for this customization.
	//
	// Mirrors the MCP `_meta` convention. Optional and opaque to the
	// protocol; producers and consumers agree on its contents
	// out-of-band.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// `clientId` of the client that contributed this container. Absent for
	// server-originated entries.
	ClientId *string `json:"clientId,omitempty"`
	// Host-reported load state. Absent means the host has not yet reported
	// a load state for this container.
	Load *CustomizationLoadState `json:"load,omitempty"`
	// Children discovered inside this container.
	//
	// Absent means the host has not parsed this container yet. An empty
	// array means the host parsed the container and it contributes
	// nothing.
	Children []ChildCustomization `json:"children,omitempty"`
	Type     CustomizationType    `json:"type"`
	// Whether this container is currently enabled.
	Enabled bool `json:"enabled"`
	// Which child customization type this directory holds.
	Contents CustomizationType `json:"contents"`
	// Whether clients may write into this directory.
	Writable bool `json:"writable"`
}

// A custom agent contributed by a plugin or directory.
//
// Mirrors the [Open Plugins agent](https://open-plugins.com/agent-builders/components/agents)
// format: a markdown file with YAML frontmatter, where the body is the
// agent's system prompt.
type AgentCustomization struct {
	// Session-unique opaque identifier. Used by every action that targets a
	// specific customization. Minted by whoever publishes the customization
	// (typically the agent host).
	Id string `json:"id"`
	// Source URI for this customization. A plugin URL, a file URI, or a
	// directory URI.
	//
	// For declarations that live inside a larger file — e.g. an MCP
	// server declared inline in a `plugins.json` manifest — `uri` points
	// to the containing file and {@link CustomizationBase.range | `range`}
	// narrows it to the declaration's span.
	Uri URI `json:"uri"`
	// Human-readable name.
	Name string `json:"name"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// Optional span within {@link CustomizationBase.uri | `uri`} when this
	// customization is a subset of a larger file (for example, one entry
	// in an inline `mcpServers` block of a `plugins.json` manifest).
	// Absent when the customization covers the whole resource.
	Range *TextRange `json:"range,omitempty"`
	// Additional provider-specific metadata for this customization.
	//
	// Mirrors the MCP `_meta` convention. Optional and opaque to the
	// protocol; producers and consumers agree on its contents
	// out-of-band.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Whether this child is individually enabled. Absent means enabled, so a
	// producer only needs to set it to surface a child that exists but is
	// turned off on its own.
	//
	// This flag is independent of the parent container's: the **effective**
	// enabled state of a plugin child is the plugin's derived enabled value and
	// `(child.enabled ?? true)`, so a disabled plugin disables every child
	// regardless of each child's own flag. A directory child instead uses the
	// directory's `enabled` value and its own flag. An MCP-served skill uses the
	// server's effective enabled value and its own flag.
	//
	// A child is turned on or off by id with
	// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
	Enabled *bool             `json:"enabled,omitempty"`
	Type    CustomizationType `json:"type"`
	// Short description of what the agent specializes in and when to
	// invoke it. Sourced from the agent file's frontmatter `description`.
	Description *string `json:"description,omitempty"`
	// Model the agent is pinned to, sourced from the agent file's
	// frontmatter `model`. Absent means the agent inherits the session's
	// default model.
	Model *string `json:"model,omitempty"`
	// Allowlist of tool names the agent is scoped to, sourced from the
	// agent file's frontmatter `tools`. A non-empty list restricts the
	// agent to exactly those tools. Absent — or an empty list — imposes no
	// restriction beyond the session default: the agent may use any
	// available tool. Producers express "no restriction" by omitting the
	// field rather than sending an empty array, so an empty list carries no
	// meaning distinct from absence.
	Tools []string `json:"tools,omitempty"`
	// When `true`, the agent will not auto-delegate to this custom agent
	// as a sub-agent; it can only be selected by the user. Absent or
	// `false` means the agent may delegate to it.
	DisableModelInvocation *bool `json:"disableModelInvocation,omitempty"`
	// When `true`, the user cannot select this custom agent (for example,
	// in a picker); it remains available for the agent to auto-delegate
	// to. Absent or `false` means the user may select it.
	DisableUserInvocation *bool `json:"disableUserInvocation,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AgentCustomization) UnmarshalJSON(data []byte) error {
	type wire AgentCustomization
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type", "description", "model", "tools", "disableModelInvocation", "disableUserInvocation")
}

func (v AgentCustomization) MarshalJSON() ([]byte, error) {
	type wire AgentCustomization
	return marshalWithExtra(wire(v), v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type", "description", "model", "tools", "disableModelInvocation", "disableUserInvocation")
}

// A skill contributed by a plugin, directory, or MCP server.
//
// Covers both [Open Plugins skill formats](https://open-plugins.com/agent-builders/components/skills)
// — the `skills/` directory layout (one subdirectory per skill, each with
// a `SKILL.md`) and the flatter `commands/` directory of slash-command
// skills.
type SkillCustomization struct {
	// Session-unique opaque identifier. Used by every action that targets a
	// specific customization. Minted by whoever publishes the customization
	// (typically the agent host).
	Id string `json:"id"`
	// Source URI for this customization. A plugin URL, a file URI, or a
	// directory URI.
	//
	// For declarations that live inside a larger file — e.g. an MCP
	// server declared inline in a `plugins.json` manifest — `uri` points
	// to the containing file and {@link CustomizationBase.range | `range`}
	// narrows it to the declaration's span.
	Uri URI `json:"uri"`
	// Human-readable name.
	Name string `json:"name"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// Optional span within {@link CustomizationBase.uri | `uri`} when this
	// customization is a subset of a larger file (for example, one entry
	// in an inline `mcpServers` block of a `plugins.json` manifest).
	// Absent when the customization covers the whole resource.
	Range *TextRange `json:"range,omitempty"`
	// Additional provider-specific metadata for this customization.
	//
	// Mirrors the MCP `_meta` convention. Optional and opaque to the
	// protocol; producers and consumers agree on its contents
	// out-of-band.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Whether this child is individually enabled. Absent means enabled, so a
	// producer only needs to set it to surface a child that exists but is
	// turned off on its own.
	//
	// This flag is independent of the parent container's: the **effective**
	// enabled state of a plugin child is the plugin's derived enabled value and
	// `(child.enabled ?? true)`, so a disabled plugin disables every child
	// regardless of each child's own flag. A directory child instead uses the
	// directory's `enabled` value and its own flag. An MCP-served skill uses the
	// server's effective enabled value and its own flag.
	//
	// A child is turned on or off by id with
	// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
	Enabled *bool             `json:"enabled,omitempty"`
	Type    CustomizationType `json:"type"`
	// Short description used for help text and auto-invocation matching.
	// Sourced from the skill's frontmatter `description`.
	Description *string `json:"description,omitempty"`
	// When `true`, only the user can invoke this skill — the agent will not
	// auto-invoke it. Sourced from the command skill's frontmatter
	// `disable-model-invocation` flag.
	DisableModelInvocation *bool `json:"disableModelInvocation,omitempty"`
	// When `true`, the user cannot directly invoke this skill (for example,
	// as a slash command); it remains available for the agent to
	// auto-invoke. Absent or `false` means the user may invoke it.
	DisableUserInvocation *bool `json:"disableUserInvocation,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *SkillCustomization) UnmarshalJSON(data []byte) error {
	type wire SkillCustomization
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type", "description", "disableModelInvocation", "disableUserInvocation")
}

func (v SkillCustomization) MarshalJSON() ([]byte, error) {
	type wire SkillCustomization
	return marshalWithExtra(wire(v), v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type", "description", "disableModelInvocation", "disableUserInvocation")
}

// A prompt contributed by a plugin or directory.
type PromptCustomization struct {
	// Session-unique opaque identifier. Used by every action that targets a
	// specific customization. Minted by whoever publishes the customization
	// (typically the agent host).
	Id string `json:"id"`
	// Source URI for this customization. A plugin URL, a file URI, or a
	// directory URI.
	//
	// For declarations that live inside a larger file — e.g. an MCP
	// server declared inline in a `plugins.json` manifest — `uri` points
	// to the containing file and {@link CustomizationBase.range | `range`}
	// narrows it to the declaration's span.
	Uri URI `json:"uri"`
	// Human-readable name.
	Name string `json:"name"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// Optional span within {@link CustomizationBase.uri | `uri`} when this
	// customization is a subset of a larger file (for example, one entry
	// in an inline `mcpServers` block of a `plugins.json` manifest).
	// Absent when the customization covers the whole resource.
	Range *TextRange `json:"range,omitempty"`
	// Additional provider-specific metadata for this customization.
	//
	// Mirrors the MCP `_meta` convention. Optional and opaque to the
	// protocol; producers and consumers agree on its contents
	// out-of-band.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Whether this child is individually enabled. Absent means enabled, so a
	// producer only needs to set it to surface a child that exists but is
	// turned off on its own.
	//
	// This flag is independent of the parent container's: the **effective**
	// enabled state of a plugin child is the plugin's derived enabled value and
	// `(child.enabled ?? true)`, so a disabled plugin disables every child
	// regardless of each child's own flag. A directory child instead uses the
	// directory's `enabled` value and its own flag. An MCP-served skill uses the
	// server's effective enabled value and its own flag.
	//
	// A child is turned on or off by id with
	// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
	Enabled *bool             `json:"enabled,omitempty"`
	Type    CustomizationType `json:"type"`
	// Short description of what the prompt does.
	Description *string `json:"description,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *PromptCustomization) UnmarshalJSON(data []byte) error {
	type wire PromptCustomization
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type", "description")
}

func (v PromptCustomization) MarshalJSON() ([]byte, error) {
	type wire PromptCustomization
	return marshalWithExtra(wire(v), v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type", "description")
}

// A rule contributed by a plugin or directory.
//
// Mirrors the [Open Plugins rule](https://open-plugins.com/agent-builders/components/rules)
// format: a markdown file (e.g. `.mdc`) whose body is injected into
// context while the rule is active. This type also covers tool-specific
// "instruction" formats (e.g. VS Code Copilot's
// `.github/instructions/*.md`), which differ only in naming — they
// share the same semantics of `description`, optional always-on
// activation, and optional glob scoping.
type RuleCustomization struct {
	// Session-unique opaque identifier. Used by every action that targets a
	// specific customization. Minted by whoever publishes the customization
	// (typically the agent host).
	Id string `json:"id"`
	// Source URI for this customization. A plugin URL, a file URI, or a
	// directory URI.
	//
	// For declarations that live inside a larger file — e.g. an MCP
	// server declared inline in a `plugins.json` manifest — `uri` points
	// to the containing file and {@link CustomizationBase.range | `range`}
	// narrows it to the declaration's span.
	Uri URI `json:"uri"`
	// Human-readable name.
	Name string `json:"name"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// Optional span within {@link CustomizationBase.uri | `uri`} when this
	// customization is a subset of a larger file (for example, one entry
	// in an inline `mcpServers` block of a `plugins.json` manifest).
	// Absent when the customization covers the whole resource.
	Range *TextRange `json:"range,omitempty"`
	// Additional provider-specific metadata for this customization.
	//
	// Mirrors the MCP `_meta` convention. Optional and opaque to the
	// protocol; producers and consumers agree on its contents
	// out-of-band.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Whether this child is individually enabled. Absent means enabled, so a
	// producer only needs to set it to surface a child that exists but is
	// turned off on its own.
	//
	// This flag is independent of the parent container's: the **effective**
	// enabled state of a plugin child is the plugin's derived enabled value and
	// `(child.enabled ?? true)`, so a disabled plugin disables every child
	// regardless of each child's own flag. A directory child instead uses the
	// directory's `enabled` value and its own flag. An MCP-served skill uses the
	// server's effective enabled value and its own flag.
	//
	// A child is turned on or off by id with
	// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
	Enabled *bool             `json:"enabled,omitempty"`
	Type    CustomizationType `json:"type"`
	// Description of what the rule enforces.
	Description *string `json:"description,omitempty"`
	// When `true`, the rule is always active (subject to `globs` if any).
	// When `false` or absent, the agent or user decides whether to apply
	// the rule.
	AlwaysApply *bool `json:"alwaysApply,omitempty"`
	// Glob patterns the rule applies to. When present, the rule is only
	// active for matching files.
	Globs []string `json:"globs,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *RuleCustomization) UnmarshalJSON(data []byte) error {
	type wire RuleCustomization
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type", "description", "alwaysApply", "globs")
}

func (v RuleCustomization) MarshalJSON() ([]byte, error) {
	type wire RuleCustomization
	return marshalWithExtra(wire(v), v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type", "description", "alwaysApply", "globs")
}

// A hook manifest contributed by a plugin or directory.
type HookCustomization struct {
	// Session-unique opaque identifier. Used by every action that targets a
	// specific customization. Minted by whoever publishes the customization
	// (typically the agent host).
	Id string `json:"id"`
	// Source URI for this customization. A plugin URL, a file URI, or a
	// directory URI.
	//
	// For declarations that live inside a larger file — e.g. an MCP
	// server declared inline in a `plugins.json` manifest — `uri` points
	// to the containing file and {@link CustomizationBase.range | `range`}
	// narrows it to the declaration's span.
	Uri URI `json:"uri"`
	// Human-readable name.
	Name string `json:"name"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// Optional span within {@link CustomizationBase.uri | `uri`} when this
	// customization is a subset of a larger file (for example, one entry
	// in an inline `mcpServers` block of a `plugins.json` manifest).
	// Absent when the customization covers the whole resource.
	Range *TextRange `json:"range,omitempty"`
	// Additional provider-specific metadata for this customization.
	//
	// Mirrors the MCP `_meta` convention. Optional and opaque to the
	// protocol; producers and consumers agree on its contents
	// out-of-band.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Whether this child is individually enabled. Absent means enabled, so a
	// producer only needs to set it to surface a child that exists but is
	// turned off on its own.
	//
	// This flag is independent of the parent container's: the **effective**
	// enabled state of a plugin child is the plugin's derived enabled value and
	// `(child.enabled ?? true)`, so a disabled plugin disables every child
	// regardless of each child's own flag. A directory child instead uses the
	// directory's `enabled` value and its own flag. An MCP-served skill uses the
	// server's effective enabled value and its own flag.
	//
	// A child is turned on or off by id with
	// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
	Enabled *bool             `json:"enabled,omitempty"`
	Type    CustomizationType `json:"type"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *HookCustomization) UnmarshalJSON(data []byte) error {
	type wire HookCustomization
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type")
}

func (v HookCustomization) MarshalJSON() ([]byte, error) {
	type wire HookCustomization
	return marshalWithExtra(wire(v), v.Extra, "id", "uri", "name", "icons", "range", "_meta", "enabled", "type")
}

// An MCP server contributed by a plugin or directory.
//
// When the server is declared inline in the containing plugin manifest,
// `uri` points at the manifest file and
// {@link CustomizationBase.range | `range`} narrows it to the
// declaration's span.
//
// The MCP server customization also reflects its current status.
type McpServerCustomization struct {
	// Session-unique opaque identifier. Used by every action that targets a
	// specific customization. Minted by whoever publishes the customization
	// (typically the agent host).
	Id string `json:"id"`
	// Source URI for this customization. A plugin URL, a file URI, or a
	// directory URI.
	//
	// For declarations that live inside a larger file — e.g. an MCP
	// server declared inline in a `plugins.json` manifest — `uri` points
	// to the containing file and {@link CustomizationBase.range | `range`}
	// narrows it to the declaration's span.
	Uri URI `json:"uri"`
	// Human-readable name.
	Name string `json:"name"`
	// Icons for UI display.
	Icons []Icon `json:"icons,omitempty"`
	// Optional span within {@link CustomizationBase.uri | `uri`} when this
	// customization is a subset of a larger file (for example, one entry
	// in an inline `mcpServers` block of a `plugins.json` manifest).
	// Absent when the customization covers the whole resource.
	Range *TextRange `json:"range,omitempty"`
	// Additional provider-specific metadata for this customization.
	//
	// Mirrors the MCP `_meta` convention. Optional and opaque to the
	// protocol; producers and consumers agree on its contents
	// out-of-band.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	Type CustomizationType          `json:"type"`
	// Explicit enablement decisions for this customization, one entry per scope
	// that has one. This is a wire contract: producers MUST publish entries
	// sorted by descending specificity (Session, Workspace, then Global).
	// The agent host emits at most one Workspace entry, for the session's primary
	// working directory. Consumers MAY treat
	// `enablement[0]` as the decisive decision and
	// `enablement?.[0]?.enabled ?? true` as the effective enabled value. An
	// absent or empty array means no explicit decision exists, so the
	// customization is enabled by default.
	//
	// Flows in both directions. A client publishes this alongside a customization
	// to assert its global decision, which is authoritative for the Global scope;
	// a client always includes its global entry, even when enabled. The host
	// publishes the fully resolved set across all scopes, and consumers derive
	// the effective enabled value from that set.
	Enablement []CustomizationEnablement `json:"enablement,omitempty"`
	// Current lifecycle state of the MCP server.
	State McpServerState `json:"state"`
	// An `mcp://`-protocol channel the client uses to side-channel traffic
	// into the upstream MCP server itself. The channel is NOT a fresh raw MCP
	// connection: it piggybacks on the AHP transport
	// and skips the MCP `initialize` sequence.
	//
	// The agent host MAY only serve a subset of MCP on this
	// channel; the served subset is described by domain-specific
	// capabilities such as those in
	// {@link McpServerCustomizationApps.capabilities}.
	//
	// The channel URI SHOULD be stable across the server's lifetime, but
	// the agent host MAY change it (for example across a restart) and
	// MAY only expose it while the server is in
	// {@link McpServerStatus.Ready | `Ready`}. Absence means no
	// side-channel is currently available.
	Channel *URI `json:"channel,omitempty"`
	// MCP App support. This property SHOULD be advertised for MCP servers
	// which support apps.
	McpApp *McpServerCustomizationApps `json:"mcpApp,omitempty"`
	// Skills served by this MCP server, for example through the MCP skills
	// extension (SEP-2640).
	//
	// Absent means the host has not discovered skills for this server, or
	// does not support MCP-served skills. An empty array means the server
	// was queried and serves none.
	//
	// A skill's effective enabled state is the server's effective enabled
	// value and `(skill.enabled ?? true)`. A skill is turned on or off by id
	// with [`session/customizationToggled`](/reference/session#sessioncustomizationtoggledaction).
	Children []SkillCustomization `json:"children,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *McpServerCustomization) UnmarshalJSON(data []byte) error {
	type wire McpServerCustomization
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "uri", "name", "icons", "range", "_meta", "type", "enablement", "state", "channel", "mcpApp", "children")
}

func (v McpServerCustomization) MarshalJSON() ([]byte, error) {
	type wire McpServerCustomization
	return marshalWithExtra(wire(v), v.Extra, "id", "uri", "name", "icons", "range", "_meta", "type", "enablement", "state", "channel", "mcpApp", "children")
}

// Information from the agent host needed to render MCP Apps served
// by this MCP server.
type McpServerCustomizationApps struct {
	// The subset of MCP App
	// [`HostCapabilities`](https://github.com/modelcontextprotocol/ext-apps/blob/main/specification/draft/apps.mdx)
	// the AHP host can satisfy for Views backed by this server. The
	// client feeds these straight through into the `hostCapabilities` of
	// the `ui/initialize` response delivered to the View.
	Capabilities AhpMcpUiHostCapabilities `json:"capabilities"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *McpServerCustomizationApps) UnmarshalJSON(data []byte) error {
	type wire McpServerCustomizationApps
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "capabilities")
}

func (v McpServerCustomizationApps) MarshalJSON() ([]byte, error) {
	type wire McpServerCustomizationApps
	return marshalWithExtra(wire(v), v.Extra, "capabilities")
}

// The subset of MCP App
// [`HostCapabilities`](https://github.com/modelcontextprotocol/ext-apps/blob/main/specification/draft/apps.mdx)
// an AHP host can derive from the upstream MCP server (and from AHP's own
// forwarding plumbing). Advertised on
// {@link McpServerCustomizationApps.capabilities} so clients can pass it
// through into the `hostCapabilities` of the `ui/initialize` response
// delivered to an MCP App View.
//
// Field names mirror the MCP Apps spec exactly, so the AHP-side producer
// can pass them straight through into the `hostCapabilities` of the
// `ui/initialize` response delivered to the View.
//
// Capabilities outside this set (`openLinks`, `downloadFile`, `sandbox`,
// `experimental`) are decided locally by whichever AHP client renders the
// View and are NOT part of this AHP-level advertisement — only the
// server-derived subset is.
//
// An agent host MUST only advertise a capability when it actually accepts the
// corresponding methods/notifications on the `mcp://` channel:
//
//   - {@link serverTools}: host proxies `tools/list` and `tools/call` to
//     the MCP server. When `listChanged` is `true`, the host also forwards
//     `notifications/tools/list_changed`.
//   - {@link serverResources}: host proxies `resources/read`,
//     `resources/list`, and `resources/templates/list` to the MCP server.
//     When `listChanged` is `true`, the host also forwards
//     `notifications/resources/list_changed`.
//   - {@link logging}: host accepts `notifications/message` log entries
//     from the App and forwards them via `mcpNotification` (and forwards
//     `logging/setLevel` calls to the server).
//   - {@link sampling}: host serves `sampling/createMessage` via
//     `mcpMethodCall`. When `sampling.tools` is present, the host also
//     accepts SEP-1577 `tools` / `toolChoice` / `tool_use` content blocks
//     inside `CreateMessageRequest`.
type AhpMcpUiHostCapabilities struct {
	// Producer proxies the MCP `tools/*` methods to the upstream server.
	ServerTools *json.RawMessage `json:"serverTools,omitempty"`
	// Producer proxies the MCP `resources/*` methods to the upstream server.
	ServerResources *json.RawMessage `json:"serverResources,omitempty"`
	// Producer accepts `notifications/message` log entries from the App via `mcpNotification`.
	Logging *map[string]json.RawMessage `json:"logging,omitempty"`
	// Producer serves `sampling/createMessage` via `mcpMethodCall`.
	Sampling *json.RawMessage `json:"sampling,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AhpMcpUiHostCapabilities) UnmarshalJSON(data []byte) error {
	type wire AhpMcpUiHostCapabilities
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "serverTools", "serverResources", "logging", "sampling")
}

func (v AhpMcpUiHostCapabilities) MarshalJSON() ([]byte, error) {
	type wire AhpMcpUiHostCapabilities
	return marshalWithExtra(wire(v), v.Extra, "serverTools", "serverResources", "logging", "sampling")
}

// Server is registered with the host but has not yet started.
type McpServerStartingState struct {
	Kind McpServerStatus `json:"kind"`
	// Hosts SHOULD set this to `true` when this server's startup will hold back
	// the processing of new messages (for example, the next turn) while the
	// server's contributions — such as its tools — are discovered.
	//
	// Clients MAY dispatch
	// {@link SessionMcpServerBackgroundRequestedAction | `session/mcpServerBackgroundRequested`}
	// through an appropriate affordance to ask the host to background the
	// startup.
	Blocking *bool `json:"blocking,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *McpServerStartingState) UnmarshalJSON(data []byte) error {
	type wire McpServerStartingState
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "blocking")
}

func (v McpServerStartingState) MarshalJSON() ([]byte, error) {
	type wire McpServerStartingState
	return marshalWithExtra(wire(v), v.Extra, "kind", "blocking")
}

// Server is running and serving requests.
type McpServerReadyState struct {
	Kind McpServerStatus `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *McpServerReadyState) UnmarshalJSON(data []byte) error {
	type wire McpServerReadyState
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind")
}

func (v McpServerReadyState) MarshalJSON() ([]byte, error) {
	type wire McpServerReadyState
	return marshalWithExtra(wire(v), v.Extra, "kind")
}

// Server is reachable but cannot serve requests until the client
// authenticates. Mirrors the discovery flow defined by
// [RFC 9728](https://datatracker.ietf.org/doc/html/rfc9728)
// (Protected Resource Metadata) and the OAuth 2.1 / RFC 6750 challenge
// semantics required by the MCP authorization spec.
//
// Clients react to this state by calling the existing `authenticate`
// command with the {@link ProtectedResourceMetadata.resource | resource}
// carried here. There is **no** `notify/authRequired` notification for
// MCP servers — the action stream is the single source of truth.
//
// When the transition is triggered by a request issued during a turn
// — most commonly
// {@link McpAuthRequiredReason.InsufficientScope | `InsufficientScope`}
// surfacing mid-tool-call — the host SHOULD also raise
// {@link SessionStatus.InputNeeded} on the session so the block is
// visible at the summary level. Clients SHOULD watch this status on
// any MCP server backing a running tool call and surface an explicit
// affordance (e.g. a "grant additional access" prompt) tied to that
// tool call, rather than relying on the user to notice the
// customization’s status badge.
type McpServerAuthRequiredState struct {
	// Why authentication is required.
	Reason McpAuthRequiredReason `json:"reason"`
	// Pre-registered OAuth client to use for authorization. When present, clients
	// MUST use these credentials instead of dynamic client registration.
	OauthClient *McpOAuthClient `json:"oauthClient,omitempty"`
	// RFC 9728 Protected Resource Metadata. The `resource` field is the
	// canonical MCP server URI per RFC 8707, used as the OAuth `resource`
	// indicator. `authorization_servers` is REQUIRED by the MCP
	// authorization spec.
	Resource ProtectedResourceMetadata `json:"resource"`
	// Scopes required for the current challenge, parsed from the
	// `WWW-Authenticate: Bearer scope="…"` header (or `scopes_supported`
	// fallback). Authoritative for the next authorization request — clients
	// MUST NOT assume any subset/superset relationship to
	// `resource.scopes_supported`.
	RequiredScopes []string `json:"requiredScopes,omitempty"`
	// Human-readable hint, typically from the OAuth `error_description`.
	Description *string         `json:"description,omitempty"`
	Kind        McpServerStatus `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *McpServerAuthRequiredState) UnmarshalJSON(data []byte) error {
	type wire McpServerAuthRequiredState
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "reason", "oauthClient", "resource", "requiredScopes", "description", "kind")
}

func (v McpServerAuthRequiredState) MarshalJSON() ([]byte, error) {
	type wire McpServerAuthRequiredState
	return marshalWithExtra(wire(v), v.Extra, "reason", "oauthClient", "resource", "requiredScopes", "description", "kind")
}

// Server failed to start, crashed, or otherwise transitioned to a
// non-recoverable error. Use {@link McpServerStatus.AuthRequired}
// for authentication failures.
type McpServerErrorState struct {
	Kind McpServerStatus `json:"kind"`
	// Error details.
	Error ErrorInfo `json:"error"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *McpServerErrorState) UnmarshalJSON(data []byte) error {
	type wire McpServerErrorState
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "error")
}

func (v McpServerErrorState) MarshalJSON() ([]byte, error) {
	type wire McpServerErrorState
	return marshalWithExtra(wire(v), v.Extra, "kind", "error")
}

// Server has been shut down. The host MAY remove the server from the
// session entirely shortly after this state.
type McpServerStoppedState struct {
	Kind McpServerStatus `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *McpServerStoppedState) UnmarshalJSON(data []byte) error {
	type wire McpServerStoppedState
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind")
}

func (v McpServerStoppedState) MarshalJSON() ([]byte, error) {
	type wire McpServerStoppedState
	return marshalWithExtra(wire(v), v.Extra, "kind")
}

// A pre-registered OAuth client that clients use instead of dynamic client
// registration when resolving an MCP authentication challenge.
type McpOAuthClient struct {
	// OAuth client identifier registered with the authorization server.
	ClientId string `json:"clientId"`
	// OAuth client secret for a confidential client. Absence means the client is
	// public and uses a secretless flow such as authorization code with PKCE.
	ClientSecret *string `json:"clientSecret,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *McpOAuthClient) UnmarshalJSON(data []byte) error {
	type wire McpOAuthClient
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "clientId", "clientSecret")
}

func (v McpOAuthClient) MarshalJSON() ([]byte, error) {
	type wire McpOAuthClient
	return marshalWithExtra(wire(v), v.Extra, "clientId", "clientSecret")
}

// Reusable MCP authentication challenge — the RFC 9728 discovery info a
// client needs to obtain a token and push it via the `authenticate` command.
// Deliberately carries **no token**: this describes what is being asked for,
// never the bearer token itself.
//
// Shared by two independent state machines that describe the same OAuth
// challenge from different vantage points:
//
//   - {@link McpServerAuthRequiredState} — the MCP server itself cannot serve
//     *any* request until the client authenticates.
//   - {@link ToolCallAuthRequiredState} — a specific in-flight tool call is
//     paused pending authentication (typically
//     {@link McpAuthRequiredReason.InsufficientScope} step-up auth
//     mid-execution). The server state and the tool-call state remain
//     separate on purpose: the server saying "I need auth" and a tool
//     invocation saying "I am waiting on that auth" are different facts that
//     can be true independently.
type McpAuthRequirement struct {
	// Why authentication is required.
	Reason McpAuthRequiredReason `json:"reason"`
	// Pre-registered OAuth client to use for authorization. When present, clients
	// MUST use these credentials instead of dynamic client registration.
	OauthClient *McpOAuthClient `json:"oauthClient,omitempty"`
	// RFC 9728 Protected Resource Metadata. The `resource` field is the
	// canonical MCP server URI per RFC 8707, used as the OAuth `resource`
	// indicator. `authorization_servers` is REQUIRED by the MCP
	// authorization spec.
	Resource ProtectedResourceMetadata `json:"resource"`
	// Scopes required for the current challenge, parsed from the
	// `WWW-Authenticate: Bearer scope="…"` header (or `scopes_supported`
	// fallback). Authoritative for the next authorization request — clients
	// MUST NOT assume any subset/superset relationship to
	// `resource.scopes_supported`.
	RequiredScopes []string `json:"requiredScopes,omitempty"`
	// Human-readable hint, typically from the OAuth `error_description`.
	Description *string `json:"description,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *McpAuthRequirement) UnmarshalJSON(data []byte) error {
	type wire McpAuthRequirement
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "reason", "oauthClient", "resource", "requiredScopes", "description")
}

func (v McpAuthRequirement) MarshalJSON() ([]byte, error) {
	type wire McpAuthRequirement
	return marshalWithExtra(wire(v), v.Extra, "reason", "oauthClient", "resource", "requiredScopes", "description")
}

type ToolCallClientContributor struct {
	Kind ToolCallContributorKind `json:"kind"`
	// If this tool is provided by a client, the `clientId` of the owning client.
	// Absent for server-side tools.
	//
	// When set, the identified client is responsible for executing the tool and
	// dispatching `chat/toolCallComplete` with the result.
	ClientId string `json:"clientId"`
}

type ToolCallMcpContributor struct {
	Kind ToolCallContributorKind `json:"kind"`
	// Customization ID of the corresponding MCP server in {@link SessionState.customizations}.
	CustomizationId string `json:"customizationId"`
}

type FileEditSide struct {
	// URI of the file on this side of the edit
	Uri URI `json:"uri"`
	// Reference to the file content on this side of the edit
	Content ContentRef `json:"content"`
}

type FileEditDiffStats struct {
	// Number of items added (e.g., lines for text files, cells for notebooks)
	Added *int64 `json:"added,omitempty"`
	// Number of items removed (e.g., lines for text files, cells for notebooks)
	Removed *int64 `json:"removed,omitempty"`
}

// Describes a file modification with before/after state and diff metadata.
//
// Supports creates (only `after`), deletes (only `before`), renames/moves
// (different `uri` in `before` and `after`), and edits (same `uri`, different content).
type FileEdit struct {
	// The file state before the edit. Absent for file creations or for in-place file edits.
	Before *FileEditSide `json:"before,omitempty"`
	// The file state after the edit. Absent for file deletions.
	After *FileEditSide `json:"after,omitempty"`
	// Optional diff display metadata
	Diff *FileEditDiffStats `json:"diff,omitempty"`
}

type FileEditCollection struct {
	Items []FileEdit `json:"items"`
}

// Outcome of a command run in a terminal-style tool, filled in on
// {@link ToolResultTerminalContent.result} once the command exits.
type TerminalCommandResult struct {
	// Exit code from the completed command, if reported by the runtime
	ExitCode *int64 `json:"exitCode,omitempty"`
	// Preview of the command's output, for clients that are not subscribed
	// to the terminal or that arrive after it is disposed. When `isPty` is
	// `true` the preview may contain VT sequences; when `false` it is plain
	// text.
	Preview *string `json:"preview,omitempty"`
	// Whether `preview` is known to be incomplete or truncated
	Truncated *bool `json:"truncated,omitempty"`
}

// Lightweight terminal metadata exposed on the root state.
type TerminalInfo struct {
	// Terminal URI (subscribable for full terminal state)
	Resource URI `json:"resource"`
	// Human-readable terminal title
	Title string `json:"title"`
	// Who currently holds this terminal
	Claim TerminalClaim `json:"claim"`
	// Current terminal process lifecycle.
	Lifecycle TerminalLifecycleState `json:"lifecycle"`
}

// A terminal claimed by a connected client.
type TerminalClientClaim struct {
	// Discriminant
	Kind TerminalClaimKind `json:"kind"`
	// The `clientId` of the claiming client
	ClientId string `json:"clientId"`
}

// A terminal claimed by a session, optionally scoped to a specific turn or tool call.
type TerminalSessionClaim struct {
	// Discriminant
	Kind TerminalClaimKind `json:"kind"`
	// Session URI that claimed the terminal
	Session URI `json:"session"`
	// Chat URI that claimed the terminal.
	Chat URI `json:"chat"`
	// Optional turn identifier within the chat.
	TurnId *string `json:"turnId,omitempty"`
	// Optional tool call identifier within the turn
	ToolCallId *string `json:"toolCallId,omitempty"`
}

// A terminal process that is still running.
type TerminalRunningLifecycleState struct {
	Status TerminalLifecycleStatus `json:"status"`
}

// A terminal process that has exited.
type TerminalExitedLifecycleState struct {
	Status TerminalLifecycleStatus `json:"status"`
	// Process exit code, if the runtime reported one.
	ExitCode *int64 `json:"exitCode,omitempty"`
}

// Full state for a single terminal, loaded when a client subscribes to the terminal's URI.
type TerminalState struct {
	// Human-readable terminal title
	Title string `json:"title"`
	// Current working directory of the terminal process
	Cwd *URI `json:"cwd,omitempty"`
	// Terminal width in columns
	Cols *int64 `json:"cols,omitempty"`
	// Terminal height in rows
	Rows *int64 `json:"rows,omitempty"`
	// Typed content parts, replacing the flat `content: string`.
	//
	// Naive consumers that only need the raw VT stream can reconstruct it with:
	//   `content.map(p => p.type === 'command' ? p.output : p.value).join('')`
	//
	// Consumers that need command boundaries can filter by part type.
	Content []TerminalContentPart `json:"content"`
	// Current terminal process lifecycle.
	Lifecycle TerminalLifecycleState `json:"lifecycle"`
	// Who currently holds this terminal
	Claim TerminalClaim `json:"claim"`
	// Whether this terminal emits `terminal/commandExecuted` and
	// `terminal/commandFinished` actions and populates `command`-typed parts.
	//
	// Clients MUST check this flag before relying on command detection.
	// Do NOT use the presence of a `command` part as a feature flag — parts
	// are absent in the normal idle state.
	SupportsCommandDetection *bool `json:"supportsCommandDetection,omitempty"`
	// Whether this terminal-style resource is backed by a pseudoterminal.
	// When `false`, output is plain text and clients do not need to parse
	// VT sequences.
	IsPty *bool `json:"isPty,omitempty"`
}

// Unstructured terminal output — content before, between, or after commands,
// or from terminals that do not support command detection.
type TerminalUnclassifiedPart struct {
	Type string `json:"type"`
	// Accumulated VT output. Appended to by `terminal/data` when no command is executing.
	Value string `json:"value"`
}

// A single command: its command line and the output it produced.
//
// While `isComplete` is false the command is still executing; `output` grows
// as `terminal/data` actions arrive. At `terminal/commandFinished` the part
// is mutated in-place with `isComplete: true` and the completion metadata.
type TerminalCommandPart struct {
	Type string `json:"type"`
	// Stable id matching the `commandId` on the corresponding
	// `terminal/commandExecuted` and `terminal/commandFinished` actions.
	CommandId string `json:"commandId"`
	// The command line submitted to the shell.
	CommandLine string `json:"commandLine"`
	// Accumulated VT output. Appended to by `terminal/data` while `isComplete`
	// is false. Shell integration escape sequences are stripped by the server.
	Output string `json:"output"`
	// Unix timestamp (ms) when execution started, as reported by the server.
	Timestamp int64 `json:"timestamp"`
	// Whether the command has finished.
	IsComplete bool `json:"isComplete"`
	// Shell exit code. Set at completion. `undefined` if unknown.
	ExitCode *int64 `json:"exitCode,omitempty"`
	// Wall-clock duration in milliseconds. Set at completion.
	DurationMs *int64 `json:"durationMs,omitempty"`
}

type UsageInfo struct {
	// Input tokens consumed
	InputTokens *int64 `json:"inputTokens,omitempty"`
	// Output tokens generated
	OutputTokens *int64 `json:"outputTokens,omitempty"`
	// Model used
	Model *string `json:"model,omitempty"`
	// Tokens read from cache
	CacheReadTokens *int64 `json:"cacheReadTokens,omitempty"`
	// Additional provider-specific metadata for this usage report.
	// Clients MAY look for well-known optional keys here to provide enhanced UI.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

type ErrorInfo struct {
	// Error type identifier. Hosts MAY send any value; clients treat one they
	// don't recognize as a generic failure. These values are well-known
	// wherever an `ErrorInfo` appears, including turn errors and model
	// responses:
	//
	// - `rateLimited`: the host or the provider is over a rate or capacity
	//   limit. Retry later, with backoff.
	// - `quotaExceeded`: the account's quota is used up. Don't retry until the
	//   user acts.
	// - `timeout`: the host's time limit passed. May retry.
	// - `invalidToolCall`: a model called a tool that wasn't offered, or with
	//   arguments that aren't a JSON object. May retry.
	ErrorType string `json:"errorType"`
	// The {@link AhpErrorCodes} value for this error, when one applies. For
	// example, a turn whose registered model source can't serve it ends with
	// `ModelSourceUnavailable`.
	//
	// Stability: 1.0 - Early development.
	ErrorCode *AhpErrorCode `json:"errorCode,omitempty"`
	// Human-readable error message
	Message string `json:"message"`
	// Stack trace
	Stack *string `json:"stack,omitempty"`
	// Additional provider-specific metadata for this error.
	// Clients MAY look for well-known optional keys here to provide enhanced UI
	// (e.g. a structured chat fetch error for richer, localized messaging).
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *ErrorInfo) UnmarshalJSON(data []byte) error {
	type wire ErrorInfo
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "errorType", "errorCode", "message", "stack", "_meta")
}

func (v ErrorInfo) MarshalJSON() ([]byte, error) {
	type wire ErrorInfo
	return marshalWithExtra(wire(v), v.Extra, "errorType", "errorCode", "message", "stack", "_meta")
}

// A point-in-time snapshot of a subscribed resource's state, returned by
// `initialize`, `reconnect`, and `subscribe`, or sent in `channel/snapshot`.
type Snapshot struct {
	// The subscribed channel URI (e.g. `ahp-root://`, `ahp-session:/<uuid>`, `ahp-chat:/<uuid>`, or `ahp-canvas:/<uuid>`)
	Resource URI `json:"resource"`
	// The current state of the resource. A channel with no state fields, such as a
	// telemetry channel, has an {@link EmptyState}. Later protocol versions can add
	// new kinds of state; a client MUST NOT fail on a state that it does not
	// recognize, and ignores that snapshot.
	State SnapshotState `json:"state"`
	// The `serverSeq` at which this snapshot was taken. Subsequent actions will have `serverSeq > fromSeq`.
	FromSeq int64 `json:"fromSeq"`
}

// The state of a channel that has no state fields, such as a telemetry
// channel. It is always the empty object `{}`.
//
// Every windowed subscription starts with a snapshot, including subscriptions
// to these channels, so a channel can gain state fields in a later revision
// without changing how windowed subscriptions start. With ordinary delivery,
// the server MAY omit a snapshot whose state is an `EmptyState`.
//
// Stability: 1.0 - Early development.
type EmptyState struct {
}

// A Git repository that a session or chat works in.
//
// Listed in {@link SessionState.repositories} and
// {@link ChatState.repositories}. Clients expand the `{repositoryId}`
// variable of a {@link Changeset.uriTemplate} with {@link Repository.id}.
//
// Stability: 1.0 - Early development.
type Repository struct {
	// Opaque host-issued identifier. The host persists it with the session, so
	// it stays the same across host and client restarts, and when the
	// repository moves into a worktree. The host never reuses it for another
	// repository of the same session. MUST NOT contain `/`.
	Id string `json:"id"`
	// Current repository root: the worktree root when the session works in a
	// worktree. Lets clients match {@link Repository.id} to repository data
	// they already have. Clients MUST NOT use it as an identity.
	Root URI `json:"root"`
}

// Catalogue entry describing one changeset the server can produce for a
// session or chat.
//
// Catalogue entries are intentionally lightweight — just enough to render a
// chip or list row without subscribing. Full per-changeset detail
// ({@link ChangesetState}) lives on the subscribable URI obtained by
// expanding {@link uriTemplate}.
type Changeset struct {
	// Human-readable label, e.g. `"Uncommitted Changes"`.
	Label string `json:"label"`
	// RFC 6570 URI template. Clients parse the variables directly out of the
	// template using the standard `{name}` syntax — they are not redeclared
	// here.
	//
	// Only the following template shapes are defined by this protocol; any
	// other variable name MUST be ignored by clients (there is no
	// protocol-defined way to obtain values for unknown variables):
	//
	// | Variables in template                       | Meaning                                                                              |
	// | ------------------------------------------- | ------------------------------------------------------------------------------------ |
	// | _(none)_                                    | A static changeset scoped to the advertising session or chat. The template is itself a subscribable URI. |
	// | `{turnId}`                                  | Per-turn slice. Expand with a `Turn.id` from the advertising chat or session.        |
	// | `{originalTurnId}` and `{modifiedTurnId}`   | Diff between two turns. Both variables MUST be present.                              |
	// | `{repositoryId}`                            | One repository's changeset. Required: expand with a {@link Repository.id} from the advertising session's or chat's `repositories`. |
	//
	// Hosts MUST NOT advertise `{repositoryId}` to clients that don't declare
	// {@link ClientCapabilities.repositoryChangesets | `repositoryChangesets`}.
	//
	// Future protocol versions MAY add new well-known variables.
	UriTemplate string `json:"uriTemplate"`
	// Optional longer description.
	Description *string `json:"description,omitempty"`
	// Advisory hint describing what kind of changeset this is, so clients can
	// group, sort, or render an appropriate icon without parsing
	// {@link uriTemplate}. Recognized values include:
	//
	// - `'session'`: a static, session-wide changeset covering all changes the
	//   agent has produced in this session.
	// - `'branch'`: changes relative to a base branch (e.g. a feature branch
	//   diffed against `main`).
	// - `'uncommitted'`: the workspace's current uncommitted changes.
	// - `'turn'`: changes produced by a single turn. Typically paired with a
	//   `{turnId}` variable in {@link uriTemplate}.
	// - `'compare-turns'`: a diff between two turns. Typically paired with
	//   `{originalTurnId}` and `{modifiedTurnId}` variables in
	//   {@link uriTemplate}.
	//
	// When the advertising session or chat lists `repositories` and the client
	// declared
	// {@link ClientCapabilities.repositoryChangesets | `repositoryChangesets`},
	// the host MUST advertise `'branch'` and `'uncommitted'` once each, with a
	// `{repositoryId}` variable, rather than once per repository.
	//
	// Implementations MAY provide additional values; clients SHOULD fall back
	// to a reasonable default when an unknown value is encountered.
	ChangeKind string `json:"changeKind"`
	// Optional capability declarations for this changeset. Absent (or an empty
	// object) means the changeset advertises no optional capabilities.
	//
	// Because the catalogue entry is delivered up-front on the advertising
	// session or chat's changeset list, clients can decide whether to surface
	// capability-gated UI (such as review checkboxes) without first subscribing
	// to the changeset URI. Mirrors the presence-flag convention of
	// `ClientCapabilities`.
	Capabilities *ChangesetCapabilities `json:"capabilities,omitempty"`
}

// Optional capabilities a changeset advertises on its catalogue
// {@link Changeset} entry.
//
// Each field is a presence flag: an empty object `{}` means "supported",
// absence means "not supported". Sub-fields on individual capabilities are
// reserved for future per-capability options.
type ChangesetCapabilities struct {
	// The changeset supports the per-file **review** workflow. When declared,
	// clients MAY surface a GitHub-style "Viewed" toggle per file and dispatch
	// {@link ChangesetFilesReviewChangedAction | `changeset/filesReviewChanged`} to
	// set each file's {@link ChangesetFile.reviewed} flag. Clients that omit
	// handling MUST treat the changeset as non-reviewable.
	Review *map[string]json.RawMessage `json:"review,omitempty"`
}

// Full state for a single changeset, returned when a client subscribes to
// an expanded changeset URI.
//
// The client already knows the URI it subscribed to, so this state does
// not redundantly carry it (or the catalogue's `id`, `label`, etc.).
// Aggregate counts (`additions`, `deletions`, `files`) are likewise
// omitted: clients trivially compute them from `files[].edit.diff`.
//
// When the URI was expanded with a {@link Repository.id}, the state covers
// that repository only: `files` and `operations` are about it alone, so an
// operation such as a commit acts on it alone. If the id isn't in the
// advertising session's or chat's current `repositories`, the host sets
// `status` to {@link ChangesetStatus.Error | Error}, with `error.errorType`
// `'repositoryNotFound'` and `error.errorCode`
// {@link AhpErrorCodes.RepositoryNotFound | RepositoryNotFound}, and keeps
// the subscription open; the client picks another repository from the
// current list.
type ChangesetState struct {
	// Computation lifecycle.
	Status ChangesetStatus `json:"status"`
	// Present iff `status === ChangesetStatus.Error`.
	Error *ErrorInfo `json:"error,omitempty"`
	// Files in this changeset, keyed by {@link ChangesetFile.id}.
	Files []ChangesetFile `json:"files"`
	// Operations the client may invoke against this changeset. Omit when no
	// operations are available.
	Operations []ChangesetOperation `json:"operations,omitempty"`
}

// One file entry within a {@link ChangesetState}.
type ChangesetFile struct {
	// Stable identifier within the changeset. Typically `after.uri`
	// (or `before.uri` for deletions).
	Id string `json:"id"`
	// Reuses the existing {@link FileEdit} shape. Clients derive line
	// additions, deletions, and rename/create/delete semantics from this.
	Edit FileEdit `json:"edit"`
	// Whether a reviewer has marked this file as reviewed (the GitHub-style
	// "Viewed" checkbox). Absent is equivalent to `false` — clients MUST treat
	// a missing value as not-yet-reviewed.
	//
	// Requires the changeset to advertise {@link ChangesetCapabilities.review}.
	// Clients toggle it by dispatching
	// {@link ChangesetFilesReviewChangedAction | `changeset/filesReviewChanged`};
	// the server MAY also originate it (e.g. an agent self-reviewing its own
	// output).
	//
	// Review is **not** reset automatically when a file's contents or nonce
	// change under a stable id. The server,
	// which is the authority on what changed, resets review explicitly — either
	// by re-emitting the file (via {@link ChangesetFileSetAction} or
	// {@link ChangesetContentChangedAction}) without `reviewed: true`, or by
	// dispatching `changeset/filesReviewChanged` with `reviewed: false`.
	Reviewed *bool `json:"reviewed,omitempty"`
	// Server-defined opaque metadata, surfaced to operations and tooling
	// but not interpreted by the protocol.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Optional host-issued token for this reviewable change, which clients MAY
	// echo in {@link ChangesetOperationTarget.nonce}.
	// Hosts SHOULD update a published nonce whenever contents of the file change.
	Nonce *string `json:"nonce,omitempty"`
	// Host-reported activity on this file, as a bitset of
	// {@link ChangesetFileStatus} flags. Absent or `0` means no activity is
	// reported. This is advisory; the absence of
	// {@link ChangesetFileStatus.Editing} does not guarantee that modifying the
	// file is safe.
	Status *ChangesetFileStatus `json:"status,omitempty"`
}

// A server-declared invokable verb the client can run against a
// changeset, a file, or a range — `"stage"`, `"revert"`, `"create-pr"`,
// and so on.
//
// The term "operation" is used deliberately to avoid colliding with the
// protocol-level [Actions](/guide/actions) that mutate state.
type ChangesetOperation struct {
	// Stable identifier, unique within this changeset.
	Id string `json:"id"`
	// Human-readable button/menu label.
	Label string `json:"label"`
	// Optional longer description shown on hover or in tooltips.
	Description *string `json:"description,omitempty"`
	// Where this operation can be invoked.
	Scopes []ChangesetOperationScope `json:"scopes"`
	// Optional confirmation prompt to show before invoking. When present,
	// the client MUST display this message to the user (typically in a
	// confirmation dialog) and only invoke the operation after the user
	// accepts. The presence of this field also signals that the operation
	// is destructive — clients SHOULD style the affirmative button
	// accordingly (e.g. with a warning colour).
	Confirmation *StringOrMarkdown `json:"confirmation,omitempty"`
	// Optional generic icon hint, e.g. `"check"`, `"trash"`.
	Icon *string `json:"icon,omitempty"`
	// Optional group identifier, used to group related operations together.
	Group *string `json:"group,omitempty"`
	// Current execution status. The server sets
	// {@link ChangesetOperationStatus.Running | Running} while an invocation
	// is in flight, {@link ChangesetOperationStatus.Error | Error} when the
	// most recent invocation failed, and
	// {@link ChangesetOperationStatus.Idle | Idle} otherwise.
	//
	// Clients SHOULD reflect this state in the UI — e.g. disabling the
	// control or showing a spinner while `Running`, and surfacing
	// {@link error} while `Error`.
	Status ChangesetOperationStatus `json:"status"`
	// Cause of failure. Present iff
	// `status === ChangesetOperationStatus.Error`; otherwise omitted.
	Error *ErrorInfo `json:"error,omitempty"`
}

// Lightweight per-session summary of the annotations channel, surfaced on
// {@link SessionSummary.annotations} so badge UI can render annotation /
// entry counts without subscribing to the channel itself.
type AnnotationsSummary struct {
	// The subscribable annotations channel URI for the owning session
	// (`ahp-annotations:/<uuid>`, where `<uuid>` is the owning session's id).
	// Clients should use this value rather than derive it from the session URI.
	Resource URI `json:"resource"`
	// Total number of {@link Annotation} entries in the channel.
	AnnotationCount int64 `json:"annotationCount"`
	// Total number of {@link AnnotationEntry} entries across every annotation.
	EntryCount int64 `json:"entryCount"`
}

// Full state for a session's annotations channel, returned when a client
// subscribes to an `ahp-annotations:/<uuid>` URI.
type AnnotationsState struct {
	// Annotations in this channel, keyed by {@link Annotation.id}.
	Annotations []Annotation `json:"annotations"`
}

// Provenance of the content an annotation is anchored to.
type AnnotationOrigin struct {
	// Owning session URI.
	Session URI `json:"session"`
	// Owning chat URI, when the annotation is scoped to a chat.
	Chat *URI `json:"chat,omitempty"`
	// Turn identifier within {@link chat}, when the annotation is scoped to a turn.
	TurnId *string `json:"turnId,omitempty"`
}

// A conversation anchored to a specific file in a session, optionally scoped
// to a chat and turn and narrowed to a range within that file.
//
// {@link origin} identifies the owning session and, when available, the chat
// and turn that produced the file version. When {@link range} is omitted the
// annotation is anchored to the entire file.
//
// Every annotation MUST contain at least one {@link AnnotationEntry}. An
// {@link AnnotationsSetAction} that creates an annotation therefore carries
// its mandatory first entry, and removing the last remaining entry collapses
// the annotation via {@link AnnotationsRemovedAction} rather than leaving an
// empty annotation behind.
type Annotation struct {
	// Stable identifier within the annotations channel. Assigned by the client
	// that dispatches the creating {@link AnnotationsSetAction}.
	Id string `json:"id"`
	// Provenance of the content this annotation is anchored to.
	Origin AnnotationOrigin `json:"origin"`
	// The file the annotation is anchored to.
	Resource URI `json:"resource"`
	// Range within {@link resource} the annotation is anchored to. When
	// omitted the annotation is anchored to the entire file.
	Range *TextRange `json:"range,omitempty"`
	// Whether the annotation has been resolved. Newly created annotations are
	// always unresolved (`false`); a client marks an annotation resolved (or
	// re-opens it) by dispatching an {@link AnnotationsUpdatedAction} carrying
	// the updated flag (or an {@link AnnotationsSetAction} when replacing the
	// whole annotation).
	Resolved bool `json:"resolved"`
	// Entries in this annotation, in dispatch order (oldest first). MUST
	// contain at least one entry.
	Entries []AnnotationEntry `json:"entries"`
	// Producer-defined opaque metadata, surfaced to tooling but not
	// interpreted by the protocol.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// A single entry within an {@link Annotation}.
type AnnotationEntry struct {
	// Stable identifier within the enclosing annotation. Assigned by the client
	// that dispatches the {@link AnnotationsEntrySetAction} (or the enclosing
	// {@link AnnotationsSetAction}) introducing the entry.
	Id string `json:"id"`
	// Entry body. A bare `string` is rendered as plain text; pass
	// `{ markdown: "…" }` to opt into Markdown rendering. See
	// {@link StringOrMarkdown}.
	Text StringOrMarkdown `json:"text"`
	// Producer-defined opaque metadata, surfaced to tooling but not
	// interpreted by the protocol.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// OTLP telemetry channels the agent host emits.
//
// Each field, when present, is either a literal channel URI or an
// [RFC 6570](https://datatracker.ietf.org/doc/html/rfc6570) URI template
// a client expands and then subscribes to. Absent fields indicate the host
// does not emit that signal.
//
// Channel URIs use the `ahp-otlp:` scheme. The scheme identifies the
// protocol (OpenTelemetry over AHP) so clients can recognise the channel
// type by URI alone; the host is free to choose any authority/path that
// makes sense for its implementation. Clients MUST treat the URI as
// opaque (apart from expanding any well-known template variables defined
// below) and subscribe with the resulting concrete URI.
//
// Payloads delivered on these channels are OTLP/JSON values — see
// [opentelemetry-proto](https://github.com/open-telemetry/opentelemetry-proto)
// for the wire shapes (`ExportLogsServiceRequest`,
// `ExportTraceServiceRequest`, `ExportMetricsServiceRequest`).
type TelemetryCapabilities struct {
	// Channel URI (or RFC 6570 URI template) for OTLP log records
	// (`otlp/exportLogs` notifications).
	//
	// The following template variables are defined by this protocol; any
	// other variable name MUST be ignored by clients (there is no
	// protocol-defined way to obtain values for unknown variables):
	//
	// | Variables in template | Meaning                                                                                                 |
	// | --------------------- | ------------------------------------------------------------------------------------------------------- |
	// | _(none)_              | The host does not support subscriber-side severity filtering. The template is itself a subscribable URI. |
	// | `{level}`             | Minimum OTLP severity to deliver. Expand to one of the [OTLP `SeverityNumber`](https://opentelemetry.io/docs/specs/otel/logs/data-model/#field-severitynumber) short names (case-insensitive): `trace`, `debug`, `info`, `warn`, `error`, `fatal`. The server delivers log records whose `severityNumber` falls in the corresponding band or above. |
	//
	// Hosts SHOULD honour the expanded `{level}`; clients MUST still filter
	// defensively in case a host ignores the parameter. Hosts that do not
	// advertise `{level}` deliver all severities.
	//
	// Future protocol versions MAY add new well-known variables (e.g. scope
	// or attribute filters).
	Logs *URI `json:"logs,omitempty"`
	// Channel URI for OTLP spans (`otlp/exportTraces` notifications). No
	// template variables are defined by this protocol version.
	Traces *URI `json:"traces,omitempty"`
	// Channel URI for OTLP metric data points (`otlp/exportMetrics`
	// notifications). No template variables are defined by this protocol
	// version.
	Metrics *URI `json:"metrics,omitempty"`
}

// Full state for a single resource watch, returned when a client subscribes
// to an `ahp-resource-watch:` URI.
//
// Watches are otherwise stateless: the watcher exists to deliver
// {@link ResourceWatchChangedAction} events. The state carries only the
// descriptor of what is being watched so a re-subscribing client can
// recover the watch configuration after reconnecting.
type ResourceWatchState struct {
	// The URI being watched. For recursive watches this is the root of the
	// subtree; for non-recursive watches this is the single file or
	// directory.
	Root URI `json:"root"`
	// `true` if the watcher reports changes for descendants of `root`;
	// `false` if it only reports changes to `root` itself (and, when
	// `root` is a directory, its direct children).
	Recursive bool `json:"recursive"`
	// Optional glob patterns or paths relative to `root` to exclude from
	// change reporting.
	Excludes *json.RawMessage `json:"excludes,omitempty"`
	// Optional glob patterns or paths relative to `root` to restrict
	// change reporting to. Omit to report every change under `root`
	// subject to `excludes`.
	Includes *json.RawMessage `json:"includes,omitempty"`
}

// A single change observed by a resource watcher.
type ResourceChange struct {
	// The URI of the resource that changed.
	Uri URI `json:"uri"`
	// The kind of change observed.
	Type ResourceChangeType `json:"type"`
}

// Provenance recorded on a session created for an automation run. Runs that
// later continue the session don't change it.
//
// The links let clients navigate from an ordinary session to the task-level
// run and its durable definition. The session channel remains authoritative
// for this session's transcript, tools, confirmations, and changes.
type AutomationSessionOrigin struct {
	Kind SessionOriginKind `json:"kind"`
	// Owning {@link AutomationEntry.resource}.
	Automation URI `json:"automation"`
	// Owning {@link AutomationRunState.resource}.
	Run URI `json:"run"`
}

// A portable recurring schedule evaluated in a named time zone.
//
// The expression uses exactly five whitespace-separated fields, in this
// order:
//
// | Field | Values |
// | --- | --- |
// | minute | `0`–`59` |
// | hour | `0`–`23` |
// | day of month | `1`–`31` |
// | month | `1`–`12` or `JAN`–`DEC` |
// | day of week | `0`–`7` or `SUN`–`SAT`; both `0` and `7` mean Sunday |
//
// Month and weekday names are ASCII and case-insensitive. Each field accepts
// `*`, a single value, an inclusive range (`1-5`), a comma-separated list of
// values or ranges (`1,3,8-10`), or a step applied to `*` or a range (for
// example, &#42;/15 or `1-30/2`). A step MUST be a positive integer. AHP does
// not support seconds, years, macros such as `@daily`, or Quartz extensions
// such as `?`, `L`, `W`, and `#`.
//
// Minute, hour, and month must all match. When both day-of-month and
// day-of-week are restricted (not `*`), an occurrence matches when either day
// field matches, following Unix cron semantics.
type AutomationSchedule struct {
	// Five-field AHP cron expression described by {@link AutomationSchedule}.
	Expression string `json:"expression"`
	// IANA Time Zone Database identifier used to interpret the expression, for
	// example `"UTC"` or `"Europe/Berlin"`.
	TimeZone string `json:"timeZone"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationSchedule) UnmarshalJSON(data []byte) error {
	type wire AutomationSchedule
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "expression", "timeZone")
}

func (v AutomationSchedule) MarshalJSON() ([]byte, error) {
	type wire AutomationSchedule
	return marshalWithExtra(wire(v), v.Extra, "expression", "timeZone")
}

// Starts runs from a recurring cron schedule evaluated by the host.
type AutomationScheduleTrigger struct {
	// Identifier unique and stable within this automation definition. Recorded in
	// {@link AutomationTriggeredRunOrigin.triggerId} when this trigger creates a
	// run.
	Id   string                `json:"id"`
	Kind AutomationTriggerKind `json:"kind"`
	// Recurrence and time zone evaluated by the host.
	Schedule AutomationSchedule `json:"schedule"`
	// Policy for missed occurrences. Omission is equivalent to
	// {@link AutomationMisfirePolicy.RunOnce}.
	MisfirePolicy *AutomationMisfirePolicy `json:"misfirePolicy,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationScheduleTrigger) UnmarshalJSON(data []byte) error {
	type wire AutomationScheduleTrigger
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "kind", "schedule", "misfirePolicy")
}

func (v AutomationScheduleTrigger) MarshalJSON() ([]byte, error) {
	type wire AutomationScheduleTrigger
	return marshalWithExtra(wire(v), v.Extra, "id", "kind", "schedule", "misfirePolicy")
}

// Starts runs from events understood by the owning host.
//
// Event trigger types, events, and configuration are discovered through
// {@link ListAutomationTriggerDefinitionsParams |
// listAutomationTriggerDefinitions}. The saved trigger includes the matching
// human-readable metadata so it remains displayable without repeating
// discovery.
type AutomationEventTrigger struct {
	// Identifier unique and stable within this automation definition. Recorded in
	// {@link AutomationTriggeredRunOrigin.triggerId} when this trigger creates a
	// run.
	Id   string                `json:"id"`
	Kind AutomationTriggerKind `json:"kind"`
	// Matches {@link AutomationTriggerDefinition.type}.
	Type string `json:"type"`
	// Host-normalized human-readable trigger type name.
	Title string `json:"title"`
	// Optional host-normalized explanation of the trigger source.
	Description *string `json:"description,omitempty"`
	// Selected events for this trigger type.
	//
	// Event ids carry the trigger semantics. Titles and descriptions are
	// last-known display metadata and do not indicate current availability.
	Events []AutomationTriggerEventDefinition `json:"events"`
	// Values described by {@link AutomationTriggerDefinition.configSchema}.
	// Clients MUST preserve unknown entries when editing other fields.
	Config map[string]json.RawMessage `json:"config,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationEventTrigger) UnmarshalJSON(data []byte) error {
	type wire AutomationEventTrigger
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "kind", "type", "title", "description", "events", "config")
}

func (v AutomationEventTrigger) MarshalJSON() ([]byte, error) {
	type wire AutomationEventTrigger
	return marshalWithExtra(wire(v), v.Extra, "id", "kind", "type", "title", "description", "events", "config")
}

// Starts one run at a fixed time evaluated by the host.
//
// The trigger fires at most once for a given {@link runAt}. Updating
// {@link runAt} moves the occurrence to the new time; the previous time no
// longer fires.
type AutomationOneTimeTrigger struct {
	// Identifier unique and stable within this automation definition. Recorded in
	// {@link AutomationTriggeredRunOrigin.triggerId} when this trigger creates a
	// run.
	Id   string                `json:"id"`
	Kind AutomationTriggerKind `json:"kind"`
	// Scheduled run timestamp in ISO 8601 format.
	RunAt string `json:"runAt"`
	// Policy when {@link runAt} passes while automatic execution is unavailable.
	// Omission is equivalent to {@link AutomationMisfirePolicy.RunOnce}.
	MisfirePolicy *AutomationMisfirePolicy `json:"misfirePolicy,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationOneTimeTrigger) UnmarshalJSON(data []byte) error {
	type wire AutomationOneTimeTrigger
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "kind", "runAt", "misfirePolicy")
}

func (v AutomationOneTimeTrigger) MarshalJSON() ([]byte, error) {
	type wire AutomationOneTimeTrigger
	return marshalWithExtra(wire(v), v.Extra, "id", "kind", "runAt", "misfirePolicy")
}

// Describes one host-defined trigger event.
type AutomationTriggerEventDefinition struct {
	// Stable event id.
	Id string `json:"id"`
	// Human-readable event name.
	Title string `json:"title"`
	// Optional longer explanation of when this event fires.
	Description *string `json:"description,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationTriggerEventDefinition) UnmarshalJSON(data []byte) error {
	type wire AutomationTriggerEventDefinition
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "id", "title", "description")
}

func (v AutomationTriggerEventDefinition) MarshalJSON() ([]byte, error) {
	type wire AutomationTriggerEventDefinition
	return marshalWithExtra(wire(v), v.Extra, "id", "title", "description")
}

// Describes one host-defined event trigger type available for a prospective
// automation session template.
//
// Trigger definitions are discovery metadata, not durable automation state.
// Hosts may return different definitions for different providers, working
// directories, or session configuration.
type AutomationTriggerDefinition struct {
	// Stable type id stored in {@link AutomationEventTrigger.type}.
	Type string `json:"type"`
	// Human-readable trigger type name.
	Title string `json:"title"`
	// Optional longer explanation of the trigger source.
	Description *string `json:"description,omitempty"`
	// Events available for selection. Saved triggers retain their selected event descriptors.
	Events []AutomationTriggerEventDefinition `json:"events"`
	// Optional schema for {@link AutomationEventTrigger.config}.
	ConfigSchema *ConfigSchema `json:"configSchema,omitempty"`
}

// Template from which the host creates a session for an automation run.
// {@link AutomationDefinition.target} decides whether a run creates one. In a
// session a run continues, only {@link AutomationSessionTemplate.model |
// `model`} and {@link AutomationSessionTemplate.agent | `agent`} apply, to the
// run's message.
type AutomationSessionTemplate struct {
	// Provider id matching {@link AgentInfo.provider}. Omit to use the host's default provider.
	Provider *string `json:"provider,omitempty"`
	// Optional model selection resolved when a run starts. Its
	// {@link ModelSelection.id} matches a {@link SessionModelInfo.id} advertised
	// by the selected provider.
	Model *ModelSelection `json:"model,omitempty"`
	// Optional custom agent selection identified by {@link AgentSelection.uri}.
	Agent *AgentSelection `json:"agent,omitempty"`
	// Ordered working-directory URIs for each created session, equivalent to
	// {@link CreateSessionParams.workingDirectories}. Absence means a
	// workspace-less session.
	WorkingDirectories []URI `json:"workingDirectories,omitempty"`
	// Session configuration values equivalent to
	// {@link CreateSessionParams.config}, normally obtained from
	// {@link ResolveSessionConfigResult.values}.
	Config map[string]json.RawMessage `json:"config,omitempty"`
	// Client plugins to make available in every session a run creates, in the same
	// published shape as
	// {@link SessionActiveClient.customizations | `activeClients[].customizations`}.
	// Entries are keyed by `id`.
	//
	// Runs usually start when no client is connected, so the host does not
	// resolve these URIs at run time. Instead, when it accepts a
	// {@link AutomationCreateRequestedAction | `automation/createRequested`} or
	// {@link AutomationUpdateRequestedAction | `automation/updateRequested`}
	// that adds an entry or changes an entry's `uri` or `nonce`, the host
	// captures a host-owned copy of the plugin. For client-served URIs such as
	// `virtual://…`, it reads the contents from the dispatching client with
	// server→client `resource*` requests. If a capture fails, the host rejects
	// the whole action. Entries whose `id`, `uri`, and `nonce` are unchanged keep
	// their existing copy, so any client can re-submit a template it received
	// without being able to serve the plugin itself. The resulting copies are
	// reported in {@link AutomationEntry.customizations}.
	//
	// The host MAY share one stored copy between entries with equal `uri` and
	// `nonce`, including across automations; this is not observable to clients.
	//
	// Clients MUST NOT set this field unless the host advertises
	// {@link AutomationCapabilities.customizations}.
	Customizations []ClientPluginCustomization `json:"customizations,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationSessionTemplate) UnmarshalJSON(data []byte) error {
	type wire AutomationSessionTemplate
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "provider", "model", "agent", "workingDirectories", "config", "customizations")
}

func (v AutomationSessionTemplate) MarshalJSON() ([]byte, error) {
	type wire AutomationSessionTemplate
	return marshalWithExtra(wire(v), v.Extra, "provider", "model", "agent", "workingDirectories", "config", "customizations")
}

// Durable, client-editable definition of an automation.
//
// A definition combines the message each run sends, the session template, the
// run target, and zero or more automatic triggers. Run history,
// timestamps, and currently allowed operations live on
// {@link AutomationEntry} rather than in the definition.
type AutomationDefinition struct {
	// Human-readable automation name.
	Title string `json:"title"`
	// Message each run sends (see {@link AutomationDefinition.target}). Its
	// {@link Message.origin} kind MUST be {@link MessageKind.Automation}.
	Message Message `json:"message"`
	// Template for the sessions runs create. Its model and agent also apply to
	// a run's turn in a continued session.
	Session AutomationSessionTemplate `json:"session"`
	// Whether automatic triggers may create runs. Manual runs remain available
	// whenever {@link AutomationOperation.Run} is advertised.
	Enabled bool `json:"enabled"`
	// Automatic triggers. An empty list means manual-only.
	Triggers []AutomationTrigger `json:"triggers"`
	// Self-disable rules combined with logical OR: the host sets
	// {@link AutomationDefinition.enabled} to `false` when any condition is met.
	// Absent or empty means no automatic disable conditions. Each
	// {@link AutomationDisableConditionKind} may appear at most once; hosts MUST
	// reject create or update requests containing duplicate kinds.
	//
	// Only automatic (scheduled) runs are governed; manual runs via
	// {@link RunAutomationParams | runAutomation} are never blocked. For a
	// {@link AutomationAfterRunsCondition}, usage is tracked by the host-owned
	// {@link AutomationEntry.runCount}. Adding that kind when absent or
	// a disabled→enabled transition starts a fresh allowance. Clearing the
	// conditions does not re-enable a disabled automation. See the
	// {@link /guide/automations | Automations Guide}.
	DisableConditions *[]AutomationDisableCondition `json:"disableConditions,omitempty"`
	// Opaque implementation-defined metadata. Clients MUST preserve unknown
	// entries when updating the definition.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Where each run sends {@link AutomationDefinition.message}. Absence means
	// {@link AutomationTargetKind.NewSession}.
	Target *AutomationTarget `json:"target,omitempty"`
}

// Partial replacement of editable {@link AutomationDefinition} fields.
//
// Omitted fields are unchanged. Supplied arrays and objects replace their
// corresponding values in full; they are not merged recursively. Runtime
// decoders MUST preserve unrecognized members on these replacement objects
// and their nested objects (annotated `@preserveUnknownMembers`) and re-encode
// them, so editing known fields does not erase fields from newer versions.
type AutomationDefinitionPatch struct {
	// Replacement {@link AutomationDefinition.title}.
	Title *string `json:"title,omitempty"`
	// Replacement {@link AutomationDefinition.message}.
	Message *Message `json:"message,omitempty"`
	// Replacement {@link AutomationDefinition.session}. The host revalidates
	// affected event triggers when their discovery context changes, and
	// captures {@link AutomationSessionTemplate.customizations} entries that
	// are new or whose `uri` or `nonce` changed.
	Session *AutomationSessionTemplate `json:"session,omitempty"`
	// Replacement {@link AutomationDefinition.enabled}.
	Enabled *bool `json:"enabled,omitempty"`
	// Complete replacement {@link AutomationDefinition.triggers}. The host
	// validates event ids and normalizes event-trigger titles and descriptions.
	Triggers *[]AutomationTrigger `json:"triggers,omitempty"`
	// Complete replacement {@link AutomationDefinition.disableConditions}.
	// Omit to leave unchanged; supply an empty array to remove all conditions.
	// Each kind may appear at most once; hosts MUST reject duplicate kinds.
	// Clearing conditions does not change {@link AutomationDefinition.enabled}.
	DisableConditions *[]AutomationDisableCondition `json:"disableConditions,omitempty"`
	// Complete replacement {@link AutomationDefinition._meta}.
	Meta *map[string]json.RawMessage `json:"_meta,omitempty"`
	// Replacement {@link AutomationDefinition.target}.
	Target *AutomationTarget `json:"target,omitempty"`
}

// Stops scheduling after a fixed number of scheduled runs.
type AutomationAfterRunsCondition struct {
	Kind AutomationDisableConditionKind `json:"kind"`
	// Positive-integer cap on scheduled runs.
	Max int64 `json:"max"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationAfterRunsCondition) UnmarshalJSON(data []byte) error {
	type wire AutomationAfterRunsCondition
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "max")
}

func (v AutomationAfterRunsCondition) MarshalJSON() ([]byte, error) {
	type wire AutomationAfterRunsCondition
	return marshalWithExtra(wire(v), v.Extra, "kind", "max")
}

// Stops scheduling once a wall-clock date passes.
type AutomationAfterDateCondition struct {
	Kind AutomationDisableConditionKind `json:"kind"`
	// ISO 8601 timestamp after which scheduling stops.
	Date string `json:"date"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationAfterDateCondition) UnmarshalJSON(data []byte) error {
	type wire AutomationAfterDateCondition
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "date")
}

func (v AutomationAfterDateCondition) MarshalJSON() ([]byte, error) {
	type wire AutomationAfterDateCondition
	return marshalWithExtra(wire(v), v.Extra, "kind", "date")
}

// Each run creates a session from {@link AutomationDefinition.session}.
type AutomationNewSessionTarget struct {
	Kind AutomationTargetKind `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationNewSessionTarget) UnmarshalJSON(data []byte) error {
	type wire AutomationNewSessionTarget
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind")
}

func (v AutomationNewSessionTarget) MarshalJSON() ([]byte, error) {
	type wire AutomationNewSessionTarget
	return marshalWithExtra(wire(v), v.Extra, "kind")
}

// Each run continues the session of the automation's previous run, so a
// recurring automation keeps one conversation.
//
// The previous run's session is the
// {@link AutomationRunState.primarySession | primary session} of the most
// recently created earlier run of this automation that has one, even if that
// run was pruned from {@link AutomationEntry.runs}. The host decides whether
// that session is still usable. A session that was removed or archived, that
// has no {@link SessionState.defaultChat | default chat}, or that the
// automation may no longer drive, is never usable. The host MAY also treat a
// session as unusable when it can't honor the current template, for example
// after its agent provider, working directories, or configuration changed.
// When there is no usable session, the run creates one from
// {@link AutomationDefinition.session}, as with
// {@link AutomationNewSessionTarget}, and later runs continue that session.
// The host resolves targets and starts turns in run creation order, so
// overlapping runs share one session instead of each creating one.
//
// When a run reuses a session, the host:
//
//   - links the session to the run with
//     {@link AutomationRunSessionSetAction | `automationRun/sessionSet`} and
//     makes it the run's primary session before delivering the message;
//   - adds {@link AutomationDefinition.message} to the session's default chat
//     as a {@link PendingMessageKind.Queued | queued} pending message, so it
//     never steers an active turn and starts a turn once the chat is idle;
//   - does not reapply {@link AutomationDefinition.session}, so the session
//     keeps its agent provider, configuration, and working directories. The
//     template's `model` and `agent` still apply to the queued message, as for
//     every run. The host MAY update the session's copies of the automation's
//     customizations to match {@link AutomationEntry.customizations}.
//
// The run stays `pending` while its message waits and becomes `running` when
// a turn starts from it. It ends with the outcome of that turn. If its
// queued message is withdrawn without a turn starting from it, the run is
// `cancelled`. Cancelling the run removes its queued message or cancels its
// turn, and never affects other turns in the session. If the session becomes
// unusable before a turn starts from the message, the host removes the queued
// message, if its chat still exists, and the run fails.
//
// {@link SessionMetadata.origin} keeps naming the run that created the
// session.
type AutomationPreviousSessionTarget struct {
	Kind AutomationTargetKind `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationPreviousSessionTarget) UnmarshalJSON(data []byte) error {
	type wire AutomationPreviousSessionTarget
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind")
}

func (v AutomationPreviousSessionTarget) MarshalJSON() ([]byte, error) {
	type wire AutomationPreviousSessionTarget
	return marshalWithExtra(wire(v), v.Extra, "kind")
}

// Each run sends its message to one existing chat, such as the conversation
// in which a user asked for a recurring check.
//
// The host MUST reject a create or update request whose chat doesn't exist or
// that the automation may not drive. When it accepts one, it sets
// {@link AutomationChatTarget.session | `session`} to the session that
// currently owns the chat, replacing any submitted value.
//
// Each run delivers its message the way an
// {@link AutomationPreviousSessionTarget} run does when it reuses a session,
// with the same run lifecycle: the host links the session to the run, makes it
// the run's primary session, and adds {@link AutomationDefinition.message} to
// the chat as a {@link PendingMessageKind.Queued | queued} pending message.
// The run never creates a session, and the host applies only the template's
// `model` and `agent`, to the queued message. It does not change the
// session's agent provider, configuration, working directories, or
// customizations.
//
// If the chat no longer exists, or the automation may no longer drive it, the
// run fails. When that happens after the message was queued, the host first
// removes the queued message, if the chat still exists.
type AutomationChatTarget struct {
	Kind AutomationTargetKind `json:"kind"`
	// Session that currently owns {@link AutomationChatTarget.chat}. The host
	// maintains it: when the chat moves to another session, the host updates
	// the definition and publishes it with
	// {@link AutomationSetAction | `automation/set`}.
	Session URI `json:"session"`
	// Chat that receives each run's message.
	Chat URI `json:"chat"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *AutomationChatTarget) UnmarshalJSON(data []byte) error {
	type wire AutomationChatTarget
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "session", "chat")
}

func (v AutomationChatTarget) MarshalJSON() ([]byte, error) {
	type wire AutomationChatTarget
	return marshalWithExtra(wire(v), v.Extra, "kind", "session", "chat")
}

// Authoritative state of one automation in {@link AutomationState.entries}.
//
// The host owns trigger evaluation, run claims, run retention, and operation
// availability. Clients render this state and submit actions or commands; they
// never run a fallback scheduler for a host-owned definition.
type AutomationEntry struct {
	// Stable `ahp-automation:/<id>` resource identifier.
	Resource URI `json:"resource"`
	// Current durable definition.
	Definition AutomationDefinition `json:"definition"`
	// Earliest schedule or one-time occurrence awaiting evaluation, as an ISO 8601 timestamp. It may be in the past while catch-up is pending.
	NextRunAt *string `json:"nextRunAt,omitempty"`
	// Host-owned count of scheduled runs consumed against the current
	// {@link AutomationAfterRunsCondition} allowance. Authoritative usage for the
	// **current** allowance, not a lifetime total: the host resets it to `0` when
	// a disabled→enabled transition starts a fresh allowance or a
	// {@link AutomationAfterRunsCondition} is added when none was present. It is NOT
	// reconstructed from {@link runs} (a bounded, prunable window). The host
	// increments it atomically when it admits a scheduled run, including runs
	// later cancelled or failed.
	//
	// Absent when {@link AutomationDefinition.disableConditions} contains no
	// {@link AutomationAfterRunsCondition}.
	RunCount *int64 `json:"runCount,omitempty"`
	// Newest-first retained run summaries. This is a bounded window; use
	// {@link FetchAutomationRunsParams | fetchAutomationRuns} when
	// {@link AutomationEntry.runsNextCursor} is present.
	Runs []AutomationRunSummary `json:"runs"`
	// Opaque cursor passed as {@link FetchAutomationRunsParams.cursor} for the next older run-history page.
	RunsNextCursor *string `json:"runsNextCursor,omitempty"`
	// Operations currently permitted for this automation.
	Operations []AutomationOperation `json:"operations"`
	// Host-owned copies of the plugins in
	// {@link AutomationSessionTemplate.customizations}, one per template entry
	// with the same `id`. Absent when the template has no customizations.
	//
	// Each copy's `uri` identifies the captured contents, which clients can
	// browse with `resourceRead`. `children` and `load` report what the host
	// found in that copy, independent of whether the originating client is
	// connected. `clientId` is absent because the copy no longer depends on a
	// client.
	//
	// Every session a run creates receives these plugins in
	// {@link SessionState.customizations}, with the enablement from the
	// matching template entry.
	Customizations []PluginCustomization `json:"customizations,omitempty"`
	// Creation timestamp in ISO 8601 format.
	CreatedAt string `json:"createdAt"`
	// Last definition modification timestamp in ISO 8601 format.
	ModifiedAt string `json:"modifiedAt"`
	// Opaque host-defined state metadata.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Authoritative automation catalogue exposed on the `ahp-automations://`
// channel.
//
// A subscription snapshot contains every automation visible to the client.
// Subsequent {@link AutomationSetAction | `automation/set`} and
// {@link AutomationRemovedAction | `automation/removed`} actions keep the
// catalogue synchronized and participate in normal reconnect replay.
type AutomationState struct {
	// Full automation entries keyed by {@link AutomationEntry.resource}.
	Entries []AutomationEntry `json:"entries"`
	// Opaque host-defined catalogue metadata.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Origin recorded for a client-requested manual run.
type AutomationManualRunOrigin struct {
	Kind AutomationRunOriginKind `json:"kind"`
}

// Origin recorded for a run created by one of the automation's triggers.
type AutomationTriggeredRunOrigin struct {
	Kind AutomationRunOriginKind `json:"kind"`
	// Matches the stable {@link AutomationScheduleTrigger.id},
	// {@link AutomationEventTrigger.id}, or {@link AutomationOneTimeTrigger.id}
	// in the definition.
	TriggerId string `json:"triggerId"`
	// Intended schedule occurrence as an ISO 8601 timestamp. Present for
	// schedule and one-time triggers and normally absent for event triggers.
	ScheduledFor *string `json:"scheduledFor,omitempty"`
	// `true` when this is a catch-up run created by
	// {@link AutomationMisfirePolicy.RunOnce}.
	CatchUp *bool `json:"catchUp,omitempty"`
	// Host-defined, non-secret event provenance suitable for display or audit.
	// This is descriptive context, not an input that clients replay.
	Event map[string]json.RawMessage `json:"event,omitempty"`
}

// A durable run exists but has not begun external execution. A run that
// continues a session also stays pending while that session's chat runs
// another turn (see {@link AutomationPreviousSessionTarget}).
type AutomationPendingRunLifecycle struct {
	Status AutomationRunStatus `json:"status"`
	// Run creation timestamp in ISO 8601 format.
	CreatedAt string `json:"createdAt"`
}

// The run's work in linked sessions is executing or awaiting interaction.
//
// Linked {@link SessionState.status} and {@link SessionState.inputNeeded}
// remain authoritative for whether user attention or client-side work is
// required.
type AutomationRunningRunLifecycle struct {
	Status AutomationRunStatus `json:"status"`
	// Run creation timestamp in ISO 8601 format.
	CreatedAt string `json:"createdAt"`
	// First execution start timestamp in ISO 8601 format.
	StartedAt string `json:"startedAt"`
}

// Terminal lifecycle for a successfully completed run.
type AutomationCompletedRunLifecycle struct {
	Status AutomationRunStatus `json:"status"`
	// Run creation timestamp in ISO 8601 format.
	CreatedAt string `json:"createdAt"`
	// First execution start timestamp in ISO 8601 format.
	StartedAt string `json:"startedAt"`
	// Completion timestamp in ISO 8601 format.
	CompletedAt string `json:"completedAt"`
	// Optional aggregate model usage of the run's work in its linked sessions.
	Usage *UsageInfo `json:"usage,omitempty"`
}

// Terminal lifecycle for a run that ended with an error.
//
// `startedAt` is absent when failure occurred before execution began, such as
// session-template validation or workspace preparation.
type AutomationFailedRunLifecycle struct {
	Status AutomationRunStatus `json:"status"`
	// Run creation timestamp in ISO 8601 format.
	CreatedAt string `json:"createdAt"`
	// First execution start timestamp in ISO 8601 format, when execution began.
	StartedAt *string `json:"startedAt,omitempty"`
	// Failure timestamp in ISO 8601 format.
	CompletedAt string `json:"completedAt"`
	// Stable machine-readable and human-readable failure information.
	Error ErrorInfo `json:"error"`
}

// Terminal lifecycle for a cancelled run.
//
// `startedAt` is absent when cancellation completed while the run was still
// pending.
type AutomationCancelledRunLifecycle struct {
	Status AutomationRunStatus `json:"status"`
	// Run creation timestamp in ISO 8601 format.
	CreatedAt string `json:"createdAt"`
	// First execution start timestamp in ISO 8601 format, when execution began.
	StartedAt *string `json:"startedAt,omitempty"`
	// Cancellation completion timestamp in ISO 8601 format.
	CompletedAt string `json:"completedAt"`
}

// Lightweight projection of a run retained in its automation's history.
//
// A summary contains enough information to render run history without
// subscribing to every `ahp-automation-run:` resource.
type AutomationRunSummary struct {
	// Subscribable `ahp-automation-run:` URI matching {@link AutomationRunState.resource}.
	Resource URI `json:"resource"`
	// Owning `ahp-automation:` URI matching {@link AutomationRunState.automation}.
	Automation URI `json:"automation"`
	// Immutable provenance matching {@link AutomationRunState.origin}.
	Origin AutomationRunOrigin `json:"origin"`
	// Current or terminal lifecycle snapshot matching {@link AutomationRunState.lifecycle}.
	Lifecycle AutomationRunLifecycle `json:"lifecycle"`
	// Session matching {@link AutomationRunState.primarySession}, when selected.
	PrimarySession *URI `json:"primarySession,omitempty"`
	// Number of entries in {@link AutomationRunState.sessions}.
	SessionCount int64 `json:"sessionCount"`
	// Opaque host-defined summary metadata.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Authoritative state of one subscribed `ahp-automation-run:` resource.
//
// The run channel owns task-level lifecycle, provenance, and linked-session
// membership. Linked session and chat channels remain authoritative for
// transcripts, tools, interaction requirements, changesets, and per-session
// lifecycle.
type AutomationRunState struct {
	// URI of this automation-run channel.
	Resource URI `json:"resource"`
	// Owning `ahp-automation:` URI matching {@link AutomationEntry.resource}.
	Automation URI `json:"automation"`
	// Immutable provenance describing how this run was created.
	Origin AutomationRunOrigin `json:"origin"`
	// Current or terminal lifecycle.
	Lifecycle AutomationRunLifecycle `json:"lifecycle"`
	// Ordered, unique session URIs belonging to this run, each matching
	// {@link SessionState.resource}. Entries may represent retries, parallel
	// workers, delegated attempts, or a session continued from an earlier run.
	Sessions []URI `json:"sessions"`
	// Member of {@link AutomationRunState.sessions} that the host recommends opening first.
	PrimarySession *URI `json:"primarySession,omitempty"`
	// Opaque host-defined run metadata.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Present when the host supports `createSearch`.
//
// Stability: 1.0 - Early development.
type SearchCapability struct {
	// The target kinds the host can search. A client MUST NOT send a
	// {@link SearchTarget} whose kind is not listed here.
	Targets []SearchTargetKind `json:"targets"`
}

// What a search looks for and where.
//
// The client sends a query in `createSearch` and replaces it with
// {@link SearchQueryChangedAction | `search/queryChanged`}.
//
// Stability: 1.0 - Early development.
type SearchQuery struct {
	// The text to search for. Its meaning depends on the target: see
	// {@link SearchTarget}. An empty `text` matches nothing; the host completes
	// the search with no results.
	Text string `json:"text"`
	// Match case. Defaults to `false`.
	MatchCase *bool `json:"matchCase,omitempty"`
	// Match only whole words. Defaults to `false`.
	WholeWord *bool `json:"wholeWord,omitempty"`
	// Treat `text` as a regular expression. Defaults to `false`.
	IsRegex *bool `json:"isRegex,omitempty"`
	// A hint that precise matching isn't expected, for example because the
	// search powers a quick-find picker. The host MAY then match loosely, rank
	// results by how well they match, and ignore {@link isRegex} and
	// {@link wholeWord}. Defaults to `false`.
	Fuzzy *bool `json:"fuzzy,omitempty"`
	// Where to search. MUST contain at least one target.
	Targets []SearchTarget `json:"targets"`
	// The maximum number of results. The host MAY apply a lower limit, and
	// completes the search with {@link SearchCompletionReason.LimitReached}
	// when it reaches the limit that applies.
	MaxResults *int64 `json:"maxResults,omitempty"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *SearchQuery) UnmarshalJSON(data []byte) error {
	type wire SearchQuery
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "text", "matchCase", "wholeWord", "isRegex", "fuzzy", "targets", "maxResults")
}

func (v SearchQuery) MarshalJSON() ([]byte, error) {
	type wire SearchQuery
	return marshalWithExtra(wire(v), v.Extra, "text", "matchCase", "wholeWord", "isRegex", "fuzzy", "targets", "maxResults")
}

// Searches file paths under {@link FileSearchTargetBase.roots}.
//
// The host decides how to match {@link SearchQuery.text} against file paths,
// for example with fuzzy matching, and which query options apply. Results
// are {@link FileNameSearchResult}s.
//
// Stability: 1.0 - Early development.
type FileNamesSearchTarget struct {
	// The folders to search. MUST contain at least one URI.
	Roots []URI `json:"roots"`
	// Glob patterns relative to a root. When present, only matching files are searched.
	Includes []string `json:"includes,omitempty"`
	// Glob patterns relative to a root. Matching files are not searched.
	Excludes []string `json:"excludes,omitempty"`
	// Also search files that the host's ignore rules, such as `.gitignore`
	// files, would otherwise skip. Defaults to `false`. `excludes` still apply.
	IncludeIgnored *bool            `json:"includeIgnored,omitempty"`
	Kind           SearchTargetKind `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *FileNamesSearchTarget) UnmarshalJSON(data []byte) error {
	type wire FileNamesSearchTarget
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "roots", "includes", "excludes", "includeIgnored", "kind")
}

func (v FileNamesSearchTarget) MarshalJSON() ([]byte, error) {
	type wire FileNamesSearchTarget
	return marshalWithExtra(wire(v), v.Extra, "roots", "includes", "excludes", "includeIgnored", "kind")
}

// Searches the text content of files under {@link FileSearchTargetBase.roots}.
// Results are {@link FileTextSearchResult}s.
//
// Stability: 1.0 - Early development.
type FileTextSearchTarget struct {
	// The folders to search. MUST contain at least one URI.
	Roots []URI `json:"roots"`
	// Glob patterns relative to a root. When present, only matching files are searched.
	Includes []string `json:"includes,omitempty"`
	// Glob patterns relative to a root. Matching files are not searched.
	Excludes []string `json:"excludes,omitempty"`
	// Also search files that the host's ignore rules, such as `.gitignore`
	// files, would otherwise skip. Defaults to `false`. `excludes` still apply.
	IncludeIgnored *bool            `json:"includeIgnored,omitempty"`
	Kind           SearchTargetKind `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *FileTextSearchTarget) UnmarshalJSON(data []byte) error {
	type wire FileTextSearchTarget
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "roots", "includes", "excludes", "includeIgnored", "kind")
}

func (v FileTextSearchTarget) MarshalJSON() ([]byte, error) {
	type wire FileTextSearchTarget
	return marshalWithExtra(wire(v), v.Extra, "roots", "includes", "excludes", "includeIgnored", "kind")
}

// Searches the host's sessions, the same sessions that `listSessions`
// returns. The host decides which session content it matches, for example
// titles or requests. Results are {@link SessionSearchResult}s.
//
// Stability: 1.0 - Early development.
type SessionsSearchTarget struct {
	Kind SearchTargetKind `json:"kind"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *SessionsSearchTarget) UnmarshalJSON(data []byte) error {
	type wire SessionsSearchTarget
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind")
}

func (v SessionsSearchTarget) MarshalJSON() ([]byte, error) {
	type wire SessionsSearchTarget
	return marshalWithExtra(wire(v), v.Extra, "kind")
}

// Searches the visible text of chat requests and responses, including the
// responses of deferred turns. Results are
// {@link ChatMessageSearchResult}s.
//
// Stability: 1.0 - Early development.
type ChatMessagesSearchTarget struct {
	Kind SearchTargetKind `json:"kind"`
	// The chats to search. MUST contain at least one chat URI.
	Chats []URI `json:"chats"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *ChatMessagesSearchTarget) UnmarshalJSON(data []byte) error {
	type wire ChatMessagesSearchTarget
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "chats")
}

func (v ChatMessagesSearchTarget) MarshalJSON() ([]byte, error) {
	type wire ChatMessagesSearchTarget
	return marshalWithExtra(wire(v), v.Extra, "kind", "chats")
}

// A matched span within {@link SearchMatch.text}: the half-open interval
// `[rangeStart, rangeEnd)` of character offsets, measured in UTF-16 code
// units, as in {@link CompletionItem.rangeStart}.
//
// Stability: 1.0 - Early development.
type SearchHighlight struct {
	// The start of the span.
	RangeStart int64 `json:"rangeStart"`
	// The end of the span, exclusive. MUST be greater than {@link rangeStart}
	// and at most the length of {@link SearchMatch.text}.
	RangeEnd int64 `json:"rangeEnd"`
}

// The matched text of a result, with the matched spans highlighted. The host
// chooses how much text around the match to include.
//
// Stability: 1.0 - Early development.
type SearchMatch struct {
	// The text to display.
	Text string `json:"text"`
	// The matched spans, in order. Spans MUST NOT overlap.
	Highlights []SearchHighlight `json:"highlights"`
}

// A file whose path matches. {@link SearchResultBase.resource} is the file;
// the match text is its path, usually relative to the root that contains it.
//
// Stability: 1.0 - Early development.
type FileNameSearchResult struct {
	// The resource that contains the match.
	Resource URI `json:"resource"`
	// The text to display, with the matched spans highlighted.
	Match SearchMatch `json:"match"`
	// How well the result matches; higher is better. Scores have no fixed
	// range, and are comparable across all results of one search. Clients
	// SHOULD show results in descending score order. A host that does not rank
	// results omits the score.
	Score *float64         `json:"score,omitempty"`
	Kind  SearchResultKind `json:"kind"`
}

// A match in the text of a file. {@link SearchResultBase.resource} is the
// file; the match text is the text around the match, usually its line.
//
// Stability: 1.0 - Early development.
type FileTextSearchResult struct {
	// The resource that contains the match.
	Resource URI `json:"resource"`
	// The text to display, with the matched spans highlighted.
	Match SearchMatch `json:"match"`
	// How well the result matches; higher is better. Scores have no fixed
	// range, and are comparable across all results of one search. Clients
	// SHOULD show results in descending score order. A host that does not rank
	// results omits the score.
	Score *float64         `json:"score,omitempty"`
	Kind  SearchResultKind `json:"kind"`
	// The location of the match in the file.
	Range TextRange `json:"range"`
}

// A session whose content matches. {@link SearchResultBase.resource} is the
// session URI.
//
// Stability: 1.0 - Early development.
type SessionSearchResult struct {
	// The resource that contains the match.
	Resource URI `json:"resource"`
	// The text to display, with the matched spans highlighted.
	Match SearchMatch `json:"match"`
	// How well the result matches; higher is better. Scores have no fixed
	// range, and are comparable across all results of one search. Clients
	// SHOULD show results in descending score order. A host that does not rank
	// results omits the score.
	Score *float64         `json:"score,omitempty"`
	Kind  SearchResultKind `json:"kind"`
	// The session's title.
	Title string `json:"title"`
}

// A match in a chat request or response. {@link SearchResultBase.resource}
// is the chat URI.
//
// Stability: 1.0 - Early development.
type ChatMessageSearchResult struct {
	// The resource that contains the match.
	Resource URI `json:"resource"`
	// The text to display, with the matched spans highlighted.
	Match SearchMatch `json:"match"`
	// How well the result matches; higher is better. Scores have no fixed
	// range, and are comparable across all results of one search. Clients
	// SHOULD show results in descending score order. A host that does not rank
	// results omits the score.
	Score *float64         `json:"score,omitempty"`
	Kind  SearchResultKind `json:"kind"`
	// The chat's title.
	Title string `json:"title"`
	// The ID of the turn that contains the match.
	TurnId string `json:"turnId"`
}

// The query changed and the host has not replaced the results yet. Clients
// MAY show the previous query's results differently, for example dimmed.
//
// Stability: 1.0 - Early development.
type SearchPendingLifecycleState struct {
	Status SearchLifecycleStatus `json:"status"`
}

// The host is searching and may add more results.
//
// Stability: 1.0 - Early development.
type SearchRunningLifecycleState struct {
	Status SearchLifecycleStatus `json:"status"`
}

// The host found every result for the query. A host that watches the
// searched files, sessions, or chats MAY still change the results later.
//
// Stability: 1.0 - Early development.
type SearchCompletedLifecycleState struct {
	Status SearchLifecycleStatus `json:"status"`
	// Why the search completed.
	Reason SearchCompletionReason `json:"reason"`
}

// The search failed. Results found before the failure remain in
// {@link SearchState.results}.
//
// Stability: 1.0 - Early development.
type SearchFailedLifecycleState struct {
	Status SearchLifecycleStatus `json:"status"`
	// Why the search failed, for example an invalid regular expression.
	Error ErrorInfo `json:"error"`
}

// Full state for one search, returned when a client subscribes to its
// `ahp-search:` URI.
//
// Stability: 1.0 - Early development.
type SearchState struct {
	// The current query.
	Query SearchQuery `json:"query"`
	// Results in the order the host found them. Sort by
	// {@link SearchResultBase.score} to rank them. While {@link lifecycle} is
	// {@link SearchLifecycleStatus.Pending | pending}, these are results for the
	// previous query.
	Results []SearchResult `json:"results"`
	// Where the search is in its lifecycle.
	Lifecycle SearchLifecycleState `json:"lifecycle"`
}

// Instructions for the model.
//
// System messages come before every other message. A host whose model takes
// one system prompt joins them in order.
//
// Stability: 1.0 - Early development.
type ModelSystemMessage struct {
	Role ModelMessageRole `json:"role"`
	// The message's text. At least one part.
	Parts []ModelTextPart `json:"parts"`
}

// Input from the caller: text, inline data, and the results of tool calls.
//
// A user message that answers tool calls lists its
// {@link ModelToolResultPart | `toolResult`} parts before any other parts.
//
// Stability: 1.0 - Early development.
type ModelUserMessage struct {
	Role ModelMessageRole `json:"role"`
	// The message's parts. At least one part.
	Parts []ModelUserPart `json:"parts"`
}

// Output from a model, sent back as history.
//
// A client builds one from a completed response's
// {@link ModelResponseState.parts | parts}, or from its own API's history.
// Every tool call part is answered by exactly one
// {@link ModelToolResultPart | `toolResult`} with the same `toolCallId` in the
// user message that immediately follows.
//
// Stability: 1.0 - Early development.
type ModelAssistantMessage struct {
	Role ModelMessageRole `json:"role"`
	// The message's parts. At least one part.
	Parts []ModelAssistantPart `json:"parts"`
	// The {@link ModelResponseCompletedLifecycleState.continuation | continuation}
	// of the response these parts came from, if any. Opaque to clients.
	Continuation *string `json:"continuation,omitempty"`
}

// A tool call the model made. The caller runs the tool and sends its result
// back in a {@link ModelToolResultPart} in a later call.
//
// Stability: 1.0 - Early development.
type ModelToolCall struct {
	// Identifier of the call, unique within a model call.
	ToolCallId string `json:"toolCallId"`
	// The name of a tool in the call's `tools`.
	ToolName string `json:"toolName"`
	// The tool's arguments: a JSON object that matches the tool's `inputSchema`.
	Input map[string]json.RawMessage `json:"input"`
}

// A tool call in a model response, with the same envelope as the chat
// channel's {@link ToolCallResponsePart}. It carries a request for the caller
// to run instead of a {@link ToolCallState}.
//
// Stability: 1.0 - Early development.
type ModelToolCallResponsePart struct {
	Kind ResponsePartKind `json:"kind"`
	// The tool call.
	ToolCall ModelToolCall `json:"toolCall"`
}

// Plain text in a user or system message.
//
// Stability: 1.0 - Early development.
type ModelTextPart struct {
	Kind ModelInputPartKind `json:"kind"`
	// The text.
	Text string `json:"text"`
}

// Inline binary content, such as an image.
//
// An image needs a model whose {@link SessionModelInfo.supportsVision} is
// `true`. A host MAY reject a content type it can't pass to the model with
// `InvalidParams`.
//
// Stability: 1.0 - Early development.
type ModelDataPart struct {
	Kind ModelInputPartKind `json:"kind"`
	// Base64-encoded data.
	Data string `json:"data"`
	// Content type, for example `image/png`.
	ContentType string `json:"contentType"`
}

// The result of a tool call, sent back by the caller.
//
// It answers a call from the assistant message just before the user message
// that carries it.
//
// Stability: 1.0 - Early development.
type ModelToolResultPart struct {
	Kind ModelInputPartKind `json:"kind"`
	// The {@link ModelToolCall.toolCallId | toolCallId} of the call this answers.
	ToolCallId string `json:"toolCallId"`
	// The tool's output.
	Content []ModelToolResultContent `json:"content"`
	// The tool failed. Defaults to `false`.
	IsError *bool `json:"isError,omitempty"`
}

// The model call is queued or running, and the host may add parts.
//
// Stability: 1.0 - Early development.
type ModelResponseRunningLifecycleState struct {
	Status ModelResponseLifecycleStatus `json:"status"`
}

// The model finished. The host dispatches nothing more on the channel.
//
// Stability: 1.0 - Early development.
type ModelResponseCompletedLifecycleState struct {
	Status ModelResponseLifecycleStatus `json:"status"`
	// Why the model stopped.
	Reason ModelStopReason `json:"reason"`
	// Token usage, when the host knows it.
	Usage *UsageInfo `json:"usage,omitempty"`
	// Opaque provider state for continuing the conversation. The client sends
	// it back as {@link ModelAssistantMessage.continuation} on the assistant
	// message it builds from {@link ModelResponseState.parts}.
	Continuation *string `json:"continuation,omitempty"`
}

// The model call failed. Parts produced before the failure remain in
// {@link ModelResponseState.parts}. The host dispatches nothing more on the
// channel.
//
// Stability: 1.0 - Early development.
type ModelResponseFailedLifecycleState struct {
	Status ModelResponseLifecycleStatus `json:"status"`
	// Why the call failed. Its `errorCode` is set when an AHP code applies, and
	// its `errorType` is a well-known value such as `rateLimited` when one fits.
	Error ErrorInfo `json:"error"`
}

// Full state for one model response, returned when the creating client
// subscribes to its `ahp-model-response:` URI.
//
// A new response starts with no parts and a
// {@link ModelResponseLifecycleStatus.Running | running} lifecycle.
//
// Stability: 1.0 - Early development.
type ModelResponseState struct {
	// The model's output so far, in order.
	Parts []ModelAssistantPart `json:"parts"`
	// Where the response is in its lifecycle.
	Lifecycle ModelResponseLifecycleState `json:"lifecycle"`
}

// ─── Customization Enablement Union ───────────────────────────────────────

// CustomizationEnablement is a single explicit customization enablement decision.
type CustomizationEnablement struct {
	Value isCustomizationEnablement
}

type isCustomizationEnablement interface{ isCustomizationEnablement() }

type CustomizationEnablementGlobal struct {
	Kind    string `json:"kind"`
	Enabled bool   `json:"enabled"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *CustomizationEnablementGlobal) UnmarshalJSON(data []byte) error {
	type wire CustomizationEnablementGlobal
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "enabled")
}

func (v CustomizationEnablementGlobal) MarshalJSON() ([]byte, error) {
	type wire CustomizationEnablementGlobal
	return marshalWithExtra(wire(v), v.Extra, "kind", "enabled")
}

func (*CustomizationEnablementGlobal) isCustomizationEnablement() {}

type CustomizationEnablementWorkspace struct {
	Kind    string `json:"kind"`
	URI     URI    `json:"uri"`
	Enabled bool   `json:"enabled"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *CustomizationEnablementWorkspace) UnmarshalJSON(data []byte) error {
	type wire CustomizationEnablementWorkspace
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "uri", "enabled")
}

func (v CustomizationEnablementWorkspace) MarshalJSON() ([]byte, error) {
	type wire CustomizationEnablementWorkspace
	return marshalWithExtra(wire(v), v.Extra, "kind", "uri", "enabled")
}

func (*CustomizationEnablementWorkspace) isCustomizationEnablement() {}

type CustomizationEnablementSession struct {
	Kind    string `json:"kind"`
	Enabled bool   `json:"enabled"`
	// Extra contains unrecognized wire members retained for full-object edits.
	Extra map[string]json.RawMessage `json:"-"`
}

func (v *CustomizationEnablementSession) UnmarshalJSON(data []byte) error {
	type wire CustomizationEnablementSession
	return unmarshalWithExtra(data, (*wire)(v), &v.Extra, "kind", "enabled")
}

func (v CustomizationEnablementSession) MarshalJSON() ([]byte, error) {
	type wire CustomizationEnablementSession
	return marshalWithExtra(wire(v), v.Extra, "kind", "enabled")
}

func (*CustomizationEnablementSession) isCustomizationEnablement() {}

func (e *CustomizationEnablement) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "global":
		var value CustomizationEnablementGlobal
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		e.Value = &value
	case "workspace":
		var value CustomizationEnablementWorkspace
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		e.Value = &value
	case "session":
		var value CustomizationEnablementSession
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		e.Value = &value
	default:
		return &json.UnmarshalTypeError{Value: "CustomizationEnablement"}
	}
	return nil
}

func (e CustomizationEnablement) MarshalJSON() ([]byte, error) {
	if e.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(e.Value)
}

// ToolInput is raw tool input represented inline or by content reference.
type ToolInput struct {
	Inline     *string
	ContentRef *ContentRef
}

func (t ToolInput) MarshalJSON() ([]byte, error) {
	if t.Inline != nil {
		return json.Marshal(*t.Inline)
	}
	if t.ContentRef != nil {
		return json.Marshal(t.ContentRef)
	}
	return []byte("null"), nil
}

func (t *ToolInput) UnmarshalJSON(data []byte) error {
	*t = ToolInput{}
	var inline string
	if err := json.Unmarshal(data, &inline); err == nil {
		t.Inline = &inline
		return nil
	}
	var ref ContentRef
	if err := json.Unmarshal(data, &ref); err != nil {
		return err
	}
	t.ContentRef = &ref
	return nil
}

// ─── Discriminated Unions ─────────────────────────────────────────────

// ResponsePart is a single part of a response stream (text, tool call, reasoning, content reference).
type ResponsePart struct {
	Value isResponsePart
}

// isResponsePart is the marker interface implemented by every
// concrete variant of ResponsePart.
type isResponsePart interface{ isResponsePart() }

func (*MarkdownResponsePart) isResponsePart()           {}
func (*ResourceResponsePart) isResponsePart()           {}
func (*ToolCallResponsePart) isResponsePart()           {}
func (*ReasoningResponsePart) isResponsePart()          {}
func (*SystemNotificationResponsePart) isResponsePart() {}
func (*InputRequestResponsePart) isResponsePart()       {}
func (*ErrorResponsePart) isResponsePart()              {}

// ResponsePartUnknown carries an unrecognized ResponsePart variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ResponsePartUnknown struct {
	Raw json.RawMessage
}

func (*ResponsePartUnknown) isResponsePart() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *ResponsePart) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "markdown":
		var value MarkdownResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "contentRef":
		var value ResourceResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "toolCall":
		var value ToolCallResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "reasoning":
		var value ReasoningResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "systemNotification":
		var value SystemNotificationResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "inputRequest":
		var value InputRequestResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "error":
		var value ErrorResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ResponsePartUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ResponsePart) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ResponsePartUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ToolCallState is the full tool call lifecycle state.
type ToolCallState struct {
	Value isToolCallState
}

// isToolCallState is the marker interface implemented by every
// concrete variant of ToolCallState.
type isToolCallState interface{ isToolCallState() }

func (*ToolCallStreamingState) isToolCallState()                 {}
func (*ToolCallPendingConfirmationState) isToolCallState()       {}
func (*ToolCallRunningState) isToolCallState()                   {}
func (*ToolCallAuthRequiredState) isToolCallState()              {}
func (*ToolCallPendingResultConfirmationState) isToolCallState() {}
func (*ToolCallCompletedState) isToolCallState()                 {}
func (*ToolCallCancelledState) isToolCallState()                 {}

// ToolCallStateUnknown carries an unrecognized ToolCallState variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ToolCallStateUnknown struct {
	Raw json.RawMessage
}

func (*ToolCallStateUnknown) isToolCallState() {}

// UnmarshalJSON decodes the variant indicated by the "status" discriminator.
func (u *ToolCallState) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "status")
	if err != nil {
		return err
	}
	switch disc {
	case "streaming":
		var value ToolCallStreamingState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "pending-confirmation":
		var value ToolCallPendingConfirmationState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "running":
		var value ToolCallRunningState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "auth-required":
		var value ToolCallAuthRequiredState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "pending-result-confirmation":
		var value ToolCallPendingResultConfirmationState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "completed":
		var value ToolCallCompletedState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "cancelled":
		var value ToolCallCancelledState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ToolCallStateUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ToolCallState) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ToolCallStateUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ToolCallConfirmationState is a tool call blocked on parameter- or result-confirmation.
type ToolCallConfirmationState struct {
	Value isToolCallConfirmationState
}

// isToolCallConfirmationState is the marker interface implemented by every
// concrete variant of ToolCallConfirmationState.
type isToolCallConfirmationState interface{ isToolCallConfirmationState() }

func (*ToolCallPendingConfirmationState) isToolCallConfirmationState()       {}
func (*ToolCallPendingResultConfirmationState) isToolCallConfirmationState() {}

// ToolCallConfirmationStateUnknown carries an unrecognized ToolCallConfirmationState variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ToolCallConfirmationStateUnknown struct {
	Raw json.RawMessage
}

func (*ToolCallConfirmationStateUnknown) isToolCallConfirmationState() {}

// UnmarshalJSON decodes the variant indicated by the "status" discriminator.
func (u *ToolCallConfirmationState) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "status")
	if err != nil {
		return err
	}
	switch disc {
	case "pending-confirmation":
		var value ToolCallPendingConfirmationState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "pending-result-confirmation":
		var value ToolCallPendingResultConfirmationState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ToolCallConfirmationStateUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ToolCallConfirmationState) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ToolCallConfirmationStateUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// TerminalClaim identifies who currently holds a terminal.
type TerminalClaim struct {
	Value isTerminalClaim
}

// isTerminalClaim is the marker interface implemented by every
// concrete variant of TerminalClaim.
type isTerminalClaim interface{ isTerminalClaim() }

func (*TerminalClientClaim) isTerminalClaim()  {}
func (*TerminalSessionClaim) isTerminalClaim() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *TerminalClaim) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("TerminalClaim", "kind")
	}
	switch disc {
	case "client":
		var value TerminalClientClaim
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "session":
		var value TerminalSessionClaim
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		return unknownDiscriminatorError("TerminalClaim", "kind", disc)
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u TerminalClaim) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// TerminalContentPart is a content part within terminal output.
type TerminalContentPart struct {
	Value isTerminalContentPart
}

// isTerminalContentPart is the marker interface implemented by every
// concrete variant of TerminalContentPart.
type isTerminalContentPart interface{ isTerminalContentPart() }

func (*TerminalUnclassifiedPart) isTerminalContentPart() {}
func (*TerminalCommandPart) isTerminalContentPart()      {}

// TerminalContentPartUnknown carries an unrecognized TerminalContentPart variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type TerminalContentPartUnknown struct {
	Raw json.RawMessage
}

func (*TerminalContentPartUnknown) isTerminalContentPart() {}

// UnmarshalJSON decodes the variant indicated by the "type" discriminator.
func (u *TerminalContentPart) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "type")
	if err != nil {
		return err
	}
	switch disc {
	case "unclassified":
		var value TerminalUnclassifiedPart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "command":
		var value TerminalCommandPart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &TerminalContentPartUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u TerminalContentPart) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*TerminalContentPartUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ChatInputQuestion is one question within a chat input request.
type ChatInputQuestion struct {
	Value isChatInputQuestion
}

// isChatInputQuestion is the marker interface implemented by every
// concrete variant of ChatInputQuestion.
type isChatInputQuestion interface{ isChatInputQuestion() }

func (*ChatInputTextQuestion) isChatInputQuestion()         {}
func (*ChatInputNumberQuestion) isChatInputQuestion()       {}
func (*ChatInputBooleanQuestion) isChatInputQuestion()      {}
func (*ChatInputSingleSelectQuestion) isChatInputQuestion() {}
func (*ChatInputMultiSelectQuestion) isChatInputQuestion()  {}

// ChatInputQuestionUnknown carries an unrecognized ChatInputQuestion variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ChatInputQuestionUnknown struct {
	Raw json.RawMessage
}

func (*ChatInputQuestionUnknown) isChatInputQuestion() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *ChatInputQuestion) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "text":
		var value ChatInputTextQuestion
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "number":
		var value ChatInputNumberQuestion
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "integer":
		var value ChatInputNumberQuestion
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "boolean":
		var value ChatInputBooleanQuestion
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "single-select":
		var value ChatInputSingleSelectQuestion
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "multi-select":
		var value ChatInputMultiSelectQuestion
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ChatInputQuestionUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ChatInputQuestion) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ChatInputQuestionUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ChatInputAnswerValue is the value captured for one answer.
type ChatInputAnswerValue struct {
	Value isChatInputAnswerValue
}

// isChatInputAnswerValue is the marker interface implemented by every
// concrete variant of ChatInputAnswerValue.
type isChatInputAnswerValue interface{ isChatInputAnswerValue() }

func (*ChatInputTextAnswerValue) isChatInputAnswerValue()         {}
func (*ChatInputNumberAnswerValue) isChatInputAnswerValue()       {}
func (*ChatInputBooleanAnswerValue) isChatInputAnswerValue()      {}
func (*ChatInputSelectedAnswerValue) isChatInputAnswerValue()     {}
func (*ChatInputSelectedManyAnswerValue) isChatInputAnswerValue() {}

// ChatInputAnswerValueUnknown carries an unrecognized ChatInputAnswerValue variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ChatInputAnswerValueUnknown struct {
	Raw json.RawMessage
}

func (*ChatInputAnswerValueUnknown) isChatInputAnswerValue() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *ChatInputAnswerValue) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "text":
		var value ChatInputTextAnswerValue
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "number":
		var value ChatInputNumberAnswerValue
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "boolean":
		var value ChatInputBooleanAnswerValue
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "selected":
		var value ChatInputSelectedAnswerValue
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "selected-many":
		var value ChatInputSelectedManyAnswerValue
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ChatInputAnswerValueUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ChatInputAnswerValue) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ChatInputAnswerValueUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ChatInputAnswer is a draft, submitted, or skipped answer for one question.
type ChatInputAnswer struct {
	Value isChatInputAnswer
}

// isChatInputAnswer is the marker interface implemented by every
// concrete variant of ChatInputAnswer.
type isChatInputAnswer interface{ isChatInputAnswer() }

func (*ChatInputAnswered) isChatInputAnswer() {}
func (*ChatInputSkipped) isChatInputAnswer()  {}

// UnmarshalJSON decodes the variant indicated by the "state" discriminator.
func (u *ChatInputAnswer) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "state")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("ChatInputAnswer", "state")
	}
	switch disc {
	case "draft":
		var value ChatInputAnswered
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "submitted":
		var value ChatInputAnswered
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "skipped":
		var value ChatInputSkipped
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		return unknownDiscriminatorError("ChatInputAnswer", "state", disc)
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ChatInputAnswer) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ToolResultContent is a content block in a tool result.
type ToolResultContent struct {
	Value isToolResultContent
}

// isToolResultContent is the marker interface implemented by every
// concrete variant of ToolResultContent.
type isToolResultContent interface{ isToolResultContent() }

func (*ToolResultTextContent) isToolResultContent()             {}
func (*ToolResultEmbeddedResourceContent) isToolResultContent() {}
func (*ToolResultResourceContent) isToolResultContent()         {}
func (*ToolResultFileEditContent) isToolResultContent()         {}
func (*ToolResultTerminalContent) isToolResultContent()         {}
func (*ToolResultSubagentContent) isToolResultContent()         {}

// ToolResultContentUnknown carries an unrecognized ToolResultContent variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ToolResultContentUnknown struct {
	Raw json.RawMessage
}

func (*ToolResultContentUnknown) isToolResultContent() {}

// UnmarshalJSON decodes the variant indicated by the "type" discriminator.
func (u *ToolResultContent) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "type")
	if err != nil {
		return err
	}
	switch disc {
	case "text":
		var value ToolResultTextContent
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "embeddedResource":
		var value ToolResultEmbeddedResourceContent
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "resource":
		var value ToolResultResourceContent
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "fileEdit":
		var value ToolResultFileEditContent
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "terminal":
		var value ToolResultTerminalContent
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "subagent":
		var value ToolResultSubagentContent
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ToolResultContentUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ToolResultContent) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ToolResultContentUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// MessageAttachment is an attachment associated with a Message.
type MessageAttachment struct {
	Value isMessageAttachment
}

// isMessageAttachment is the marker interface implemented by every
// concrete variant of MessageAttachment.
type isMessageAttachment interface{ isMessageAttachment() }

func (*SimpleMessageAttachment) isMessageAttachment()           {}
func (*MessageEmbeddedResourceAttachment) isMessageAttachment() {}
func (*MessageResourceAttachment) isMessageAttachment()         {}
func (*MessageAnnotationsAttachment) isMessageAttachment()      {}
func (*MessageChatAttachment) isMessageAttachment()             {}

// MessageAttachmentUnknown carries an unrecognized MessageAttachment variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type MessageAttachmentUnknown struct {
	Raw json.RawMessage
}

func (*MessageAttachmentUnknown) isMessageAttachment() {}

// UnmarshalJSON decodes the variant indicated by the "type" discriminator.
func (u *MessageAttachment) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "type")
	if err != nil {
		return err
	}
	switch disc {
	case "simple":
		var value SimpleMessageAttachment
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "embeddedResource":
		var value MessageEmbeddedResourceAttachment
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "resource":
		var value MessageResourceAttachment
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "annotations":
		var value MessageAnnotationsAttachment
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "chat":
		var value MessageChatAttachment
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &MessageAttachmentUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u MessageAttachment) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*MessageAttachmentUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// Customization is a top-level customization (plugin, directory, or bare MCP server).
type Customization struct {
	Value isCustomization
}

// isCustomization is the marker interface implemented by every
// concrete variant of Customization.
type isCustomization interface{ isCustomization() }

func (*PluginCustomization) isCustomization()    {}
func (*DirectoryCustomization) isCustomization() {}
func (*McpServerCustomization) isCustomization() {}

// CustomizationUnknown carries an unrecognized Customization variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type CustomizationUnknown struct {
	Raw json.RawMessage
}

func (*CustomizationUnknown) isCustomization() {}

// UnmarshalJSON decodes the variant indicated by the "type" discriminator.
func (u *Customization) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "type")
	if err != nil {
		return err
	}
	switch disc {
	case "plugin":
		var value PluginCustomization
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "directory":
		var value DirectoryCustomization
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "mcpServer":
		var value McpServerCustomization
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &CustomizationUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u Customization) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*CustomizationUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ChildCustomization is a child customization living inside a plugin or directory.
type ChildCustomization struct {
	Value isChildCustomization
}

// isChildCustomization is the marker interface implemented by every
// concrete variant of ChildCustomization.
type isChildCustomization interface{ isChildCustomization() }

func (*AgentCustomization) isChildCustomization()     {}
func (*SkillCustomization) isChildCustomization()     {}
func (*PromptCustomization) isChildCustomization()    {}
func (*RuleCustomization) isChildCustomization()      {}
func (*HookCustomization) isChildCustomization()      {}
func (*McpServerCustomization) isChildCustomization() {}

// ChildCustomizationUnknown carries an unrecognized ChildCustomization variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ChildCustomizationUnknown struct {
	Raw json.RawMessage
}

func (*ChildCustomizationUnknown) isChildCustomization() {}

// UnmarshalJSON decodes the variant indicated by the "type" discriminator.
func (u *ChildCustomization) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "type")
	if err != nil {
		return err
	}
	switch disc {
	case "agent":
		var value AgentCustomization
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "skill":
		var value SkillCustomization
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "prompt":
		var value PromptCustomization
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "rule":
		var value RuleCustomization
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "hook":
		var value HookCustomization
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "mcpServer":
		var value McpServerCustomization
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ChildCustomizationUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ChildCustomization) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ChildCustomizationUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// CustomizationLoadState is the host-reported load state for a container customization.
type CustomizationLoadState struct {
	Value isCustomizationLoadState
}

// isCustomizationLoadState is the marker interface implemented by every
// concrete variant of CustomizationLoadState.
type isCustomizationLoadState interface{ isCustomizationLoadState() }

func (*CustomizationLoadingState) isCustomizationLoadState()  {}
func (*CustomizationLoadedState) isCustomizationLoadState()   {}
func (*CustomizationDegradedState) isCustomizationLoadState() {}
func (*CustomizationErrorState) isCustomizationLoadState()    {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *CustomizationLoadState) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("CustomizationLoadState", "kind")
	}
	switch disc {
	case "loading":
		var value CustomizationLoadingState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "loaded":
		var value CustomizationLoadedState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "degraded":
		var value CustomizationDegradedState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "error":
		var value CustomizationErrorState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		return unknownDiscriminatorError("CustomizationLoadState", "kind", disc)
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u CustomizationLoadState) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// McpServerState is the discriminated lifecycle status of an MCP server customization.
type McpServerState struct {
	Value isMcpServerState
}

// isMcpServerState is the marker interface implemented by every
// concrete variant of McpServerState.
type isMcpServerState interface{ isMcpServerState() }

func (*McpServerStartingState) isMcpServerState()     {}
func (*McpServerReadyState) isMcpServerState()        {}
func (*McpServerAuthRequiredState) isMcpServerState() {}
func (*McpServerErrorState) isMcpServerState()        {}
func (*McpServerStoppedState) isMcpServerState()      {}

// McpServerStateUnknown carries an unrecognized McpServerState variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type McpServerStateUnknown struct {
	Raw json.RawMessage
}

func (*McpServerStateUnknown) isMcpServerState() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *McpServerState) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "starting":
		var value McpServerStartingState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "ready":
		var value McpServerReadyState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "authRequired":
		var value McpServerAuthRequiredState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "error":
		var value McpServerErrorState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "stopped":
		var value McpServerStoppedState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &McpServerStateUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u McpServerState) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*McpServerStateUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ModelSourceState is the discriminated lifecycle status of a registered model source.
type ModelSourceState struct {
	Value isModelSourceState
}

// isModelSourceState is the marker interface implemented by every
// concrete variant of ModelSourceState.
type isModelSourceState interface{ isModelSourceState() }

func (*ModelSourceStartingState) isModelSourceState()     {}
func (*ModelSourceReadyState) isModelSourceState()        {}
func (*ModelSourceAuthRequiredState) isModelSourceState() {}
func (*ModelSourceErrorState) isModelSourceState()        {}

// ModelSourceStateUnknown carries an unrecognized ModelSourceState variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ModelSourceStateUnknown struct {
	Raw json.RawMessage
}

func (*ModelSourceStateUnknown) isModelSourceState() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *ModelSourceState) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "starting":
		var value ModelSourceStartingState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "ready":
		var value ModelSourceReadyState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "authRequired":
		var value ModelSourceAuthRequiredState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "error":
		var value ModelSourceErrorState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ModelSourceStateUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ModelSourceState) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ModelSourceStateUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ToolCallContributor identifies the contributor (client or MCP server) of a tool call.
type ToolCallContributor struct {
	Value isToolCallContributor
}

// isToolCallContributor is the marker interface implemented by every
// concrete variant of ToolCallContributor.
type isToolCallContributor interface{ isToolCallContributor() }

func (*ToolCallClientContributor) isToolCallContributor() {}
func (*ToolCallMcpContributor) isToolCallContributor()    {}

// ToolCallContributorUnknown carries an unrecognized ToolCallContributor variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ToolCallContributorUnknown struct {
	Raw json.RawMessage
}

func (*ToolCallContributorUnknown) isToolCallContributor() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *ToolCallContributor) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "client":
		var value ToolCallClientContributor
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "mcp":
		var value ToolCallMcpContributor
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ToolCallContributorUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ToolCallContributor) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ToolCallContributorUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ToolCallRiskAssessment is an asynchronous model-judge risk assessment.
type ToolCallRiskAssessment struct {
	Value isToolCallRiskAssessment
}

// isToolCallRiskAssessment is the marker interface implemented by every
// concrete variant of ToolCallRiskAssessment.
type isToolCallRiskAssessment interface{ isToolCallRiskAssessment() }

func (*ToolCallRiskAssessmentLoadingState) isToolCallRiskAssessment()  {}
func (*ToolCallRiskAssessmentCompleteState) isToolCallRiskAssessment() {}

// ToolCallRiskAssessmentUnknown carries an unrecognized ToolCallRiskAssessment variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ToolCallRiskAssessmentUnknown struct {
	Raw json.RawMessage
}

func (*ToolCallRiskAssessmentUnknown) isToolCallRiskAssessment() {}

// UnmarshalJSON decodes the variant indicated by the "status" discriminator.
func (u *ToolCallRiskAssessment) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "status")
	if err != nil {
		return err
	}
	switch disc {
	case "loading":
		var value ToolCallRiskAssessmentLoadingState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "complete":
		var value ToolCallRiskAssessmentCompleteState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ToolCallRiskAssessmentUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ToolCallRiskAssessment) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ToolCallRiskAssessmentUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// TerminalLifecycleState is the current lifecycle of a terminal process.
type TerminalLifecycleState struct {
	Value isTerminalLifecycleState
}

// isTerminalLifecycleState is the marker interface implemented by every
// concrete variant of TerminalLifecycleState.
type isTerminalLifecycleState interface{ isTerminalLifecycleState() }

func (*TerminalRunningLifecycleState) isTerminalLifecycleState() {}
func (*TerminalExitedLifecycleState) isTerminalLifecycleState()  {}

// UnmarshalJSON decodes the variant indicated by the "status" discriminator.
func (u *TerminalLifecycleState) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "status")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("TerminalLifecycleState", "status")
	}
	switch disc {
	case "running":
		var value TerminalRunningLifecycleState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "exited":
		var value TerminalExitedLifecycleState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		return unknownDiscriminatorError("TerminalLifecycleState", "status", disc)
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u TerminalLifecycleState) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// SessionInputRequest is one outstanding piece of input a session is blocked on, aggregated across all chats.
type SessionInputRequest struct {
	Value isSessionInputRequest
}

// isSessionInputRequest is the marker interface implemented by every
// concrete variant of SessionInputRequest.
type isSessionInputRequest interface{ isSessionInputRequest() }

func (*SessionChatInputRequest) isSessionInputRequest()           {}
func (*SessionToolConfirmationRequest) isSessionInputRequest()    {}
func (*SessionToolClientExecutionRequest) isSessionInputRequest() {}
func (*SessionToolAuthenticationRequest) isSessionInputRequest()  {}

// SessionInputRequestUnknown carries an unrecognized SessionInputRequest variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type SessionInputRequestUnknown struct {
	Raw json.RawMessage
}

func (*SessionInputRequestUnknown) isSessionInputRequest() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *SessionInputRequest) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "chatInput":
		var value SessionChatInputRequest
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "toolConfirmation":
		var value SessionToolConfirmationRequest
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "toolClientExecution":
		var value SessionToolClientExecutionRequest
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "toolAuthentication":
		var value SessionToolAuthenticationRequest
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &SessionInputRequestUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u SessionInputRequest) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*SessionInputRequestUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// BackgroundWork is work that keeps running after the tool call that started it returns and will resume the owning chat when it finishes.
type BackgroundWork struct {
	Value isBackgroundWork
}

// isBackgroundWork is the marker interface implemented by every
// concrete variant of BackgroundWork.
type isBackgroundWork interface{ isBackgroundWork() }

func (*BackgroundShellWork) isBackgroundWork()    {}
func (*BackgroundSubagentWork) isBackgroundWork() {}

// BackgroundWorkUnknown carries an unrecognized BackgroundWork variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type BackgroundWorkUnknown struct {
	Raw json.RawMessage
}

func (*BackgroundWorkUnknown) isBackgroundWork() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *BackgroundWork) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "shell":
		var value BackgroundShellWork
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "subagent":
		var value BackgroundSubagentWork
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &BackgroundWorkUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u BackgroundWork) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*BackgroundWorkUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// SessionOrigin is the durable origin of a session.
type SessionOrigin struct {
	Value isSessionOrigin
}

// isSessionOrigin is the marker interface implemented by every
// concrete variant of SessionOrigin.
type isSessionOrigin interface{ isSessionOrigin() }

func (*AutomationSessionOrigin) isSessionOrigin() {}

// SessionOriginUnknown carries an unrecognized SessionOrigin variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type SessionOriginUnknown struct {
	Raw json.RawMessage
}

func (*SessionOriginUnknown) isSessionOrigin() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *SessionOrigin) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "automation":
		var value AutomationSessionOrigin
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &SessionOriginUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u SessionOrigin) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*SessionOriginUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *AutomationSessionOrigin:
		object["kind"] = json.RawMessage("\"automation\"")
	}
	return json.Marshal(object)
}

// AutomationTrigger is an automatic trigger for an automation.
type AutomationTrigger struct {
	Value isAutomationTrigger
}

// isAutomationTrigger is the marker interface implemented by every
// concrete variant of AutomationTrigger.
type isAutomationTrigger interface{ isAutomationTrigger() }

func (*AutomationScheduleTrigger) isAutomationTrigger() {}
func (*AutomationEventTrigger) isAutomationTrigger()    {}
func (*AutomationOneTimeTrigger) isAutomationTrigger()  {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *AutomationTrigger) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("AutomationTrigger", "kind")
	}
	switch disc {
	case "schedule":
		var value AutomationScheduleTrigger
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "event":
		var value AutomationEventTrigger
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "oneTime":
		var value AutomationOneTimeTrigger
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		return unknownDiscriminatorError("AutomationTrigger", "kind", disc)
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u AutomationTrigger) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *AutomationScheduleTrigger:
		object["kind"] = json.RawMessage("\"schedule\"")
	case *AutomationEventTrigger:
		object["kind"] = json.RawMessage("\"event\"")
	case *AutomationOneTimeTrigger:
		object["kind"] = json.RawMessage("\"oneTime\"")
	}
	return json.Marshal(object)
}

// AutomationDisableCondition is an automation's self-disable rule.
type AutomationDisableCondition struct {
	Value isAutomationDisableCondition
}

// isAutomationDisableCondition is the marker interface implemented by every
// concrete variant of AutomationDisableCondition.
type isAutomationDisableCondition interface{ isAutomationDisableCondition() }

func (*AutomationAfterRunsCondition) isAutomationDisableCondition() {}
func (*AutomationAfterDateCondition) isAutomationDisableCondition() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *AutomationDisableCondition) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("AutomationDisableCondition", "kind")
	}
	switch disc {
	case "afterRuns":
		var value AutomationAfterRunsCondition
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "afterDate":
		var value AutomationAfterDateCondition
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		return unknownDiscriminatorError("AutomationDisableCondition", "kind", disc)
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u AutomationDisableCondition) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *AutomationAfterRunsCondition:
		object["kind"] = json.RawMessage("\"afterRuns\"")
	case *AutomationAfterDateCondition:
		object["kind"] = json.RawMessage("\"afterDate\"")
	}
	return json.Marshal(object)
}

// AutomationTarget is where an automation's runs send their message.
type AutomationTarget struct {
	Value isAutomationTarget
}

// isAutomationTarget is the marker interface implemented by every
// concrete variant of AutomationTarget.
type isAutomationTarget interface{ isAutomationTarget() }

func (*AutomationNewSessionTarget) isAutomationTarget()      {}
func (*AutomationPreviousSessionTarget) isAutomationTarget() {}
func (*AutomationChatTarget) isAutomationTarget()            {}

// AutomationTargetUnknown carries an unrecognized AutomationTarget variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type AutomationTargetUnknown struct {
	Raw json.RawMessage
}

func (*AutomationTargetUnknown) isAutomationTarget() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *AutomationTarget) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "newSession":
		var value AutomationNewSessionTarget
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "previousSession":
		var value AutomationPreviousSessionTarget
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "chat":
		var value AutomationChatTarget
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &AutomationTargetUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u AutomationTarget) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*AutomationTargetUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *AutomationNewSessionTarget:
		object["kind"] = json.RawMessage("\"newSession\"")
	case *AutomationPreviousSessionTarget:
		object["kind"] = json.RawMessage("\"previousSession\"")
	case *AutomationChatTarget:
		object["kind"] = json.RawMessage("\"chat\"")
	}
	return json.Marshal(object)
}

// AutomationRunOrigin describes how an automation run was created.
type AutomationRunOrigin struct {
	Value isAutomationRunOrigin
}

// isAutomationRunOrigin is the marker interface implemented by every
// concrete variant of AutomationRunOrigin.
type isAutomationRunOrigin interface{ isAutomationRunOrigin() }

func (*AutomationManualRunOrigin) isAutomationRunOrigin()    {}
func (*AutomationTriggeredRunOrigin) isAutomationRunOrigin() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *AutomationRunOrigin) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("AutomationRunOrigin", "kind")
	}
	switch disc {
	case "manual":
		var value AutomationManualRunOrigin
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "trigger":
		var value AutomationTriggeredRunOrigin
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		return unknownDiscriminatorError("AutomationRunOrigin", "kind", disc)
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u AutomationRunOrigin) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *AutomationManualRunOrigin:
		object["kind"] = json.RawMessage("\"manual\"")
	case *AutomationTriggeredRunOrigin:
		object["kind"] = json.RawMessage("\"trigger\"")
	}
	return json.Marshal(object)
}

// AutomationRunLifecycle is the lifecycle of an automation run.
type AutomationRunLifecycle struct {
	Value isAutomationRunLifecycle
}

// isAutomationRunLifecycle is the marker interface implemented by every
// concrete variant of AutomationRunLifecycle.
type isAutomationRunLifecycle interface{ isAutomationRunLifecycle() }

func (*AutomationPendingRunLifecycle) isAutomationRunLifecycle()   {}
func (*AutomationRunningRunLifecycle) isAutomationRunLifecycle()   {}
func (*AutomationCompletedRunLifecycle) isAutomationRunLifecycle() {}
func (*AutomationFailedRunLifecycle) isAutomationRunLifecycle()    {}
func (*AutomationCancelledRunLifecycle) isAutomationRunLifecycle() {}

// UnmarshalJSON decodes the variant indicated by the "status" discriminator.
func (u *AutomationRunLifecycle) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "status")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("AutomationRunLifecycle", "status")
	}
	switch disc {
	case "pending":
		var value AutomationPendingRunLifecycle
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "running":
		var value AutomationRunningRunLifecycle
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "completed":
		var value AutomationCompletedRunLifecycle
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "failed":
		var value AutomationFailedRunLifecycle
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "cancelled":
		var value AutomationCancelledRunLifecycle
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		return unknownDiscriminatorError("AutomationRunLifecycle", "status", disc)
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u AutomationRunLifecycle) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *AutomationPendingRunLifecycle:
		object["status"] = json.RawMessage("\"pending\"")
	case *AutomationRunningRunLifecycle:
		object["status"] = json.RawMessage("\"running\"")
	case *AutomationCompletedRunLifecycle:
		object["status"] = json.RawMessage("\"completed\"")
	case *AutomationFailedRunLifecycle:
		object["status"] = json.RawMessage("\"failed\"")
	case *AutomationCancelledRunLifecycle:
		object["status"] = json.RawMessage("\"cancelled\"")
	}
	return json.Marshal(object)
}

// SearchTarget is one place to search.
type SearchTarget struct {
	Value isSearchTarget
}

// isSearchTarget is the marker interface implemented by every
// concrete variant of SearchTarget.
type isSearchTarget interface{ isSearchTarget() }

func (*FileNamesSearchTarget) isSearchTarget()    {}
func (*FileTextSearchTarget) isSearchTarget()     {}
func (*SessionsSearchTarget) isSearchTarget()     {}
func (*ChatMessagesSearchTarget) isSearchTarget() {}

// SearchTargetUnknown carries an unrecognized SearchTarget variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type SearchTargetUnknown struct {
	Raw json.RawMessage
}

func (*SearchTargetUnknown) isSearchTarget() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *SearchTarget) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "fileNames":
		var value FileNamesSearchTarget
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "fileText":
		var value FileTextSearchTarget
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "sessions":
		var value SessionsSearchTarget
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "chatMessages":
		var value ChatMessagesSearchTarget
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &SearchTargetUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u SearchTarget) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*SearchTargetUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// SearchResult is one search match.
type SearchResult struct {
	Value isSearchResult
}

// isSearchResult is the marker interface implemented by every
// concrete variant of SearchResult.
type isSearchResult interface{ isSearchResult() }

func (*FileNameSearchResult) isSearchResult()    {}
func (*FileTextSearchResult) isSearchResult()    {}
func (*SessionSearchResult) isSearchResult()     {}
func (*ChatMessageSearchResult) isSearchResult() {}

// SearchResultUnknown carries an unrecognized SearchResult variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type SearchResultUnknown struct {
	Raw json.RawMessage
}

func (*SearchResultUnknown) isSearchResult() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *SearchResult) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "fileName":
		var value FileNameSearchResult
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "fileText":
		var value FileTextSearchResult
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "session":
		var value SessionSearchResult
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "chatMessage":
		var value ChatMessageSearchResult
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &SearchResultUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u SearchResult) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*SearchResultUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// SearchLifecycleState is the lifecycle of a search.
type SearchLifecycleState struct {
	Value isSearchLifecycleState
}

// isSearchLifecycleState is the marker interface implemented by every
// concrete variant of SearchLifecycleState.
type isSearchLifecycleState interface{ isSearchLifecycleState() }

func (*SearchPendingLifecycleState) isSearchLifecycleState()   {}
func (*SearchRunningLifecycleState) isSearchLifecycleState()   {}
func (*SearchCompletedLifecycleState) isSearchLifecycleState() {}
func (*SearchFailedLifecycleState) isSearchLifecycleState()    {}

// SearchLifecycleStateUnknown carries an unrecognized SearchLifecycleState variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type SearchLifecycleStateUnknown struct {
	Raw json.RawMessage
}

func (*SearchLifecycleStateUnknown) isSearchLifecycleState() {}

// UnmarshalJSON decodes the variant indicated by the "status" discriminator.
func (u *SearchLifecycleState) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "status")
	if err != nil {
		return err
	}
	switch disc {
	case "pending":
		var value SearchPendingLifecycleState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "running":
		var value SearchRunningLifecycleState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "completed":
		var value SearchCompletedLifecycleState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "failed":
		var value SearchFailedLifecycleState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &SearchLifecycleStateUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u SearchLifecycleState) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*SearchLifecycleStateUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *SearchPendingLifecycleState:
		object["status"] = json.RawMessage("\"pending\"")
	case *SearchRunningLifecycleState:
		object["status"] = json.RawMessage("\"running\"")
	case *SearchCompletedLifecycleState:
		object["status"] = json.RawMessage("\"completed\"")
	case *SearchFailedLifecycleState:
		object["status"] = json.RawMessage("\"failed\"")
	}
	return json.Marshal(object)
}

// ModelMessage is one message in the conversation a client sends in createModelResponse.
type ModelMessage struct {
	Value isModelMessage
}

// isModelMessage is the marker interface implemented by every
// concrete variant of ModelMessage.
type isModelMessage interface{ isModelMessage() }

func (*ModelSystemMessage) isModelMessage()    {}
func (*ModelUserMessage) isModelMessage()      {}
func (*ModelAssistantMessage) isModelMessage() {}

// ModelMessageUnknown carries an unrecognized ModelMessage variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ModelMessageUnknown struct {
	Raw json.RawMessage
}

func (*ModelMessageUnknown) isModelMessage() {}

// UnmarshalJSON decodes the variant indicated by the "role" discriminator.
func (u *ModelMessage) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "role")
	if err != nil {
		return err
	}
	switch disc {
	case "system":
		var value ModelSystemMessage
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "user":
		var value ModelUserMessage
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "assistant":
		var value ModelAssistantMessage
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ModelMessageUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ModelMessage) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ModelMessageUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *ModelSystemMessage:
		object["role"] = json.RawMessage("\"system\"")
	case *ModelUserMessage:
		object["role"] = json.RawMessage("\"user\"")
	case *ModelAssistantMessage:
		object["role"] = json.RawMessage("\"assistant\"")
	}
	return json.Marshal(object)
}

// ModelAssistantPart is one part of a model's output: markdown, reasoning, or a tool call for the caller to run.
type ModelAssistantPart struct {
	Value isModelAssistantPart
}

// isModelAssistantPart is the marker interface implemented by every
// concrete variant of ModelAssistantPart.
type isModelAssistantPart interface{ isModelAssistantPart() }

func (*MarkdownResponsePart) isModelAssistantPart()      {}
func (*ReasoningResponsePart) isModelAssistantPart()     {}
func (*ModelToolCallResponsePart) isModelAssistantPart() {}

// ModelAssistantPartUnknown carries an unrecognized ModelAssistantPart variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ModelAssistantPartUnknown struct {
	Raw json.RawMessage
}

func (*ModelAssistantPartUnknown) isModelAssistantPart() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *ModelAssistantPart) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "markdown":
		var value MarkdownResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "reasoning":
		var value ReasoningResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "toolCall":
		var value ModelToolCallResponsePart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ModelAssistantPartUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ModelAssistantPart) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ModelAssistantPartUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *MarkdownResponsePart:
		object["kind"] = json.RawMessage("\"markdown\"")
	case *ReasoningResponsePart:
		object["kind"] = json.RawMessage("\"reasoning\"")
	case *ModelToolCallResponsePart:
		object["kind"] = json.RawMessage("\"toolCall\"")
	}
	return json.Marshal(object)
}

// ModelUserPart is one part of a user message: text, inline data, or a tool result.
type ModelUserPart struct {
	Value isModelUserPart
}

// isModelUserPart is the marker interface implemented by every
// concrete variant of ModelUserPart.
type isModelUserPart interface{ isModelUserPart() }

func (*ModelTextPart) isModelUserPart()       {}
func (*ModelDataPart) isModelUserPart()       {}
func (*ModelToolResultPart) isModelUserPart() {}

// ModelUserPartUnknown carries an unrecognized ModelUserPart variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ModelUserPartUnknown struct {
	Raw json.RawMessage
}

func (*ModelUserPartUnknown) isModelUserPart() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *ModelUserPart) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "text":
		var value ModelTextPart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "data":
		var value ModelDataPart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "toolResult":
		var value ModelToolResultPart
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ModelUserPartUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ModelUserPart) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ModelUserPartUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *ModelTextPart:
		object["kind"] = json.RawMessage("\"text\"")
	case *ModelDataPart:
		object["kind"] = json.RawMessage("\"data\"")
	case *ModelToolResultPart:
		object["kind"] = json.RawMessage("\"toolResult\"")
	}
	return json.Marshal(object)
}

// ModelToolResultContent is the tool result content a model takes: text or an embedded resource.
type ModelToolResultContent struct {
	Value isModelToolResultContent
}

// isModelToolResultContent is the marker interface implemented by every
// concrete variant of ModelToolResultContent.
type isModelToolResultContent interface{ isModelToolResultContent() }

func (*ToolResultTextContent) isModelToolResultContent()             {}
func (*ToolResultEmbeddedResourceContent) isModelToolResultContent() {}

// ModelToolResultContentUnknown carries an unrecognized ModelToolResultContent variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ModelToolResultContentUnknown struct {
	Raw json.RawMessage
}

func (*ModelToolResultContentUnknown) isModelToolResultContent() {}

// UnmarshalJSON decodes the variant indicated by the "type" discriminator.
func (u *ModelToolResultContent) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "type")
	if err != nil {
		return err
	}
	switch disc {
	case "text":
		var value ToolResultTextContent
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "embeddedResource":
		var value ToolResultEmbeddedResourceContent
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ModelToolResultContentUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ModelToolResultContent) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ModelToolResultContentUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *ToolResultTextContent:
		object["type"] = json.RawMessage("\"text\"")
	case *ToolResultEmbeddedResourceContent:
		object["type"] = json.RawMessage("\"embeddedResource\"")
	}
	return json.Marshal(object)
}

// ModelResponseLifecycleState is the lifecycle of a model response.
type ModelResponseLifecycleState struct {
	Value isModelResponseLifecycleState
}

// isModelResponseLifecycleState is the marker interface implemented by every
// concrete variant of ModelResponseLifecycleState.
type isModelResponseLifecycleState interface{ isModelResponseLifecycleState() }

func (*ModelResponseRunningLifecycleState) isModelResponseLifecycleState()   {}
func (*ModelResponseCompletedLifecycleState) isModelResponseLifecycleState() {}
func (*ModelResponseFailedLifecycleState) isModelResponseLifecycleState()    {}

// ModelResponseLifecycleStateUnknown carries an unrecognized ModelResponseLifecycleState variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ModelResponseLifecycleStateUnknown struct {
	Raw json.RawMessage
}

func (*ModelResponseLifecycleStateUnknown) isModelResponseLifecycleState() {}

// UnmarshalJSON decodes the variant indicated by the "status" discriminator.
func (u *ModelResponseLifecycleState) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "status")
	if err != nil {
		return err
	}
	switch disc {
	case "running":
		var value ModelResponseRunningLifecycleState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "completed":
		var value ModelResponseCompletedLifecycleState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "failed":
		var value ModelResponseFailedLifecycleState
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ModelResponseLifecycleStateUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ModelResponseLifecycleState) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ModelResponseLifecycleStateUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *ModelResponseRunningLifecycleState:
		object["status"] = json.RawMessage("\"running\"")
	case *ModelResponseCompletedLifecycleState:
		object["status"] = json.RawMessage("\"completed\"")
	case *ModelResponseFailedLifecycleState:
		object["status"] = json.RawMessage("\"failed\"")
	}
	return json.Marshal(object)
}

// MarshalJSON encodes the deferred turn with its `"isDeferred": true` marker.
func (v DeferredTurn) MarshalJSON() ([]byte, error) {
	type wire DeferredTurn
	return json.Marshal(struct {
		wire
		IsDeferred bool `json:"isDeferred"`
	}{wire(v), true})
}

// Turn is a completed turn in ChatState.Turns: either a *MaterializedTurn
// with its full response or a *DeferredTurn, discriminated by the boolean
// "isDeferred" field.
type Turn struct {
	Value isTurn
}

// isTurn is the marker interface implemented by every concrete variant of
// Turn.
type isTurn interface{ isTurn() }

func (*MaterializedTurn) isTurn() {}
func (*DeferredTurn) isTurn()     {}

// UnmarshalJSON decodes a *DeferredTurn when "isDeferred" is true and a
// *MaterializedTurn otherwise.
func (u *Turn) UnmarshalJSON(data []byte) error {
	var probe struct {
		IsDeferred json.RawMessage `json:"isDeferred"`
	}
	if err := json.Unmarshal(data, &probe); err != nil {
		return err
	}
	if string(probe.IsDeferred) == "true" {
		var value DeferredTurn
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
		return nil
	}
	var value MaterializedTurn
	if err := json.Unmarshal(data, &value); err != nil {
		return err
	}
	u.Value = &value
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u Turn) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// Materialized returns the materialized variant, if active.
func (u Turn) Materialized() (*MaterializedTurn, bool) {
	v, ok := u.Value.(*MaterializedTurn)
	return v, ok
}

// Deferred returns the deferred variant, if active.
func (u Turn) Deferred() (*DeferredTurn, bool) {
	v, ok := u.Value.(*DeferredTurn)
	return v, ok
}

// TurnId returns the id of the active variant, or "" when Value is nil.
func (u Turn) TurnId() string {
	switch v := u.Value.(type) {
	case *MaterializedTurn:
		return v.Id
	case *DeferredTurn:
		return v.Id
	}
	return ""
}

// ChatOrigin describes how a chat came into existence.
type ChatOrigin struct {
	Value isChatOrigin
}

// isChatOrigin is the marker interface for chat origin variants.
type isChatOrigin interface{ isChatOrigin() }

type ChatUserOrigin struct {
	Kind ChatOriginKind `json:"kind"`
}

func (*ChatUserOrigin) isChatOrigin() {}

type ChatForkOrigin struct {
	Kind   ChatOriginKind `json:"kind"`
	Chat   URI            `json:"chat"`
	TurnId string         `json:"turnId"`
}

func (*ChatForkOrigin) isChatOrigin() {}

type ChatSideChatOrigin struct {
	Kind      ChatOriginKind     `json:"kind"`
	Chat      URI                `json:"chat"`
	TurnId    string             `json:"turnId"`
	Selection *SideChatSelection `json:"selection,omitempty"`
}

func (*ChatSideChatOrigin) isChatOrigin() {}

type ChatToolOrigin struct {
	Kind       ChatOriginKind `json:"kind"`
	Chat       URI            `json:"chat"`
	ToolCallId string         `json:"toolCallId"`
}

func (*ChatToolOrigin) isChatOrigin() {}

type ChatOriginUnknown struct {
	Raw json.RawMessage
}

func (*ChatOriginUnknown) isChatOrigin() {}

func (o *ChatOrigin) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "user":
		var v ChatUserOrigin
		if err := json.Unmarshal(data, &v); err != nil {
			return err
		}
		o.Value = &v
	case "fork":
		var v ChatForkOrigin
		if err := json.Unmarshal(data, &v); err != nil {
			return err
		}
		o.Value = &v
	case "sideChat":
		var v ChatSideChatOrigin
		if err := json.Unmarshal(data, &v); err != nil {
			return err
		}
		o.Value = &v
	case "tool":
		var v ChatToolOrigin
		if err := json.Unmarshal(data, &v); err != nil {
			return err
		}
		o.Value = &v
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		o.Value = &ChatOriginUnknown{Raw: raw}
	}
	return nil
}

func (o ChatOrigin) MarshalJSON() ([]byte, error) {
	if unk, ok := o.Value.(*ChatOriginUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if o.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(o.Value)
}

// SnapshotState is the state payload of a snapshot, selected by its resource's URI scheme.
// Standalone decoding preserves any JSON value in Unknown. Use Snapshot or
// SnapshotStateFromResource for typed decoding, which propagates known-channel errors.
type SnapshotState struct {
	Empty         *EmptyState         `json:"-"`
	Unknown       json.RawMessage     `json:"-"`
	Root          *RootState          `json:"-"`
	Session       *SessionState       `json:"-"`
	Chat          *ChatState          `json:"-"`
	Canvas        *CanvasState        `json:"-"`
	Terminal      *TerminalState      `json:"-"`
	Changeset     *ChangesetState     `json:"-"`
	ResourceWatch *ResourceWatchState `json:"-"`
	Annotations   *AnnotationsState   `json:"-"`
	Automations   *AutomationState    `json:"-"`
	AutomationRun *AutomationRunState `json:"-"`
	Search        *SearchState        `json:"-"`
	ModelResponse *ModelResponseState `json:"-"`
}

// MarshalJSON encodes whichever variant is currently populated.
func (s SnapshotState) MarshalJSON() ([]byte, error) {
	switch {
	case s.Empty != nil:
		return json.Marshal(s.Empty)
	case s.AutomationRun != nil:
		return json.Marshal(s.AutomationRun)
	case s.Automations != nil:
		return json.Marshal(s.Automations)
	case s.Session != nil:
		return json.Marshal(s.Session)
	case s.Chat != nil:
		return json.Marshal(s.Chat)
	case s.Canvas != nil:
		return json.Marshal(s.Canvas)
	case s.Search != nil:
		return json.Marshal(s.Search)
	case s.ModelResponse != nil:
		return json.Marshal(s.ModelResponse)
	case s.Terminal != nil:
		return json.Marshal(s.Terminal)
	case s.Changeset != nil:
		return json.Marshal(s.Changeset)
	case s.ResourceWatch != nil:
		return json.Marshal(s.ResourceWatch)
	case s.Annotations != nil:
		return json.Marshal(s.Annotations)
	case s.Root != nil:
		return json.Marshal(s.Root)
	case s.Unknown != nil:
		return s.Unknown, nil
	default:
		return []byte("null"), nil
	}
}

// UnmarshalJSON preserves standalone state payloads without guessing their channel.
func (s *SnapshotState) UnmarshalJSON(data []byte) error {
	var raw json.RawMessage
	if err := json.Unmarshal(data, &raw); err != nil {
		return err
	}
	*s = SnapshotState{Unknown: raw}
	return nil
}

// SnapshotStateFromResource decodes a known channel strictly, or preserves raw JSON for an unknown scheme.
func SnapshotStateFromResource(resource URI, data []byte) (SnapshotState, error) {
	scheme, _, found := strings.Cut(resource, ":")
	if !found {
		scheme = ""
	}
	switch scheme {
	case "ahp-root":
		var value *RootState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected RootState object")
		}
		return SnapshotState{Root: value}, nil
	case "ahp-automations":
		var value *AutomationState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected AutomationState object")
		}
		return SnapshotState{Automations: value}, nil
	case "ahp-session":
		var value *SessionState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected SessionState object")
		}
		return SnapshotState{Session: value}, nil
	case "ahp-chat":
		var value *ChatState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected ChatState object")
		}
		return SnapshotState{Chat: value}, nil
	case "ahp-canvas":
		var value *CanvasState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected CanvasState object")
		}
		return SnapshotState{Canvas: value}, nil
	case "ahp-terminal":
		var value *TerminalState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected TerminalState object")
		}
		return SnapshotState{Terminal: value}, nil
	case "ahp-changeset":
		var value *ChangesetState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected ChangesetState object")
		}
		return SnapshotState{Changeset: value}, nil
	case "ahp-resource-watch":
		var value *ResourceWatchState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected ResourceWatchState object")
		}
		return SnapshotState{ResourceWatch: value}, nil
	case "ahp-annotations":
		var value *AnnotationsState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected AnnotationsState object")
		}
		return SnapshotState{Annotations: value}, nil
	case "ahp-automation-run":
		var value *AutomationRunState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected AutomationRunState object")
		}
		return SnapshotState{AutomationRun: value}, nil
	case "ahp-search":
		var value *SearchState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected SearchState object")
		}
		return SnapshotState{Search: value}, nil
	case "ahp-model-response":
		var value *ModelResponseState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected ModelResponseState object")
		}
		return SnapshotState{ModelResponse: value}, nil
	case "ahp-tcp":
		var value *EmptyState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected EmptyState object")
		}
		return SnapshotState{Empty: value}, nil
	case "ahp-otlp":
		var value *EmptyState
		if err := json.Unmarshal(data, &value); err != nil {
			return SnapshotState{}, err
		}
		if value == nil {
			return SnapshotState{}, fmt.Errorf("expected EmptyState object")
		}
		return SnapshotState{Empty: value}, nil
	default:
		var state SnapshotState
		err := json.Unmarshal(data, &state)
		return state, err
	}
}

// UnmarshalJSON decodes snapshot state using the resource's URI scheme.
func (s *Snapshot) UnmarshalJSON(data []byte) error {
	var wire struct {
		Resource URI             `json:"resource"`
		State    json.RawMessage `json:"state"`
		FromSeq  int64           `json:"fromSeq"`
	}
	if err := json.Unmarshal(data, &wire); err != nil {
		return err
	}
	state, err := SnapshotStateFromResource(wire.Resource, wire.State)
	if err != nil {
		return err
	}
	*s = Snapshot{Resource: wire.Resource, State: state, FromSeq: wire.FromSeq}
	return nil
}
