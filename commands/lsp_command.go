package commands

import (
	"context"
	"fmt"
	"os"

	"github.com/dokku/go-netrc/lsp"
	"github.com/josegonzalez/cli-skeleton/command"
	"github.com/posener/complete"
	"github.com/spf13/pflag"
)

type LspCommand struct {
	command.Meta

	flags *pflag.FlagSet
}

func (c *LspCommand) Help() string {
	return command.CommandHelp(c)
}

func (c *LspCommand) Arguments() []command.Argument {
	return []command.Argument{}
}

func (c *LspCommand) AutocompleteFlags() complete.Flags {
	return command.MergeAutocompleteFlags(
		c.Meta.AutocompleteFlags(command.FlagSetClient),
		complete.Flags{},
	)
}

func (c *LspCommand) AutocompleteArgs() complete.Predictor {
	return complete.PredictNothing
}

func (c *LspCommand) Examples() []command.Example {
	return []command.Example{
		{
			Description: "Start the language server for an editor",
			Command:     fmt.Sprintf("%s %s", c.AppName(), c.Name()),
		},
	}
}

func (c *LspCommand) FlagSet() *pflag.FlagSet {
	fs := c.Meta.FlagSet(c.Name(), command.FlagSetClient)
	// Editors often pass --stdio; it is the only transport, so accept it.
	fs.Bool("stdio", true, "communicate over stdin and stdout (the only transport)")
	c.flags = fs
	return fs
}

func (c *LspCommand) Name() string {
	return "lsp"
}

func (c *LspCommand) Synopsis() string {
	return "Run a language server for netrc files over stdio"
}

func (c *LspCommand) Run(args []string) int {
	return command.Execute(c, args, c.run)
}

func (c *LspCommand) run(arguments map[string]command.Argument) error {
	ctx := c.Context
	if ctx == nil {
		ctx = context.Background()
	}
	return lsp.Serve(ctx, os.Stdin, os.Stdout, lsp.Options{Name: c.AppName(), Version: c.Version()})
}
