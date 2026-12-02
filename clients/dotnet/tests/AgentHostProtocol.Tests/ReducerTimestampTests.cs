#nullable enable

using System.Collections.Generic;
using Microsoft.AgentHostProtocol;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class ReducerTimestampTests
{
    private static ChatState MakeActiveChat(string startedAt, string modifiedAt = "2026-01-01T00:00:00.000Z") =>
        new()
        {
            Resource = "ahp-chat://c1",
            Title = "chat",
            ModifiedAt = modifiedAt,
            Status = SessionStatus.InProgress,
            Turns = new List<Turn>(),
            ActiveTurn = new ActiveTurn
            {
                Id = "turn-1",
                StartedAt = startedAt,
                Message = new Message
                {
                    Text = "hello",
                    Origin = new MessageOrigin { Kind = MessageKind.User },
                },
                ResponseParts = new List<ResponsePart>(),
            },
        };

    [Fact]
    public void TurnComplete_InvalidStartedAt_ReturnsNoOpWithoutMutatingState()
    {
        ChatState state = MakeActiveChat("not-a-timestamp");
        var action = new StateAction(new ChatTurnCompleteAction
        {
            Type = ActionType.ChatTurnComplete,
            TurnId = "turn-1",
            Duration = 500,
        });

        ReduceOutcome outcome = Reducers.ApplyToChat(state, action);

        Assert.Equal(ReduceOutcome.NoOp, outcome);
        Assert.NotNull(state.ActiveTurn);
        Assert.Equal("turn-1", state.ActiveTurn!.Id);
        Assert.Empty(state.Turns);
        Assert.Equal("2026-01-01T00:00:00.000Z", state.ModifiedAt);
        Assert.Equal(SessionStatus.InProgress, state.Status);
    }

    [Fact]
    public void TurnCancelled_OverflowingDuration_ReturnsNoOpWithoutMutatingState()
    {
        ChatState state = MakeActiveChat("2026-01-01T00:00:00.000Z");
        var action = new StateAction(new ChatTurnCancelledAction
        {
            Type = ActionType.ChatTurnCancelled,
            TurnId = "turn-1",
            Duration = long.MaxValue,
        });

        ReduceOutcome outcome = Reducers.ApplyToChat(state, action);

        Assert.Equal(ReduceOutcome.NoOp, outcome);
        Assert.NotNull(state.ActiveTurn);
        Assert.Equal("turn-1", state.ActiveTurn!.Id);
        Assert.Empty(state.Turns);
        Assert.Equal("2026-01-01T00:00:00.000Z", state.ModifiedAt);
        Assert.Equal(SessionStatus.InProgress, state.Status);
    }

    [Fact]
    public void TurnError_ExceedingMaxDate_ReturnsNoOpWithoutMutatingState()
    {
        ChatState state = MakeActiveChat("9999-12-31T23:59:59.000Z");
        var action = new StateAction(new ChatErrorAction
        {
            Type = ActionType.ChatError,
            TurnId = "turn-1",
            Duration = 2_000,
            Part = new ErrorResponsePart
            {
                Kind = ResponsePartKind.Error,
                Error = new ErrorInfo { ErrorType = "boom", Message = "failed" },
            },
        });

        ReduceOutcome outcome = Reducers.ApplyToChat(state, action);

        Assert.Equal(ReduceOutcome.NoOp, outcome);
        Assert.NotNull(state.ActiveTurn);
        Assert.Empty(state.Turns);
        Assert.Equal("2026-01-01T00:00:00.000Z", state.ModifiedAt);
        Assert.Equal(SessionStatus.InProgress, state.Status);
    }

    [Fact]
    public void TurnComplete_ValidTimestampAndNegativeDurationClampedToZero_AppliesCleanly()
    {
        ChatState state = MakeActiveChat("2026-01-01T02:00:00+02:00");
        var action = new StateAction(new ChatTurnCompleteAction
        {
            Type = ActionType.ChatTurnComplete,
            TurnId = "turn-1",
            Duration = -250,
        });

        ReduceOutcome outcome = Reducers.ApplyToChat(state, action);

        Assert.Equal(ReduceOutcome.Applied, outcome);
        Assert.Null(state.ActiveTurn);
        Turn turn = Assert.Single(state.Turns);
        var materialized = Assert.IsType<MaterializedTurn>(turn.Value);
        Assert.Equal(0, materialized.Duration);
        Assert.Equal("2026-01-01T00:00:00.000Z", state.ModifiedAt);
        Assert.Equal(SessionStatus.Idle, state.Status);
    }

    [Fact]
    public void TurnComplete_ValidTimestampWithDuration_AddsExactMillisecondsInUtc()
    {
        ChatState state = MakeActiveChat("2026-01-01T00:00:00.250Z");
        var action = new StateAction(new ChatTurnCompleteAction
        {
            Type = ActionType.ChatTurnComplete,
            TurnId = "turn-1",
            Duration = 1_500,
        });

        ReduceOutcome outcome = Reducers.ApplyToChat(state, action);

        Assert.Equal(ReduceOutcome.Applied, outcome);
        Assert.Null(state.ActiveTurn);
        Assert.Single(state.Turns);
        Assert.Equal("2026-01-01T00:00:01.750Z", state.ModifiedAt);
        Assert.Equal(SessionStatus.Idle, state.Status);
    }
}
