// SPDX-License-Identifier: GPL-3.0-or-later

package moves

import (
	"errors"
	"os"
	"path/filepath"
	"reflect"
	"testing"
)

// setupOther: the USB disk has a folder "Altro" (two files, one in a sub-folder); the console's disk
// has its own "Other" with a file of the same name as one of them, and one more.
func setupOther(t *testing.T) (*Manager, string) {
	t.Helper()
	m, _, media := setup(t)
	stick := filepath.Join(media, "USB", "Altro")
	os.MkdirAll(filepath.Join(stick, "sub"), 0o755)
	os.WriteFile(filepath.Join(stick, "firmware.bin"), []byte("new"), 0o644)
	os.WriteFile(filepath.Join(stick, "sub", "boot.rom"), make([]byte, 2<<20), 0o644)
	there := filepath.Join(m.Home, "Other")
	os.MkdirAll(there, 0o755)
	os.WriteFile(filepath.Join(there, "firmware.bin"), []byte("old"), 0o644)
	os.WriteFile(filepath.Join(there, "notes.txt"), []byte("mine"), 0o644)
	return m, stick
}

func read(t *testing.T, path string) string {
	t.Helper()
	b, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("%s: %v", path, err)
	}
	return string(b)
}

func noStaging(t *testing.T, root string) {
	t.Helper()
	entries, _ := os.ReadDir(root)
	for _, e := range entries {
		if len(e.Name()) >= len(staging) && e.Name()[:len(staging)] == staging {
			t.Errorf("a staging folder is left: %s", e.Name())
		}
	}
}

func TestOtherSameNames(t *testing.T) {
	m, stick := setupOther(t)
	names, err := m.SameNames(stick, Internal)
	if err != nil || !reflect.DeepEqual(names, []string{"firmware.bin"}) {
		t.Fatalf("same names: %v %v", names, err)
	}
	// a disk without a folder "Other": none
	if names, err := m.SameNames(stick, filepath.Join(m.Media, "HDD")); err != nil || len(names) != 0 {
		t.Fatalf("on an empty disk: %v %v", names, err)
	}
	// not a folder "Other" at the top of a disk
	if _, err := m.SameNames(filepath.Join(stick, "sub"), Internal); !errors.Is(err, ErrInvalid) {
		t.Fatalf("a sub-folder: %v", err)
	}
}

func TestOtherKeepsBothByDefault(t *testing.T) {
	m, stick := setupOther(t)
	if err := m.Start(Request{Games: []Game{{Dir: stick, Title: "Altro"}}, To: Internal, OtherName: "Sonstiges"}); err != nil {
		t.Fatal(err)
	}
	st := finish(t, m)
	there := filepath.Join(m.Home, "Other")
	if len(st.Moved) != 1 || st.Moved[0] != there || len(st.Failed) != 0 {
		t.Fatalf("status %+v", st)
	}
	if read(t, filepath.Join(there, "firmware.bin")) != "old" || read(t, filepath.Join(there, "firmware (2).bin")) != "new" {
		t.Error("the file with the same name was not kept beside the old one")
	}
	if read(t, filepath.Join(there, "notes.txt")) != "mine" {
		t.Error("a file that was there changed")
	}
	if _, err := os.Stat(filepath.Join(there, "sub", "boot.rom")); err != nil {
		t.Error("the sub-folder's file is missing")
	}
	if read(t, filepath.Join(stick, "firmware.bin")) != "new" {
		t.Error("the original was touched")
	}
	noStaging(t, m.Home)
}

