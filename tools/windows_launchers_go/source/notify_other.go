//go:build !windows

package main

import (
	"fmt"
	"os"
)

func notify(title, message string) { fmt.Fprintln(os.Stderr, title, message) }
