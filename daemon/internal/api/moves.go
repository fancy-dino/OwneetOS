// SPDX-License-Identifier: GPL-3.0-or-later

package api

import (
	"encoding/json"
	"errors"
	"net/http"
	"time"

	"github.com/fancy-dino/OwneetOS/daemon/internal/moves"
)

// Moves is implemented by *moves.Manager (moving games between disks,
// [[step-6.6-moving-games-and-media-between-disks]]).
type Moves interface {
	Status() moves.Status
	Start(req moves.Request) error
	Pause() error
	Resume() error
	Stop() error
	Skip() error
	// Abort ends a copy before a shutdown or a restart, waiting for it (limit at most)
	Abort(limit time.Duration) bool
	// SameNames: the files of a folder "Other" the destination's has already (open item 37)
	SameNames(dir, to string) ([]string, error)
}

// handleMovesSame: {"dir": a disk's folder "Other", "to"} → {"names": [its files' paths that the
// destination's folder "Other" has already]}: the player chooses what becomes of them first.
func (s *Server) handleMovesSame(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Dir string `json:"dir"`
		To  string `json:"to"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		WriteError(w, http.StatusBadRequest, "request.invalid", `expected {"dir", "to"}`)
		return
	}
	names, err := s.Moves.SameNames(req.Dir, req.To)
	if err != nil {
		s.movesReply(w, err)
		return
	}
	WriteJSON(w, http.StatusOK, map[string]any{"names": names})
}

func (s *Server) handleMoves(w http.ResponseWriter, _ *http.Request) {
	WriteJSON(w, http.StatusOK, s.Moves.Status())
}

// handleMovesStart: {"games": [{"dir", "title"}], "to": "internal" or a disk's folder, "remove"};
// 202, then "moves.changed".
func (s *Server) handleMovesStart(w http.ResponseWriter, r *http.Request) {
	var req moves.Request
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		WriteError(w, http.StatusBadRequest, "request.invalid", `expected {"games": [{"dir", "title"}], "to", "remove"}`)
		return
	}
	s.movesReply(w, s.Moves.Start(req))
}

func (s *Server) movesReply(w http.ResponseWriter, err error) {
	switch {
	case err == nil:
		w.WriteHeader(http.StatusAccepted)
	case errors.Is(err, moves.ErrInvalid):
		WriteError(w, http.StatusBadRequest, "moves.invalid", err.Error())
	case errors.Is(err, moves.ErrNoSpace):
		WriteError(w, http.StatusConflict, "moves.no_space", err.Error())
	case errors.Is(err, moves.ErrTaken):
		WriteError(w, http.StatusConflict, "moves.name_taken", err.Error())
	case errors.Is(err, moves.ErrBusy):
		WriteError(w, http.StatusConflict, "moves.busy", err.Error())
	case errors.Is(err, moves.ErrIdle):
		WriteError(w, http.StatusConflict, "moves.idle", err.Error())
	default:
		s.Log.Warn("moving games", "err", err)
		WriteError(w, http.StatusInternalServerError, "moves.failed", err.Error())
	}
}

// handleMovesPause, Resume, Stop, Skip: the copy waits while the player is asked "Stop?", goes on,
// stops (the partial copy is removed), or stops only the current game's copy (the next game goes
// on, approved demo 6.6d).
func (s *Server) handleMovesPause(w http.ResponseWriter, _ *http.Request) {
	s.movesReply(w, s.Moves.Pause())
}
func (s *Server) handleMovesResume(w http.ResponseWriter, _ *http.Request) {
	s.movesReply(w, s.Moves.Resume())
}
func (s *Server) handleMovesStop(w http.ResponseWriter, _ *http.Request) {
	s.movesReply(w, s.Moves.Stop())
}
func (s *Server) handleMovesSkip(w http.ResponseWriter, _ *http.Request) {
	s.movesReply(w, s.Moves.Skip())
}
