package commands

import (
	"fmt"

	"github.com/josegonzalez/cli-skeleton/command"
	"github.com/posener/complete"
	"github.com/spf13/pflag"
)

type MacroUnsetCommand struct {
	command.Meta

	flags *pflag.FlagSet
}

func (c *MacroUnsetCommand) Help() string {
	return command.CommandHelp(c)
}

func (c *MacroUnsetCommand) Arguments() []command.Argument {
	return []command.Argument{
		{Name: "name", Optional: false, Type: command.ArgumentString},
	}
}

func (c *MacroUnsetCommand) AutocompleteFlags() complete.Flags {
	return command.MergeAutocompleteFlags(
		c.Meta.AutocompleteFlags(command.FlagSetClient),
		complete.Flags{},
	)
}

func (c *MacroUnsetCommand) AutocompleteArgs() complete.Predictor {
	return complete.PredictNothing
}

func (c *MacroUnsetCommand) Examples() []command.Example {
	return []command.Example{
		{
			Description: "Remove a macro from the .netrc file",
			Command:     fmt.Sprintf("%s %s init", c.AppName(), c.Name()),
		},
	}
}

func (c *MacroUnsetCommand) FlagSet() *pflag.FlagSet {
	fs := c.Meta.FlagSet(c.Name(), command.FlagSetClient)
	fs.String("netrc-file", "", "path to the netrc file (overrides $NETRC and ~/.netrc)")
	c.flags = fs
	return fs
}

func (c *MacroUnsetCommand) Name() string {
	return "macro-unset"
}

func (c *MacroUnsetCommand) Synopsis() string {
	return "Unset a macro from the .netrc file"
}

func (c *MacroUnsetCommand) Run(args []string) int {
	return command.Execute(c, args, c.run)
}

func (c *MacroUnsetCommand) run(arguments map[string]command.Argument) error {
	name := arguments["name"].StringValue()

	netrcFlag, _ := c.flags.GetString("netrc-file")
	n, err := parseNetrc(netrcFlag)
	if err != nil {
		return err
	}
	if n.Macro(name) == nil {
		return nil
	}
	n.RemoveMacro(name)
	return n.Save()
}
