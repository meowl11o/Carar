package main

import (
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
)

func TestPlanGood(t *testing.T) {
	for _, c := range []struct{ driver, method, title string }{{"d3d12", "forward_plus", "DirectX12"}, {"vulkan", "forward_plus", "Vulkan"}, {"opengl3", "gl_compatibility", "OpenGL"}} {
		dir := filepath.Join("C:", "Folder Space", "Путь игры")
		tmp := filepath.Join("Temp Space", "тест")
		p, e := plan(filepath.Join(dir, "MySpringCarar-"+c.title+".exe"), tmp, c.driver, []string{"--verbose", "--", "user arg"})
		if e != nil {
			t.Fatal(e)
		}
		if p.dir != dir || p.engine != filepath.Join(dir, "MySpringCarar.exe") || p.pack != filepath.Join(dir, "MySpringCarar.pck") {
			t.Fatalf("bad plan %v", p)
		}
		want := []string{"--rendering-method", c.method, "--rendering-driver", c.driver, "--log-file", filepath.Join(tmp, "MySpringCarar-"+c.title+".log"), "--verbose", "--", "user arg"}
		if !reflect.DeepEqual(p.args, want) {
			t.Fatalf("bad args: %q != %q", p.args, want)
		}
		if strings.Contains(strings.Join(p.args, " "), "--main-pack") {
			t.Fatal("unnecessary main pack")
		}
	}
	if _, e := plan("test.exe", "tmp", "bad", nil); e == nil {
		t.Fatal("unknown driver accepted")
	}
}
func TestExecuteProcess(t *testing.T) {
	if os.Getenv("GOOS") == "windows" {
		t.Skip("Linux fake child fixture only")
	}
	dir := t.TempDir()
	p, e := plan(filepath.Join(dir, "MySpringCarar-DirectX12.exe"), dir, "d3d12", nil)
	if e != nil {
		t.Fatal(e)
	}
	if _, e = execute(p); e == nil {
		t.Fatal("missing files not caught")
	}
	if b, e := os.ReadFile(p.launchLog); e != nil || !strings.Contains(string(b), "missing expected file") {
		t.Fatalf("missing diagnostic %s %v", b, e)
	}
	// Simulates real process creation, stdout/stderr, CWD and arbitrary exit result on Linux.
	script := "#!/bin/sh\n[ \"$PWD\" = \"" + dir + "\" ] || exit 99\nprintf 'child args: %s\\n' \"$@\"\necho 'test error text' >&2\nexit 42\n"
	if e = os.WriteFile(p.engine, []byte(script), 0755); e != nil {
		t.Fatal(e)
	}
	if e = os.WriteFile(p.pack, []byte("PCK fixture"), 0644); e != nil {
		t.Fatal(e)
	}
	code, e := execute(p)
	if code != 42 || e == nil {
		t.Fatalf("exit %d %v", code, e)
	}
	b, e := os.ReadFile(p.launchLog)
	if e != nil {
		t.Fatal(e)
	}
	for _, x := range []string{"Working directory:", dir, "child args: --rendering-method", "child args: forward_plus", "child args: d3d12", "test error text", "Child exit code: 42 (0x0000002A)"} {
		if !strings.Contains(string(b), x) {
			t.Fatalf("missing log %q", x)
		}
	}
}
