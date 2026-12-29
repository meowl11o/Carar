// My Spring Carar Windows launcher 1.0.1. No third-party dependencies.
// Uses the platform's standard os/exec implementation instead of custom PE tables.
package main

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"time"
)

// Override through -ldflags -X; main.TestPlan verifies all three.
var selected = "d3d12"

type launch struct {
	engine, pack, dir, driver, method, title, gameLog, launchLog string
	args                                                         []string
}

func plan(executable, tmp, driver string, rest []string) (launch, error) {
	var p launch
	switch driver {
	case "d3d12":
		p.method, p.title = "forward_plus", "DirectX12"
	case "vulkan":
		p.method, p.title = "forward_plus", "Vulkan"
	case "opengl3":
		p.method, p.title = "gl_compatibility", "OpenGL"
	default:
		return p, fmt.Errorf("unknown renderer: %q", driver)
	}
	p.driver = driver
	p.dir = filepath.Dir(executable)
	p.engine = filepath.Join(p.dir, "MySpringCarar.exe")
	p.pack = filepath.Join(p.dir, "MySpringCarar.pck")
	p.gameLog = filepath.Join(tmp, "MySpringCarar-"+p.title+".log")
	p.launchLog = filepath.Join(tmp, "MySpringCarar-"+p.title+"-launcher.log")
	// Exactly the arguments that succeeded in the customer's direct PowerShell launch.
	// The official Godot export discovers the adjacent .pck by executable basename.
	p.args = append([]string{"--rendering-method", p.method, "--rendering-driver", p.driver, "--log-file", p.gameLog}, rest...)
	return p, nil
}
func execute(p launch) (int, error) {
	log, err := os.OpenFile(p.launchLog, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0666)
	if err != nil {
		return 1, fmt.Errorf("cannot write launcher log: %w", err)
	}
	defer log.Close()
	fmt.Fprintf(log, "My Spring Carar launcher 1.0.1\nTime: %s\nRequested: %s / %s\nEngine: %s\nWorking directory: %s\nPCK adjacent (auto-detected): %s\nArguments: %q\nGame log: %s\n", time.Now().Format(time.RFC3339), p.method, p.driver, p.engine, p.dir, p.pack, p.args, p.gameLog)
	for _, file := range []string{p.engine, p.pack} {
		st, e := os.Stat(file)
		if e != nil || st.IsDir() {
			fmt.Fprintf(log, "ERROR: missing expected file %q: %v\n", file, e)
			return 1, fmt.Errorf("missing required file: %s", file)
		}
		fmt.Fprintf(log, "Verified adjacent file: %s (%d bytes)\n", file, st.Size())
	}
	// os/exec on Windows creates a native Unicode command line with correct
	// quoting; Cmd.Dir fixes the working directory. We leave Cmd.Env unset
	// to inherit the actual user's environment, just like launching directly.
	cmd := exec.Command(p.engine, p.args...)
	cmd.Dir = p.dir
	cmd.Stdout = log
	cmd.Stderr = log
	if e := log.Sync(); e != nil {
		return 1, e
	}
	if e := cmd.Start(); e != nil {
		fmt.Fprintf(log, "ERROR: CreateProcess/start: %v\n", e)
		return 1, e
	}
	fmt.Fprintf(log, "Child started: PID %d\n", cmd.Process.Pid)
	err = cmd.Wait()
	code := cmd.ProcessState.ExitCode()
	fmt.Fprintf(log, "Child exit code: %d (0x%08X)\n", code, uint32(code))
	if err != nil {
		fmt.Fprintf(log, "Wait result: %v\n", err)
	}
	return code, err
}
func main() {
	executable, err := os.Executable()
	if err != nil {
		notify("My Spring Carar", fmt.Sprintf("Cannot find launcher directory: %v", err))
		os.Exit(1)
	}
	p, err := plan(executable, os.TempDir(), selected, os.Args[1:])
	if err != nil {
		notify("My Spring Carar", err.Error())
		os.Exit(1)
	}
	code, err := execute(p)
	if err != nil || code != 0 {
		notify("My Spring Carar — "+p.title, fmt.Sprintf("Game could not start or exited with error (0x%08X).\n\nLauncher log: %s\nGame log: %s\n\nYou can also try the corresponding .bat or another renderer.\n%v", uint32(code), p.launchLog, p.gameLog, err))
		if code == 0 {
			code = 1
		}
	}
	os.Exit(code)
}