func TestOtherReplacesAndRemovesTheOriginal(t *testing.T) {
	m, stick := setupOther(t)
	if err := m.Start(Request{Games: []Game{{Dir: stick, Title: "Altro", Remove: true}}, To: Internal, Replace: true}); err != nil {
		t.Fatal(err)
	}
	finish(t, m)
	there := filepath.Join(m.Home, "Other")
	if read(t, filepath.Join(there, "firmware.bin")) != "new" {
		t.Error("the file with the same name was not replaced")
	}
	if _, err := os.Stat(filepath.Join(there, "firmware (2).bin")); !os.IsNotExist(err) {
		t.Error("a second copy was made while replacing")
	}
	if _, err := os.Stat(stick); !os.IsNotExist(err) {
		t.Error("the original is still there")
	}
	noStaging(t, m.Home)
}

func TestOtherNewFolderInTheConsolesLanguage(t *testing.T) {
	m, stick := setupOther(t)
	hdd := filepath.Join(m.Media, "HDD")
	if err := m.Start(Request{Games: []Game{{Dir: stick, Title: "Sonstiges"}}, To: hdd, OtherName: "Sonstiges"}); err != nil {
		t.Fatal(err)
	}
	finish(t, m)
	if read(t, filepath.Join(hdd, "Sonstiges", "firmware.bin")) != "new" {
		t.Error("the new folder is not named in the console's language")
	}
	// a name that is not one of a folder "Other": the original's
	m2, stick2 := setupOther(t)
	hdd2 := filepath.Join(m2.Media, "HDD")
	if err := m2.Start(Request{Games: []Game{{Dir: stick2, Title: "Altro"}}, To: hdd2, OtherName: "../x"}); err != nil {
		t.Fatal(err)
	}
	finish(t, m2)
	if _, err := os.Stat(filepath.Join(hdd2, "Altro", "firmware.bin")); err != nil {
		t.Error("the new folder did not take the original's name")
	}
}

func TestOtherStopLeavesTheFolderAsItWas(t *testing.T) {
	m, stick := setupOther(t)
	if err := m.Start(Request{Games: []Game{{Dir: stick, Title: "Altro"}}, To: Internal, Replace: true}); err != nil {
		t.Fatal(err)
	}
	if err := m.Pause(); err != nil && !errors.Is(err, ErrIdle) {
		t.Fatal(err)
	}
	there := filepath.Join(m.Home, "Other")
	if m.Status().State == "copy" {
		if err := m.Stop(); err != nil {
			t.Fatal(err)
		}
		if st := finish(t, m); st.State != "cancelled" {
			t.Fatalf("status %+v", st)
		}
		if read(t, filepath.Join(there, "firmware.bin")) != "old" {
			t.Error("a stopped copy replaced a file")
		}
		if _, err := os.Stat(filepath.Join(there, "sub")); !os.IsNotExist(err) {
			t.Error("a stopped copy left files")
		}
	}
	noStaging(t, m.Home)
	if read(t, filepath.Join(stick, "firmware.bin")) != "new" {
		t.Error("the original was touched")
	}
}

func TestOtherRefusesItself(t *testing.T) {
	m, _ := setupOther(t)
	there := filepath.Join(m.Home, "Other")
	if err := m.Start(Request{Games: []Game{{Dir: there, Title: "Other"}}, To: Internal}); !errors.Is(err, ErrInvalid) {
		t.Fatalf("copied onto itself: %v", err)
	}
	// a folder named "Other" inside a games folder is a game, not the disk's folder "Other"
	if m.isOther(filepath.Join(m.Media, "USB", "Giochi", "Other")) {
		t.Error("a game named Other taken for the folder")
	}
}

func TestFreeFile(t *testing.T) {
	dir := t.TempDir()
	os.WriteFile(filepath.Join(dir, "a.bin"), nil, 0o644)
	os.WriteFile(filepath.Join(dir, "a (2).bin"), nil, 0o644)
	os.WriteFile(filepath.Join(dir, ".hidden"), nil, 0o644)
	for in, want := range map[string]string{"a.bin": "a (3).bin", ".hidden": ".hidden (2)", "b.bin": "b.bin"} {
		if got := filepath.Base(freeFile(filepath.Join(dir, in))); got != want {
			t.Errorf("%s: %s, want %s", in, got, want)
		}
	}
}
