// SPDX-License-Identifier: GPL-3.0-or-later

package moves

// The folder "Other" ([[disks]], open item 37, approved demo 5.0.1a): at the top of every disk and
// stick and on the console's own disk, it takes every kind of file and sub-folders; OwneetOS does
// not handle its files by itself (the emulation program reads its system files from the console
// disk's one). A stick's "Other" is copied as a game is (the disk chosen, its original removed or
// not), but into the destination's own "Other", which may hold files already: the copy goes first
// into a hidden folder beside it on the same disk, is checked there, and only then are its files
// put in place, each one replacing a file with the same name or kept beside it with a new name (the
// player's choice). A copy that stops or fails never touches what was there.
//
// A disk's videos folder and music folder are copied the same way, each into the destination's
// folder of the same kind (open item 43, approved demo 6.6f): the three are the "kept folders".

import (
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"

	"github.com/fancy-dino/OwneetOS/daemon/internal/syncdisk"
)

// FolderKinds are the names of the kept folders, in any case. "other": Other, Altro, Autre / Autres,
// Otro, Andere / Sonstiges (owner, 2026-11-27); "videos" and "music": the names the Videos and Music
// pages read (the frontend's Media::folderNames, owner 2026-11-28: Film / Movies, Songs and their
// translations). A new one gets the name the request gives (the console's language), else the
// original's.
var FolderKinds = map[string][]string{
	"other":  {"other", "altro", "autre", "autres", "otro", "andere", "sonstiges"},
	"videos": {"videos", "video", "vidéos", "vídeos", "movies", "film", "films", "filme", "películas"},
	"music":  {"music", "musica", "musik", "musique", "música", "songs", "canzoni", "brani", "chansons", "canciones", "lieder"},
}

// staging is the start of the hidden folder a folder "Other" is copied into before its check.
const staging = ".owneet-other-copy"

// folderKind is the kind of a kept folder's name ("other", "videos", "music"), "" for any other name.
func folderKind(name string) string {
	for kind, names := range FolderKinds {
		for _, n := range names {
			if strings.EqualFold(name, n) {
				return kind
			}
		}
	}
	return ""
}

// isOther: dir is a kept folder (Other, videos, music) at the top of a mounted disk or of the
// console's own disk.
func (m *Manager) isOther(dir string) bool {
	if folderKind(filepath.Base(dir)) == "" {
		return false
	}
	parent := filepath.Dir(dir)
	return parent == filepath.Clean(m.Home) || filepath.Dir(parent) == filepath.Clean(m.Media)
}

// otherFolder is a destination's kept folder of name's kind: the one it has, or a new one named name.
func otherFolder(root, name string) string {
	kind := folderKind(name)
	entries, _ := os.ReadDir(root)
	for _, e := range entries {
		if e.IsDir() && folderKind(e.Name()) == kind {
			return filepath.Join(root, e.Name())
		}
	}
	return filepath.Join(root, name)
}

