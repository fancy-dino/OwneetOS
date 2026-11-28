// SPDX-License-Identifier: GPL-3.0-or-later

package eject

import (
	"errors"
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"testing"
)

// fakeUnits plays owneet-eject@: "done" removes the state file (unmounted), anything else leaves it.
type fakeUnits struct {
	dir, result string
	started     []string
}

func (f *fakeUnits) Run(unit string) (string, error) {
	f.started = append(f.started, unit)
	if f.result == "done" {
		os.Remove(filepath.Join(f.dir, "sdb1"))
	}
	return f.result, nil
}

func setup(t *testing.T, result string) (*Manager, *fakeUnits) {
	t.Helper()
	dir := t.TempDir()
	os.WriteFile(filepath.Join(dir, "sdb1"), []byte("/run/media/owneet/DATA\nrw\n\n"), 0o644)
	os.WriteFile(filepath.Join(dir, "nvme0n1p3"), []byte("/run/media/owneet/SATA\nrw\n\n"), 0o644)
	os.WriteFile(filepath.Join(dir, "installing"), []byte("sdc\n"), 0o644)
	units := &fakeUnits{dir: dir, result: result}
	return &Manager{Log: slog.New(slog.NewTextHandler(io.Discard, nil)), Units: units, StateDir: dir}, units
}

func TestEjectStartsTheDisksUnit(t *testing.T) {
	m, units := setup(t, "done")
	if err := m.Eject("/run/media/owneet/DATA/"); err != nil {
		t.Fatal(err)
	}
	if len(units.started) != 1 || units.started[0] != "owneet-eject@sdb1.service" {
		t.Fatalf("units started: %v", units.started)
	}
}

func TestEjectBusyDiskStays(t *testing.T) {
	m, _ := setup(t, "failed")
	if err := m.Eject("/run/media/owneet/DATA"); !errors.Is(err, ErrBusy) {
		t.Fatalf("busy disk: %v", err)
	}
}

func TestEjectUnknownFolder(t *testing.T) {
	m, units := setup(t, "done")
	for _, p := range []string{"/run/media/owneet/OTHER", "relative/DATA", "", "/run/media/owneet"} {
		if err := m.Eject(p); !errors.Is(err, ErrInvalid) {
			t.Errorf("%q: %v", p, err)
		}
	}
	if len(units.started) != 0 {
		t.Fatalf("a unit started for an unknown folder: %v", units.started)
	}
}
