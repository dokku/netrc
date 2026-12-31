package commands

import (
	"encoding/json"
	"fmt"
	"strings"

	"github.com/josegonzalez/cli-skeleton/command"
	"github.com/posener/complete"
	"github.com/spf13/pflag"
)

type MacroListCommand struct {
	command.Meta

	flags *pflag.FlagSet
}

type macroEntry struct {
	Name string `json:"name"`
	Body string `json:"body"`
}

func (c *MacroListCommand) Help() string {
	return command.CommandHelp(c)
}

func (c *MacroListCommand) Arguments() []command.Argument {
	return []command.Argument{}
}

func (c *MacroListCommand) AutocompleteFlags() complete.Flags {
	return command.MergeAutocompleteFlags(
		c.Meta.AutocompleteFlags(command.FlagSetClient),
		complete.Flags{},
	)
}

func (c *MacroListCommand) AutocompleteArgs() complete.Predictor {
	return complete.PredictNothing
}

func (c *MacroListCommand) Examples() []command.Example {
	return []command.Example{
		{
			Description: "List macro names",
			Command:     fmt.Sprintf("%s %s", c.AppName(), c.Name()),
		},
		{
			Description: "List macros with their bodies as JSON",
			Command:     fmt.Sprintf("%s %s --format json", c.AppName(), c.Name()),
		},
	}
}

func (c *MacroListCommand) FlagSet() *pflag.FlagSet {
	fs := c.Meta.FlagSet(c.Name(), command.FlagSetClient)
	fs.String("netrc-file", "", "path to the netrc file (overrides $NETRC and ~/.netrc)")
	fs.String("format", "text", "output format: text (names) or json (names and bodies)")
	c.flags = fs
	return fs
}

func (c *MacroListCommand) Name() string {
	return "macro-list"
}

func (c *MacroListCommand) Synopsis() string {
	return "List macros in the .netrc file"
}

func (c *MacroListCommand) Run(args []string) int {
	return command.Execute(c, args, c.run)
}

func (c *MacroListCommand) run(arguments map[string]command.Argument) error {
	format, _ := c.flags.GetString("format")
	if format != "text" && format != "json" {
		return fmt.Errorf("Invalid format '%s' specified, must be 'text' or 'json'", format)
	}

	netrcFlag, _ := c.flags.GetString("netrc-file")
	n, err := parseNetrc(netrcFlag)
	if err != nil {
		return err
	}

	macros := n.Macros()
	if format == "json" {
		entries := make([]macroEntry, 0, len(macros))
		for _, m := range macros {
			entries = append(entries, macroEntry{Name: m.Name, Body: m.Body})
		}
		b, err := json.MarshalIndent(entries, "", "  ")
		if err != nil {
			return err
		}
		c.Ui.Output(string(b))
		return nil
	}

	names := make([]string, 0, len(macros))
	for _, m := range macros {
		names = append(names, m.Name)
	}
	if len(names) > 0 {
		c.Ui.Output(strings.Join(names, "\n"))
	}
	return nil
}
