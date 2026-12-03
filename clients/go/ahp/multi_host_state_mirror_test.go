package ahp

import (
	"reflect"
	"testing"

	"github.com/microsoft/agent-host-protocol/clients/go/ahptypes"
)

func TestMultiHostStateMirrorCanvasLifecycle(t *testing.T) {
	mirror := NewMultiHostStateMirror()
	uri := ahptypes.URI("ahp-canvas:/preview")
	state := ahptypes.CanvasState{
		InstanceId:  "preview",
		ExtensionId: "project:preview",
		CanvasId:    "preview",
	}
	mirror.PutCanvas("host-a", uri, state)
	mirror.PutCanvas("host-b", uri, state)
	mirror.DropResource("host-a", uri)
	_, removed := mirror.Canvas("host-a", uri)
	retained, found := mirror.Canvas("host-b", uri)
	mirror.PutCanvas("host-a", uri, state)
	mirror.DropHost("host-a")
	_, dropped := mirror.Canvas("host-a", uri)
	_, otherHost := mirror.Canvas("host-b", uri)
	if removed || !found || !reflect.DeepEqual(retained, state) || dropped || !otherHost {
		t.Fatal("canvas state was not isolated or removed with its resource and host")
	}
}

func TestMultiHostStateMirrorSearchLifecycle(t *testing.T) {
	mirror := NewMultiHostStateMirror()
	uri := ahptypes.URI("ahp-search:/s1")
	state := ahptypes.SearchState{
		Query:   ahptypes.SearchQuery{Text: "parseConfig"},
		Results: []ahptypes.SearchResult{},
		Lifecycle: ahptypes.SearchLifecycleState{Value: &ahptypes.SearchPendingLifecycleState{
			Status: ahptypes.SearchLifecycleStatusPending,
		}},
	}
	mirror.PutSearch("host-a", uri, state)
	mirror.PutSearch("host-b", uri, state)
	mirror.DropResource("host-a", uri)
	_, removed := mirror.Search("host-a", uri)
	retained, found := mirror.Search("host-b", uri)
	mirror.PutSearch("host-a", uri, state)
	mirror.DropHost("host-a")
	_, dropped := mirror.Search("host-a", uri)
	_, otherHost := mirror.Search("host-b", uri)
	if removed || !found || !reflect.DeepEqual(retained, state) || dropped || !otherHost {
		t.Fatal("search state was not isolated or removed with its resource and host")
	}
}

func TestMultiHostStateMirrorModelResponseLifecycle(t *testing.T) {
	mirror := NewMultiHostStateMirror()
	uri := ahptypes.URI("ahp-model-response:/r1")
	state := ahptypes.ModelResponseState{
		Parts: []ahptypes.ModelAssistantPart{{Value: &ahptypes.MarkdownResponsePart{
			Kind:    ahptypes.ResponsePartKindMarkdown,
			Id:      "p1",
			Content: "Hello",
		}}},
		Lifecycle: ahptypes.ModelResponseLifecycleState{Value: &ahptypes.ModelResponseRunningLifecycleState{
			Status: ahptypes.ModelResponseLifecycleStatusRunning,
		}},
	}
	mirror.PutModelResponse("host-a", uri, state)
	mirror.PutModelResponse("host-b", uri, state)
	mirror.DropResource("host-a", uri)
	_, removed := mirror.ModelResponse("host-a", uri)
	retained, found := mirror.ModelResponse("host-b", uri)
	mirror.PutModelResponse("host-a", uri, state)
	mirror.DropHost("host-a")
	_, dropped := mirror.ModelResponse("host-a", uri)
	_, otherHost := mirror.ModelResponse("host-b", uri)
	if removed || !found || !reflect.DeepEqual(retained, state) || dropped || !otherHost {
		t.Fatal("model response state was not isolated or removed with its resource and host")
	}
}

func TestMultiHostStateMirrorDropHostWithoutChangesets(t *testing.T) {
	mirror := NewMultiHostStateMirror()
	automationURI := ahptypes.URI("ahp-automation:/nightly")
	runURI := ahptypes.URI("ahp-automation-run:/nightly/1")

	mirror.PutAutomationCatalog("removed", ahptypes.AutomationState{
		Entries: []ahptypes.AutomationEntry{{Resource: automationURI}},
	})
	mirror.PutAutomationRun("removed", runURI, ahptypes.AutomationRunState{Resource: runURI})
	mirror.PutAutomationCatalog("retained", ahptypes.AutomationState{
		Entries: []ahptypes.AutomationEntry{{Resource: automationURI}},
	})
	mirror.PutAutomationRun("retained", runURI, ahptypes.AutomationRunState{Resource: runURI})

	mirror.DropHost("removed")

	if _, ok := mirror.Automation("removed", automationURI); ok {
		t.Error("automation for dropped host was retained")
	}
	if _, ok := mirror.AutomationCatalog("removed"); ok {
		t.Error("automation catalogue for dropped host was retained")
	}
	if _, ok := mirror.AutomationRun("removed", runURI); ok {
		t.Error("automation run for dropped host was retained")
	}
	if _, ok := mirror.Automation("retained", automationURI); !ok {
		t.Error("automation for other host was removed")
	}
	if _, ok := mirror.AutomationRun("retained", runURI); !ok {
		t.Error("automation run for other host was removed")
	}
}

func TestMultiHostStateMirrorDropResourceRemovesAutomationCatalogue(t *testing.T) {
	mirror := NewMultiHostStateMirror()
	automationURI := ahptypes.URI("ahp-automation:/nightly")
	runURI := ahptypes.URI("ahp-automation-run:/nightly/1")

	mirror.PutAutomationCatalog("host", ahptypes.AutomationState{
		Entries: []ahptypes.AutomationEntry{{Resource: automationURI}},
	})
	mirror.PutAutomationRun("host", runURI, ahptypes.AutomationRunState{Resource: runURI})

	mirror.DropResource("host", "ahp-automations://")
	mirror.DropResource("host", runURI)

	if _, ok := mirror.AutomationCatalog("host"); ok {
		t.Error("automation catalogue for dropped resource was retained")
	}
	if _, ok := mirror.Automation("host", automationURI); ok {
		t.Error("automation for dropped resource was retained")
	}
	if _, ok := mirror.AutomationRun("host", runURI); ok {
		t.Error("automation run for dropped resource was retained")
	}
}

func TestMultiHostStateMirrorDropResourceRemovesRoot(t *testing.T) {
	mirror := NewMultiHostStateMirror()
	rootA := ahptypes.RootState{Agents: []ahptypes.AgentInfo{{Provider: "provider-a", DisplayName: "Agent A"}}}
	rootB := ahptypes.RootState{Agents: []ahptypes.AgentInfo{{Provider: "provider-b", DisplayName: "Agent B"}}}
	sessionURI := ahptypes.URI("ahp-session:/s1")

	mirror.PutRoot("host-a", rootA)
	mirror.PutRoot("host-b", rootB)
	mirror.PutSession("host-a", sessionURI, ahptypes.SessionState{})

	mirror.DropResource("host-a", ahptypes.RootResourceURI)

	if _, ok := mirror.Root("host-a"); ok {
		t.Error("root snapshot for dropped resource was retained")
	}
	gotB, ok := mirror.Root("host-b")
	if !ok || !reflect.DeepEqual(gotB, rootB) {
		t.Error("root snapshot for other host was affected")
	}
	if _, ok := mirror.Session("host-a", sessionURI); !ok {
		t.Error("unrelated resource on same host was removed")
	}
}
