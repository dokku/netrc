package commands

import (
	"fmt"
	"strings"

	"github.com/dokku/go-netrc"
	"github.com/josegonzalez/cli-skeleton/command"
	"github.com/posener/complete"
	"github.com/spf13/pflag"
)

type MacroGetCommand struct {
	command.Meta

	flags *pflag.FlagSet
}

func (c *MacroGetCommand) Help() string {
	return command.CommandHelp(c)
}

func (c *MacroGetCommand) Arguments() []command.Argument {
	return []command.Argument{
		{Name: "name", Optional: false, Type: command.ArgumentString},
	}
}

func (c *MacroGetCommand) AutocompleteFlags() complete.Flags {
	return command.MergeAutocompleteFlags(
		c.Meta.AutocompleteFlags(command.FlagSetClient),
		complete.Flags{},
	)
}

func (c *MacroGetCommand) AutocompleteArgs() complete.Predictor {
	return complete.PredictNothing
}

func (c *MacroGetCommand) Examples() []command.Example {
	return []command.Example{
		{
			Description: "Print the body of a macro",
			Command:     fmt.Sprintf("%s %s init", c.AppName(), c.Name()),
		},
	}
}

func (c *MacroGetCommand) FlagSet() *pflag.FlagSet {
	fs := c.Meta.FlagSet(c.Name(), command.FlagSetClient)
	fs.String("netrc-file", "", "path to the netrc file (overrides $NETRC and ~/.netrc)")
	c.flags = fs
	return fs
}

func (c *MacroGetCommand) Name() string {
	return "macro-get"
}

func (c *MacroGetCommand) Synopsis() string {
	return "Print a macro from the .netrc file"
}

func (c *MacroGetCommand) Run(args []string) int {
	return command.Execute(c, args, c.run)
}

func (c *MacroGetCommand) run(arguments map[string]command.Argument) error {
	name := arguments["name"].StringValue()

	n, err := c.parse()
	if err != nil {
		return err
	}

	macro := n.Macro(name)
	if macro == nil {
		return fmt.Errorf("Invalid macro '%s' specified", name)
	}
	if body := strings.TrimSuffix(macro.Body, "\n"); body != "" {
		c.Ui.Output(body)
	}
	return nil
}

func (c *MacroGetCommand) parse() (*netrc.Netrc, error) {
	netrcFlag, _ := c.flags.GetString("netrc-file")
	return parseNetrc(netrcFlag)
}

// parseNetrc resolves the netrc path, creating the file when it is missing,
// and parses it.
func parseNetrc(flagValue string) (*netrc.Netrc, error) {
	netrcFile, err := resolveNetrcPath(flagValue)
	if err != nil {
		return nil, err
	}
	if err := ensureNetrcExists(netrcFile); err != nil {
		return nil, err
	}
	return netrc.Parse(netrcFile)
}
