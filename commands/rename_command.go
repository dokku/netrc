package commands

import (
	"fmt"

	"github.com/dokku/go-netrc"
	"github.com/josegonzalez/cli-skeleton/command"
	"github.com/posener/complete"
	"github.com/spf13/pflag"
)

type RenameCommand struct {
	command.Meta

	flags *pflag.FlagSet
}

func (c *RenameCommand) Help() string {
	return command.CommandHelp(c)
}

func (c *RenameCommand) Arguments() []command.Argument {
	args := []command.Argument{}
	args = append(args, command.Argument{
		Name:     "old-name",
		Optional: false,
		Type:     command.ArgumentString,
	})
	args = append(args, command.Argument{
		Name:     "new-name",
		Optional: false,
		Type:     command.ArgumentString,
	})
	return args
}

func (c *RenameCommand) AutocompleteFlags() complete.Flags {
	return command.MergeAutocompleteFlags(
		c.Meta.AutocompleteFlags(command.FlagSetClient),
		complete.Flags{},
	)
}

func (c *RenameCommand) AutocompleteArgs() complete.Predictor {
	return complete.PredictNothing
}

func (c *RenameCommand) Examples() []command.Example {
	return []command.Example{
		{
			Description: "Rename an entry in the .netrc file",
			Command:     fmt.Sprintf("%s %s old.example.com new.example.com", c.AppName(), c.Name()),
		},
		{
			Description: "Overwrite an existing destination with --force",
			Command:     fmt.Sprintf("%s %s old.example.com new.example.com --force", c.AppName(), c.Name()),
		},
	}
}

func (c *RenameCommand) FlagSet() *pflag.FlagSet {
	fs := c.Meta.FlagSet(c.Name(), command.FlagSetClient)
	fs.String("netrc-file", "", "path to the netrc file (overrides $NETRC and ~/.netrc)")
	fs.Bool("force", false, "overwrite the destination machine if it already exists")
	c.flags = fs
	return fs
}

func (c *RenameCommand) Name() string {
	return "rename"
}

func (c *RenameCommand) Synopsis() string {
	return "Rename an entry in the .netrc file"
}

func (c *RenameCommand) Run(args []string) int {
	return command.Execute(c, args, c.run)
}

func (c *RenameCommand) run(arguments map[string]command.Argument) error {
	oldName := arguments["old-name"].StringValue()
	newName := arguments["new-name"].StringValue()
	force, _ := c.flags.GetBool("force")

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

	src := n.Machine(oldName)
	if src == nil {
		return fmt.Errorf("Invalid machine '%s' specified", oldName)
	}

	if oldName == newName {
		return nil
	}

	login := src.Get("login")
	password := src.Get("password")
	account := src.Get("account")

	// Machine names match case-insensitively, so a rename that only changes
	// case finds the source as the destination.
	if dst := n.Machine(newName); dst != nil && dst != src {
		if !force {
			return fmt.Errorf("Machine '%s' already exists, pass --force to overwrite", newName)
		}
		c.Ui.Warn(fmt.Sprintf("Warning: overwriting existing machine '%s'", newName))
		n.AST().Remove(dst.Node())
	}

	if !src.IsDefault && newName != defaultMachineName {
		// Rename in place, keeping the entry's position, comments and any
		// other properties.
		if err := src.Node().SetName(newName); err != nil {
			return err
		}
		return n.Save()
	}

	if newName == defaultMachineName {
		var dst *netrc.Machine
		n, dst, err = getOrCreateDefault(n)
		if err != nil {
			return err
		}
		dst.Set("login", login)
		dst.Set("password", password)
		if account != "" {
			dst.Set("account", account)
		}
	} else {
		n.AddMachine(newName, login, password)
		if account != "" {
			n.Machine(newName).Set("account", account)
		}
	}
	n.AST().Remove(src.Node())

	return n.Save()
}
