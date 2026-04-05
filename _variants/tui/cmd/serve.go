package cmd

import (
	"fmt"

	tea "github.com/charmbracelet/bubbletea"
	"github.com/spf13/cobra"
	"__MODULE__/internal/tui"
)

func runServe(cmd *cobra.Command, args []string) error {
	p := tea.NewProgram(tui.New())
	if _, err := p.Run(); err != nil {
		return fmt.Errorf("running TUI: %w", err)
	}
	return nil
}
