package commands

import (
	"encoding/json"
	"fmt"
	"strings"

	"github.com/dokku/go-netrc"
	"github.com/josegonzalez/cli-skeleton/command"
	"github.com/posener/complete"
	"github.com/spf13/pflag"
)

var validGetFields = []string{"login", "password", "account"}
var defaultGetFields = []string{"login", "password"}

type GetCommand struct {
	command.Meta

	flags *pflag.FlagSet
}

func (c *GetCommand) Help() string {
	return command.CommandHelp(c)
}

func (c *GetCommand) Arguments() []command.Argument {
	args := []command.Argument{}
	args = append(args, command.Argument{
		Name:     "name",
		Optional: false,
		Type:     command.ArgumentString,
	})
	return args
}

func (c *GetCommand) AutocompleteFlags() complete.Flags {
	return command.MergeAutocompleteFlags(
		c.Meta.AutocompleteFlags(command.FlagSetClient),
		complete.Flags{},
	)
}

func (c *GetCommand) AutocompleteArgs() complete.Predictor {
	return complete.PredictNothing
}

func (c *GetCommand) Examples() []command.Example {
	return []command.Example{
		{
			Description: "Get an entry from the .netrc file",
			Command:     fmt.Sprintf("%s %s github.com", c.AppName(), c.Name()),
		},
		{
			Description: "Get a single field",
			Command:     fmt.Sprintf("%s %s github.com --field password", c.AppName(), c.Name()),
		},
		{
			Description: "Get specific fields as JSON",
			Command:     fmt.Sprintf("%s %s github.com --field login --field password --format json", c.AppName(), c.Name()),
		},
		{
			Description: "Get fields as eval-safe shell variable assigns",
			Command:     fmt.Sprintf("%s %s github.com --format shell", c.AppName(), c.Name()),
		},
	}
}

func (c *GetCommand) FlagSet() *pflag.FlagSet {
	fs := c.Meta.FlagSet(c.Name(), command.FlagSetClient)
	fs.String("netrc-file", "", "path to the netrc file (overrides $NETRC and ~/.netrc)")
	fs.StringArray("field", []string{}, "field to output (login, password, account); repeatable")
	fs.String("format", "text", "output format: text, json, or shell")
	c.flags = fs
	return fs
}

func (c *GetCommand) Name() string {
	return "get"
}

func (c *GetCommand) Synopsis() string {
	return "Get an entry from the .netrc file"
}

func (c *GetCommand) Run(args []string) int {
	return command.Execute(c, args, c.run)
}

func (c *GetCommand) run(arguments map[string]command.Argument) error {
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
		return fmt.Errorf("Invalid machine '%v' specified", name)
	}

	format, _ := c.flags.GetString("format")
	if format != "text" && format != "json" && format != "shell" {
		return fmt.Errorf("Invalid format '%s' specified, must be 'text', 'json', or 'shell'", format)
	}

	fields, _ := c.flags.GetStringArray("field")
	userSuppliedFields := len(fields) > 0
	if !userSuppliedFields {
		fields = defaultGetFields
	}
	for _, f := range fields {
		if !isValidGetField(f) {
			return fmt.Errorf("Invalid field '%s' specified, must be one of 'login', 'password', 'account'", f)
		}
	}

	if format == "text" && !userSuppliedFields {
		c.Ui.Output(fmt.Sprintf("%s:%s", machine.Get("login"), machine.Get("password")))
		return nil
	}

	switch format {
	case "json":
		out, err := renderGetJSON(machine, fields)
		if err != nil {
			return err
		}
		c.Ui.Output(out)
	case "shell":
		c.Ui.Output(renderGetShell(machine, fields))
	default:
		c.Ui.Output(renderGetText(machine, fields))
	}

	return nil
}

func isValidGetField(f string) bool {
	for _, v := range validGetFields {
		if v == f {
			return true
		}
	}
	return false
}

func renderGetText(m *netrc.Machine, fields []string) string {
	if len(fields) == 1 {
		return m.Get(fields[0])
	}
	lines := make([]string, 0, len(fields))
	for _, f := range fields {
		lines = append(lines, fmt.Sprintf("%s=%s", f, m.Get(f)))
	}
	return strings.Join(lines, "\n")
}

func renderGetJSON(m *netrc.Machine, fields []string) (string, error) {
	out := make(map[string]string, len(fields))
	for _, f := range fields {
		out[f] = m.Get(f)
	}
	b, err := json.MarshalIndent(out, "", "  ")
	if err != nil {
		return "", err
	}
	return string(b), nil
}

func renderGetShell(m *netrc.Machine, fields []string) string {
	lines := make([]string, 0, len(fields))
	for _, f := range fields {
		lines = append(lines, fmt.Sprintf("%s=%s", f, shellEscape(m.Get(f))))
	}
	return strings.Join(lines, "\n")
}

func shellEscape(s string) string {
	return "'" + strings.ReplaceAll(s, "'", `'\''`) + "'"
}
