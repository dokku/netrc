package commands

import (
	"errors"
	"fmt"
	"io"
	"os"

	"github.com/josegonzalez/cli-skeleton/command"
	"github.com/posener/complete"
	"github.com/spf13/pflag"
)

type MacroSetCommand struct {
	command.Meta

	flags *pflag.FlagSet
}

func (c *MacroSetCommand) Help() string {
	return command.CommandHelp(c)
}

func (c *MacroSetCommand) Arguments() []command.Argument {
	return []command.Argument{
		{Name: "name", Optional: false, Type: command.ArgumentString},
		{Name: "body", Optional: true, Type: command.ArgumentString},
	}
}

func (c *MacroSetCommand) AutocompleteFlags() complete.Flags {
	return command.MergeAutocompleteFlags(
		c.Meta.AutocompleteFlags(command.FlagSetClient),
		complete.Flags{},
	)
}

func (c *MacroSetCommand) AutocompleteArgs() complete.Predictor {
	return complete.PredictNothing
}

func (c *MacroSetCommand) Examples() []command.Example {
	return []command.Example{
		{
			Description: "Define a one-line macro",
			Command:     fmt.Sprintf("%s %s init binary", c.AppName(), c.Name()),
		},
		{
			Description: "Define a multi-line macro from stdin",
			Command:     fmt.Sprintf("printf 'binary\\nput file.tar\\n' | %s %s upload --stdin", c.AppName(), c.Name()),
		},
	}
}

func (c *MacroSetCommand) FlagSet() *pflag.FlagSet {
	fs := c.Meta.FlagSet(c.Name(), command.FlagSetClient)
	fs.String("netrc-file", "", "path to the netrc file (overrides $NETRC and ~/.netrc)")
	fs.Bool("stdin", false, "read the macro body from stdin instead of as a positional argument")
	c.flags = fs
	return fs
}

func (c *MacroSetCommand) Name() string {
	return "macro-set"
}

func (c *MacroSetCommand) Synopsis() string {
	return "Set a macro in the .netrc file"
}

func (c *MacroSetCommand) Run(args []string) int {
	return command.Execute(c, args, c.run)
}

func (c *MacroSetCommand) run(arguments map[string]command.Argument) error {
	name := arguments["name"].StringValue()
	useStdin, _ := c.flags.GetBool("stdin")

	bodyArg, hasBody := arguments["body"]
	hasBody = hasBody && bodyArg.HasValue
	if useStdin && hasBody {
		return errors.New("--stdin and a body argument are mutually exclusive")
	}
	if !useStdin && !hasBody {
		return errors.New("a macro body is required, as an argument or with --stdin")
	}

	var body string
	if useStdin {
		buf, err := io.ReadAll(os.Stdin)
		if err != nil {
			return fmt.Errorf("failed to read macro body from stdin: %w", err)
		}
		body = string(buf)
	} else {
		body = bodyArg.StringValue()
	}

	netrcFlag, _ := c.flags.GetString("netrc-file")
	n, err := parseNetrc(netrcFlag)
	if err != nil {
		return err
	}
	if err := n.SetMacro(name, body); err != nil {
		return err
	}
	return n.Save()
}
