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

type ListCommand struct {
	command.Meta

	flags *pflag.FlagSet
}

type machineEntry struct {
	Name     string `json:"name"`
	Login    string `json:"login"`
	Password string `json:"password"`
	Account  string `json:"account"`
}

func (c *ListCommand) Help() string {
	return command.CommandHelp(c)
}

func (c *ListCommand) Arguments() []command.Argument {
	return []command.Argument{}
}

func (c *ListCommand) AutocompleteFlags() complete.Flags {
	return command.MergeAutocompleteFlags(
		c.Meta.AutocompleteFlags(command.FlagSetClient),
		complete.Flags{},
	)
}

func (c *ListCommand) AutocompleteArgs() complete.Predictor {
	return complete.PredictNothing
}

func (c *ListCommand) Examples() []command.Example {
	return []command.Example{
		{
			Description: "List all machines in the .netrc file",
			Command:     fmt.Sprintf("%s %s", c.AppName(), c.Name()),
		},
		{
			Description: "List machines including the default block as JSON",
			Command:     fmt.Sprintf("%s %s --include-default --format json", c.AppName(), c.Name()),
		},
	}
}

func (c *ListCommand) FlagSet() *pflag.FlagSet {
	fs := c.Meta.FlagSet(c.Name(), command.FlagSetClient)
	fs.String("netrc-file", "", "path to the netrc file (overrides $NETRC and ~/.netrc)")
	fs.String("format", "text", "output format: text or json")
	fs.Bool("with-fields", false, "include login/password/account for each machine")
	fs.Bool("include-default", false, "include the default block in the output")
	c.flags = fs
	return fs
}

func (c *ListCommand) Name() string {
	return "list"
}

func (c *ListCommand) Synopsis() string {
	return "List machines in the .netrc file"
}

func (c *ListCommand) Run(args []string) int {
	return command.Execute(c, args, c.run)
}

func (c *ListCommand) run(arguments map[string]command.Argument) error {
	format, _ := c.flags.GetString("format")
	if format != "text" && format != "json" {
		return fmt.Errorf("Invalid format '%s' specified, must be 'text' or 'json'", format)
	}

	withFields, _ := c.flags.GetBool("with-fields")
	includeDefault, _ := c.flags.GetBool("include-default")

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

	machines := make([]*netrc.Machine, 0, len(n.Machines()))
	for _, m := range n.Machines() {
		if m.IsDefault && !includeDefault {
			continue
		}
		machines = append(machines, m)
	}

	if format == "json" {
		out, err := renderJSON(machines, withFields)
		if err != nil {
			return err
		}
		c.Ui.Output(out)
		return nil
	}

	if out := renderText(machines, withFields); out != "" {
		c.Ui.Output(out)
	}
	return nil
}

func renderText(machines []*netrc.Machine, withFields bool) string {
	var lines []string
	for _, m := range machines {
		if !withFields {
			lines = append(lines, m.Name)
			continue
		}
		parts := []string{
			m.Name,
			fmt.Sprintf("login=%s", m.Get("login")),
			fmt.Sprintf("password=%s", m.Get("password")),
		}
		if account := m.Get("account"); account != "" {
			parts = append(parts, fmt.Sprintf("account=%s", account))
		}
		lines = append(lines, strings.Join(parts, "\t"))
	}
	return strings.Join(lines, "\n")
}

func renderJSON(machines []*netrc.Machine, withFields bool) (string, error) {
	if !withFields {
		names := make([]string, 0, len(machines))
		for _, m := range machines {
			names = append(names, m.Name)
		}
		b, err := json.MarshalIndent(names, "", "  ")
		if err != nil {
			return "", err
		}
		return string(b), nil
	}

	entries := make([]machineEntry, 0, len(machines))
	for _, m := range machines {
		entries = append(entries, machineEntry{
			Name:     m.Name,
			Login:    m.Get("login"),
			Password: m.Get("password"),
			Account:  m.Get("account"),
		})
	}
	b, err := json.MarshalIndent(entries, "", "  ")
	if err != nil {
		return "", err
	}
	return string(b), nil
}
