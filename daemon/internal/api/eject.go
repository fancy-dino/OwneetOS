// SPDX-License-Identifier: GPL-3.0-or-later

package api

import (
	"encoding/json"
	"errors"
	"net/http"

	"github.com/fancy-dino/OwneetOS/daemon/internal/eject"
)

// Eject is implemented by *eject.Manager (Settings → Advanced → "Remove a disk safely", open item 44).
type Eject interface {
	Eject(path string) error
}

// handleDiskEject: {"path": a USB disk's folder} → 200 once it can be unplugged; 409 "disks.busy"
// when something still uses it (it stays mounted); 400 "disks.invalid" for any other folder.
func (s *Server) handleDiskEject(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Path string `json:"path"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		WriteError(w, http.StatusBadRequest, "request.invalid", `expected {"path"}`)
		return
	}
	switch err := s.Eject.Eject(req.Path); {
	case err == nil:
		WriteJSON(w, http.StatusOK, map[string]any{})
	case errors.Is(err, eject.ErrBusy):
		WriteError(w, http.StatusConflict, "disks.busy", err.Error())
	case errors.Is(err, eject.ErrInvalid):
		WriteError(w, http.StatusBadRequest, "disks.invalid", err.Error())
	default:
		WriteError(w, http.StatusInternalServerError, "disks.eject_failed", err.Error())
	}
}
