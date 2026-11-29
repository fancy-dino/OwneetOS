// SPDX-License-Identifier: GPL-3.0-or-later

package apps

import (
	"errors"
	"os"
	"path/filepath"
	"testing"
)

// steamTree: Steam's folder with its runtime, games, saves and settings, a second library on a disk
// (with the disk's own files beside it), and ~/.steam.
func steamTree(t *testing.T) (home, dir, disk string) {
	t.Helper()
	home = t.TempDir()
	dir = filepath.Join(home, ".local", "share", "Steam")
	disk = filepath.Join(home, "media", "SATA")
	for _, d := range []string{"ubuntu12_32/steam-runtime", "steamrt64", "appcache", "logs", "steamapps/common/Game",
		"userdata/123/remote", "config", "compatibilitytools.d/Tool"} {
		os.MkdirAll(filepath.Join(dir, d), 0o755)
	}
	os.WriteFile(filepath.Join(dir, "steam.sh"), []byte("x"), 0o755)
	os.WriteFile(filepath.Join(dir, "userdata", "123", "remote", "save.dat"), []byte("save"), 0o644)
	os.WriteFile(filepath.Join(dir, "config", "config.vdf"), []byte("cfg"), 0o644)
	lib := filepath.Join(disk, "SteamLibrary")
	os.MkdirAll(filepath.Join(lib, "steamapps", "common", "Other"), 0o755)
	os.WriteFile(filepath.Join(lib, "libraryfolder.vdf"), []byte("lib"), 0o644)
	os.MkdirAll(filepath.Join(disk, "Giochi"), 0o755)
	os.WriteFile(filepath.Join(dir, "steamapps", "libraryfolders.vdf"), []byte(`"libraryfolders"
{
	"0"
	{
		"path"		"`+dir+`"
	}
	"1"
	{
		"path"		"`+lib+`"
	}
	"2"
	{
		"path"		"/run/media/owneet/GONE/SteamLibrary"
	}
}
`), 0o644)
	os.MkdirAll(filepath.Join(home, ".steam"), 0o755)
	return home, dir, disk
}

func steamExists(p string) bool { _, err := os.Stat(p); return err == nil }

func TestRemoveSteamKeepsTheGames(t *testing.T) {
	home, dir, disk := steamTree(t)
	if err := RemoveSteamFiles(dir, filepath.Join(home, ".steam"), false); err != nil {
		t.Fatal(err)
	}
	for _, gone := range []string{"ubuntu12_32", "steamrt64", "appcache", "logs", "steam.sh"} {
		if steamExists(filepath.Join(dir, gone)) {
			t.Errorf("%s stayed", gone)
		}
	}
	for _, kept := range []string{"steamapps/common/Game", "userdata/123/remote/save.dat", "config/config.vdf", "compatibilitytools.d/Tool"} {
		if !steamExists(filepath.Join(dir, kept)) {
			t.Errorf("%s was removed", kept)
		}
	}
	if !steamExists(filepath.Join(disk, "SteamLibrary", "steamapps", "common", "Other")) || !steamExists(filepath.Join(home, ".steam")) {
		t.Error("another library or ~/.steam was touched")
	}
}

func TestRemoveSteamWithTheGames(t *testing.T) {
	home, dir, disk := steamTree(t)
	if err := RemoveSteamFiles(dir, filepath.Join(home, ".steam"), true); err != nil {
		t.Fatal(err)
	}
	if steamExists(dir) || steamExists(filepath.Join(home, ".steam")) {
		t.Error("Steam's folder or ~/.steam stayed")
	}
	if steamExists(filepath.Join(disk, "SteamLibrary")) {
		t.Error("the other library stayed")
	}
	if !steamExists(filepath.Join(disk, "Giochi")) {
		t.Error("the disk's own files were touched")
	}
}

func TestRemoveSteamRefusesAnotherFolder(t *testing.T) {
	home := t.TempDir()
	os.MkdirAll(filepath.Join(home, "Documents"), 0o755)
	if err := RemoveSteamFiles(filepath.Join(home, "Documents"), "", true); !errors.Is(err, ErrNotSteamFolder) {
		t.Fatalf("another folder: %v", err)
	}
	if !steamExists(filepath.Join(home, "Documents")) {
		t.Fatal("another folder was removed")
	}
}
