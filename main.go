package main

import (
	"context"
	"netrc/commands"
	"os"

	"github.com/josegonzalez/cli-skeleton/command"
	"github.com/mitchellh/cli"
)

var AppName = "netrc"

var Version string

func main() {
	os.Exit(Run(os.Args[1:]))
}

// Executes the specified command
func Run(args []string) int {
	return command.Main(context.Background(), AppName, Version, args, Commands)
}

// Returns a list of implemented commands
func Commands(ctx context.Context, meta command.Meta) map[string]cli.CommandFactory {
	return map[string]cli.CommandFactory{
		"set": func() (cli.Command, error) {
			return &commands.SetCommand{Meta: meta}, nil
		},
		"get": func() (cli.Command, error) {
			return &commands.GetCommand{Meta: meta}, nil
		},
		"list": func() (cli.Command, error) {
			return &commands.ListCommand{Meta: meta}, nil
		},
		"rename": func() (cli.Command, error) {
			return &commands.RenameCommand{Meta: meta}, nil
		},
		"unset": func() (cli.Command, error) {
			return &commands.UnsetCommand{Meta: meta}, nil
		},
		"version": func() (cli.Command, error) {
			return &command.VersionCommand{Meta: meta}, nil
		},
	}
}
