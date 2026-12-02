package ahptypes

import (
	"encoding/json"
	"testing"
)

type sampleWithExtra struct {
	ID    string                     `json:"id"`
	Extra map[string]json.RawMessage `json:"-"`
}

func (s *sampleWithExtra) UnmarshalJSON(data []byte) error {
	type wire struct {
		ID string `json:"id"`
	}
	var w wire
	if err := unmarshalWithExtra(data, &w, &s.Extra, "id"); err != nil {
		return err
	}
	s.ID = w.ID
	return nil
}

func (s sampleWithExtra) MarshalJSON() ([]byte, error) {
	type wire struct {
		ID string `json:"id"`
	}
	return marshalWithExtra(wire{ID: s.ID}, s.Extra, "id")
}

func TestUnknownMembersRoundTripAndKnownKeyPrecedence(t *testing.T) {
	input := `{"id":"abc","futureFlag":true,"nested":{"count":2}}`
	var decoded sampleWithExtra
	if err := json.Unmarshal([]byte(input), &decoded); err != nil {
		t.Fatalf("unmarshal failed: %v", err)
	}
	if decoded.ID != "abc" {
		t.Fatalf("expected id abc, got %q", decoded.ID)
	}
	if len(decoded.Extra) != 2 {
		t.Fatalf("expected 2 unknown keys, got %d: %v", len(decoded.Extra), decoded.Extra)
	}

	// Known key injected into Extra must not override the typed field.
	decoded.Extra["id"] = json.RawMessage(`"override"`)
	out, err := json.Marshal(decoded)
	if err != nil {
		t.Fatalf("marshal failed: %v", err)
	}

	var raw map[string]any
	if err := json.Unmarshal(out, &raw); err != nil {
		t.Fatalf("re-unmarshal failed: %v", err)
	}
	if raw["id"] != "abc" {
		t.Fatalf("expected known key id to remain abc, got %v", raw["id"])
	}
	if raw["futureFlag"] != true {
		t.Fatalf("expected futureFlag true, got %v", raw["futureFlag"])
	}
}

func TestUnmarshalWithExtraClearsStaleExtraAndHandlesNull(t *testing.T) {
	s := sampleWithExtra{
		ID:    "old",
		Extra: map[string]json.RawMessage{"stale": json.RawMessage(`1`)},
	}

	if err := json.Unmarshal([]byte(`{"id":"fresh"}`), &s); err != nil {
		t.Fatalf("unmarshal known-only failed: %v", err)
	}
	if s.ID != "fresh" || s.Extra != nil {
		t.Fatalf("expected stale Extra to be cleared, got id=%q extra=%v", s.ID, s.Extra)
	}

	s.Extra = map[string]json.RawMessage{"stale": json.RawMessage(`2`)}
	if err := json.Unmarshal([]byte(`null`), &s); err != nil {
		t.Fatalf("unmarshal null failed: %v", err)
	}
	if s.ID != "" || s.Extra != nil {
		t.Fatalf("expected zero value on null, got id=%q extra=%v", s.ID, s.Extra)
	}
}

func TestMarshalWithExtraGuardsNilObjectAndKnownOnlyExtra(t *testing.T) {
	extra := map[string]json.RawMessage{"future": json.RawMessage(`42`)}

	// A value marshaling to JSON null produces a nil map on unmarshal;
	// marshalWithExtra must return "null" cleanly instead of panicking.
	out, err := marshalWithExtra(nil, extra, "id")
	if err != nil {
		t.Fatalf("marshalWithExtra(nil, ...) returned error: %v", err)
	}
	if string(out) != "null" {
		t.Fatalf("expected null, got %s", out)
	}

	// Extra containing only known keys should preserve the marshaled value directly.
	knownOnly := map[string]json.RawMessage{"id": json.RawMessage(`"ignored"`)}
	out, err = marshalWithExtra(struct {
		ID string `json:"id"`
	}{ID: "kept"}, knownOnly, "id")
	if err != nil {
		t.Fatalf("marshalWithExtra known-only returned error: %v", err)
	}
	if string(out) != `{"id":"kept"}` {
		t.Fatalf("expected {\"id\":\"kept\"}, got %s", out)
	}
}
