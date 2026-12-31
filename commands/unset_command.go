package commands

import (
	"fmt"

	"github.com/dokku/go-netrc"
	"github.com/josegonzalez/cli-skeleton/command"
	"github.com/posener/complete"
	"github.com/spf13/pflag"
)

type UnsetCommand struct {
	command.Meta

	flags *pflag.FlagSet
}

func (c *UnsetCommand) Help() string {
	return command.CommandHelp(c)
}

func (c *UnsetCommand) Arguments() []command.Argument {
	args := []command.Argument{}
	args = append(args, command.Argument{
		Name:     "name",
		Optional: false,
		Type:     command.ArgumentString,
	})
	return args
}

func (c *UnsetCommand) AutocompleteFlags() complete.Flags {
	return command.MergeAutocompleteFlags(
		c.Meta.AutocompleteFlags(command.FlagSetClient),
		complete.Flags{},
	)
}

func (c *UnsetCommand) AutocompleteArgs() complete.Predictor {
	return complete.PredictNothing
}

func (c *UnsetCommand) Examples() []command.Example {
	return []command.Example{
		{
			Description: "Unset an entry in the .netrc file",
			Command:     fmt.Sprintf("%s %s github.com", c.AppName(), c.Name()),
		},
	}
}

func (c *UnsetCommand) FlagSet() *pflag.FlagSet {
	fs := c.Meta.FlagSet(c.Name(), command.FlagSetClient)
	fs.String("netrc-file", "", "path to the netrc file (overrides $NETRC and ~/.netrc)")
	c.flags = fs
	return fs
}

func (c *UnsetCommand) Name() string {
	return "unset"
}

func (c *UnsetCommand) Synopsis() string {
	return "Unset an entry from the .netrc file"
}

func (c *UnsetCommand) Run(args []string) int {
	return command.Execute(c, args, c.run)
}

func (c *UnsetCommand) run(arguments map[string]command.Argument) error {
	name := arguments["name"].StringValue()

	netrcFlag, _ := c.flags.GetString("netrc-file")
	netrcFile, err := resolveNetrcPath(netrcFlag)
	if err != nil {
		return err
	}
	if err := ensureNetrcExists(netrcFile); err != nil {
		return err
	}

	n, err := netrc.Parse(netrcFile)
	if err != nil {
		return err
	}

	machine := n.Machine(name)
	if machine == nil {
		return nil
	}

	n.RemoveMachine(name)
	return n.Save()
}
