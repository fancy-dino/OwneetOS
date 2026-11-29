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
// Keeping the games (owner, 2026-11-29): nothing of Steam's folder goes, only its package, so that Steam
// installed again finds everything where it was, its sign-in included, without downloading itself
// again. (Its program files, about 2.4 GB, were deleted until owneetd 0.31.1: after the reinstallation
// Steam updated itself again and the owner's sign-in was lost, [[open-items]] 48.)
//
// Deleting the games too: Steam's whole folder and its links (~/.steam), and on every other library
// folder listed (the disks prepared for games, steamdisks.go) its steamapps folder and Steam's mark;
// a library folder left empty goes too. A disk that is not connected is left as it is.

// ErrNotSteamFolder: the folder given is not Steam's (nothing is removed).
var ErrNotSteamFolder = errors.New("not Steam's folder")

// RemoveSteamFiles cleans Steam's folder dir (~/.local/share/Steam) after its package was removed;
// links is ~/.steam. Without deleteGames nothing is touched; with it the games and saves go too, on
// every library folder.
func RemoveSteamFiles(dir, links string, deleteGames bool) error {
	dir = filepath.Clean(dir)
	if !filepath.IsAbs(dir) || filepath.Base(dir) != "Steam" {
		return ErrNotSteamFolder
	}
	if _, err := os.Stat(dir); errors.Is(err, os.ErrNotExist) {
		return nil
	}
	if !deleteGames {
		return nil
	}
	var errs []error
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
