// SPDX-License-Identifier: GPL-3.0-or-later

// Package eject lets a USB disk go before it is unplugged: Settings → Advanced → "Remove a disk
// safely" (approved demo design/demos/6.12-remove-disk-safely.html, open item 44, [[disks]]). The
// disk's file system, mounted by owneet-mount, is unmounted by the root unit
// owneet-eject@<kernel name>.service, which polkit lets the console user start; the unmount is never
// forced, so a disk something still uses (a game, a copy, a video playing) stays mounted and the
// player is told. Its data are all written once the unit has ended well; the disk is mounted again
// only when it is plugged back in.
package eject

import (
	"errors"
	"log/slog"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

// Errors returned to the API.
var (
	ErrInvalid = errors.New("not a disk that can be removed")
	ErrBusy    = errors.New("the disk is in use")
)

// Runner starts a unit and waits for its end: systemd's job result ("done" when it worked).
type Runner interface {
	Run(unit string) (string, error)
}

// Manager unmounts the disks the player removes.
type Manager struct {
	Log   *slog.Logger
	Units Runner
	// StateDir is owneet-mount's: one file per mounted file system, named after its kernel name,
	// whose first line is its folder (/run/owneet-mount)
	StateDir string
}

var kernelName = regexp.MustCompile(`^[a-z0-9]+$`)

// name is the kernel name of the file system mounted at path by owneet-mount ("" when none is).
func (m *Manager) name(path string) string {
	entries, err := os.ReadDir(m.StateDir)
	if err != nil {
		return ""
	}
	for _, e := range entries {
		if e.IsDir() || !kernelName.MatchString(e.Name()) {
			continue
		}
		data, err := os.ReadFile(filepath.Join(m.StateDir, e.Name()))
		if err != nil {
			continue
		}
		if first, _, _ := strings.Cut(string(data), "\n"); filepath.Clean(first) == path {
			return e.Name()
		}
	}
	return ""
}

// Eject unmounts the disk mounted at path (its folder, as the interface lists it): nil when it can
// be unplugged, ErrBusy when something still uses it (it stays as it was).
func (m *Manager) Eject(path string) error {
	path = filepath.Clean(path)
	if !filepath.IsAbs(path) {
		return ErrInvalid
	}
	name := m.name(path)
	if name == "" {
		return ErrInvalid
	}
	result, err := m.Units.Run("owneet-eject@" + name + ".service")
	if err != nil {
		m.Log.Warn("removing a disk: the unit could not run", "disk", path, "err", err)
		return err
	}
	if result != "done" {
		// still mounted (owneet-mount left its state): something uses it
		if m.name(path) != "" {
			m.Log.Info("removing a disk: still in use, left mounted", "disk", path, "result", result)
			return ErrBusy
		}
		m.Log.Warn("removing a disk did not work", "disk", path, "result", result)
		return ErrInvalid
	}
	m.Log.Info("disk removed safely: it can be unplugged", "disk", path)
	return nil
}
