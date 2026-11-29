// SPDX-License-Identifier: GPL-3.0-or-later

package apps

import (
	"errors"
	"os"
	"path/filepath"
)

// Removing Steam, an optional app ([[step-5.0.1-optional-gaming-apps]], approved demo
// design/demos/5.0.1b-steam-optional.html): once its package is gone, its folder is cleaned.
//
// Keeping the games (owner, 2026-11-29): only Steam's program files go (its runtime, about 2.4 GB,
// downloaded again by Steam at its next first start); the games, the saves, Steam's settings and
// the sign-in stay, so that Steam installed again finds everything where it was. Steam's list of
// library folders and the Proton chosen for each game live in its settings (config), which stay.
//
// Deleting the games too: Steam's whole folder and its links (~/.steam), and on every other library
// folder listed (the disks prepared for games, steamdisks.go) its steamapps folder and Steam's mark;
// a library folder left empty goes too. A disk that is not connected is left as it is.

// steamKept are the parts of Steam's folder that stay when the games are kept.
var steamKept = map[string]bool{
	"steamapps":            true, // the games, and Steam's list of library folders
	"userdata":             true, // the saves and each account's settings
	"config":               true, // the sign-in, the library folders, each game's Proton
	"compatibilitytools.d": true, // compatibility tools added by hand
}

// ErrNotSteamFolder: the folder given is not Steam's (nothing is removed).
var ErrNotSteamFolder = errors.New("not Steam's folder")

// RemoveSteamFiles cleans Steam's folder dir (~/.local/share/Steam) after its package was removed;
// links is ~/.steam. With deleteGames the games and saves go too, on every library folder.
func RemoveSteamFiles(dir, links string, deleteGames bool) error {
	dir = filepath.Clean(dir)
	if !filepath.IsAbs(dir) || filepath.Base(dir) != "Steam" {
		return ErrNotSteamFolder
	}
	if _, err := os.Stat(dir); errors.Is(err, os.ErrNotExist) {
		return nil
	}
	var errs []error
	if !deleteGames {
		entries, err := os.ReadDir(dir)
		if err != nil {
			return err
		}
		for _, e := range entries {
			if !steamKept[e.Name()] {
				errs = append(errs, os.RemoveAll(filepath.Join(dir, e.Name())))
			}
		}
		return errors.Join(errs...)
	}
	// the other library folders, read before Steam's own list goes
	for _, lib := range steamLibraries(dir) {
		lib = filepath.Clean(lib)
		if lib == dir || !filepath.IsAbs(lib) || lib == "/" {
			continue
		}
		if _, err := os.Stat(filepath.Join(lib, "steamapps")); err != nil {
			continue // a disk that is not connected, or no games there
		}
		errs = append(errs, os.RemoveAll(filepath.Join(lib, "steamapps")))
		_ = os.Remove(filepath.Join(lib, "libraryfolder.vdf"))
		_ = os.Remove(lib) // only when it is left empty (never a disk's top with other files)
	}
	errs = append(errs, os.RemoveAll(dir))
	if links != "" && filepath.Base(filepath.Clean(links)) == ".steam" {
		errs = append(errs, os.RemoveAll(links))
	}
	return errors.Join(errs...)
}