// newOtherName: the name a new kept folder gets: the request's for its kind (FolderNames; OtherName
// for "Other") when it is one of that kind's names, else the original's.
func newOtherName(req Request, dir string) string {
	kind := folderKind(filepath.Base(dir))
	name := req.FolderNames[kind]
	if name == "" && kind == "other" {
		name = req.OtherName
	}
	if name != "" && folderKind(name) == kind && !strings.ContainsAny(name, `/\`) {
		return name
	}
	return filepath.Base(dir)
}

// SameNames tells which files of a kept folder (dir) the destination's folder of its kind has
// already, by their path in it, sorted: the player chooses what becomes of them before the copy.
func (m *Manager) SameNames(dir, to string) ([]string, error) {
	dir = filepath.Clean(dir)
	if !filepath.IsAbs(dir) || !m.isOther(dir) {
		return nil, ErrInvalid
	}
	if st, err := os.Lstat(dir); err != nil || !st.IsDir() {
		return nil, ErrInvalid
	}
	root, err := m.destination(to)
	if err != nil {
		return nil, err
	}
	dest := otherFolder(root, filepath.Base(dir))
	if dest == dir {
		return nil, ErrInvalid
	}
	names := []string{}
	_ = filepath.WalkDir(dir, func(path string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return nil
		}
		rel, _ := filepath.Rel(dir, path)
		if _, err := os.Lstat(filepath.Join(dest, rel)); err == nil {
			names = append(names, rel)
		}
		return nil
	})
	sort.Strings(names)
	return names, nil
}

// freeFile is a name not taken beside path: "name (2).ext", "name (3).ext"...
func freeFile(path string) string {
	if _, err := os.Lstat(path); err != nil {
		return path
	}
	dir, base := filepath.Split(path)
	ext := filepath.Ext(base)
	if ext == base { // ".hidden": no extension
		ext = ""
	}
	stem := strings.TrimSuffix(base, ext)
	for n := 2; ; n++ {
		p := filepath.Join(dir, fmt.Sprintf("%s (%d)%s", stem, n, ext))
		if _, err := os.Lstat(p); err != nil {
			return p
		}
	}
}

// mergeOther puts the checked copy's files into the folder "Other" (dest), on the same disk: a file
// with the same name is replaced, or kept with the copy beside it under a new name.
func mergeOther(staged, dest string, replace bool) error {
	return filepath.WalkDir(staged, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		rel, _ := filepath.Rel(staged, path)
		out := filepath.Join(dest, rel)
		if d.IsDir() {
			info, err := d.Info()
			if err != nil {
				return err
			}
			if st, err := os.Lstat(out); err == nil && !st.IsDir() {
				// a file where a folder goes: the folder beside it under a new name
				out = freeFile(out)
			}
			return os.MkdirAll(out, info.Mode().Perm()|0o700)
		}
		if st, err := os.Lstat(out); err == nil {
			if !replace || st.IsDir() {
				out = freeFile(out)
			}
		}
		return os.Rename(path, out)
	})
}

// clearStaging removes what a copy of a folder "Other" left on a disk when the console stopped in
// the middle of it (only owneetd makes those folders, one copy at a time).
func clearStaging(root string) {
	entries, _ := os.ReadDir(root)
	for _, e := range entries {
		if e.IsDir() && strings.HasPrefix(e.Name(), staging) {
			os.RemoveAll(filepath.Join(root, e.Name()))
		}
	}
}

// runOther copies a folder "Other" (g) into the destination's, then removes its original when
// asked: false when the whole move stops (the player, or the console shutting down).
func (m *Manager) runOther(req Request, g Game, remove bool, root string) bool {
	dest := otherFolder(root, newOtherName(req, g.Dir))
	clearStaging(root)
	tmp := freeName(filepath.Join(root, staging))
	err := m.copyTree(g.Dir, tmp)
	if errors.Is(err, errStopped) {
		os.RemoveAll(tmp)
		m.Log.Info("move stopped by the player: the partial copy removed", "item", g.Title)
		m.set(func(s *Status) { s.State = "cancelled" }, true)
		return false
	}
	if errors.Is(err, errSkipped) {
		os.RemoveAll(tmp)
		m.Log.Info("this copy stopped by the player: the partial copy removed, the next one goes on", "item", g.Title)
		m.set(func(s *Status) { s.Skipped = append(s.Skipped, g.Title) }, true)
		return true
	}
	if err == nil {
		m.set(func(s *Status) { s.State, s.Percent = "check", 0 }, true)
		progress := m.percent(2 * size(g.Dir))
		err = same(g.Dir, tmp, func(n int64) error {
			progress(n)
			if m.isAborting() {
				return errStopped
			}
			return nil
		})
		if errors.Is(err, errStopped) {
			os.RemoveAll(tmp)
			m.Log.Info("the check stopped, the console shuts down: the copy removed, the original untouched", "item", g.Title)
			m.set(func(s *Status) { s.State = "cancelled" }, true)
			return false
		}
	}
	if err == nil {
		err = mergeOther(tmp, dest, req.Replace)
	}
	os.RemoveAll(tmp)
	if err != nil {
		m.Log.Warn("copy did not work: removed, the original untouched", "item", g.Title, "err", err)
		m.set(func(s *Status) { s.Failed = append(s.Failed, g.Title) }, true)
		return true
	}
	if remove {
		m.set(func(s *Status) { s.State, s.Percent = "remove", 0 }, true)
		if err := removeTree(g.Dir, m.percent(entries(g.Dir))); err != nil {
			m.Log.Warn("the original could not be removed", "item", g.Title, "err", err)
		}
		_ = syncdisk.Dir(filepath.Dir(g.Dir))
	}
	m.Log.Info("kept folder copied", "to", dest, "replace", req.Replace, "removed", remove)
	m.set(func(s *Status) { s.Moved = append(s.Moved, dest) }, true)
	return true
}
