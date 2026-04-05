package tui

import (
	"testing"

	tea "github.com/charmbracelet/bubbletea"
)

func TestNew(t *testing.T) {
	m := New()
	if m.message == "" {
		t.Fatal("expected non-empty message")
	}
	if m.quitting {
		t.Fatal("expected quitting to be false")
	}
}

func TestUpdate_Quit(t *testing.T) {
	m := New()
	updated, cmd := m.Update(tea.KeyMsg{Type: tea.KeyRunes, Runes: []rune{'q'}})
	model := updated.(Model)
	if !model.quitting {
		t.Fatal("expected quitting after 'q' key")
	}
	if cmd == nil {
		t.Fatal("expected quit command")
	}
}

func TestView(t *testing.T) {
	m := New()
	view := m.View()
	if view == "" {
		t.Fatal("expected non-empty view")
	}

	m.quitting = true
	view = m.View()
	if view != "Goodbye!\n" {
		t.Fatalf("expected goodbye message, got %q", view)
	}
}
