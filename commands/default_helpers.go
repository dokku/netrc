package commands

import (
	"github.com/dokku/go-netrc"
)

const defaultMachineName = "default"

func findDefault(n *netrc.Netrc) *netrc.Machine {
	for _, m := range n.Machines() {
		if m.IsDefault {
			return m
		}
	}
	return nil
}

// getOrCreateDefault returns the existing default block from n, or appends
// an empty one and returns it.
func getOrCreateDefault(n *netrc.Netrc) (*netrc.Netrc, *netrc.Machine, error) {
	if m := findDefault(n); m != nil {
		return n, m, nil
	}
	n.AST().AddDefault()
	return n, findDefault(n), nil
}
