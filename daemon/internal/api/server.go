// SPDX-License-Identifier: GPL-3.0-or-later

// Package api serves the owneetd HTTP + JSON API on a Unix socket ([[owneetd-design]]).
package api

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"net/http"
	"os"
	"strings"
	"time"

	"github.com/fancy-dino/OwneetOS/daemon/internal/events"
	"github.com/fancy-dino/OwneetOS/daemon/internal/gamepad"
	"github.com/fancy-dino/OwneetOS/daemon/internal/live"
	"github.com/fancy-dino/OwneetOS/daemon/internal/power"
	"github.com/fancy-dino/OwneetOS/daemon/internal/version"
)

// Server is the API server.
type Server struct {
	Broker *events.Broker
	Log    *slog.Logger
	// OSRelease is read for the OwneetOS version (default /etc/os-release).
	OSRelease string
	// SessionModeFile holds "gamescope" or "cage", written by owneet-session.
	SessionModeFile string
	// Heartbeat is the interval of keep-alive comments on the event stream.
	Heartbeat time.Duration
	// Controllers lists the connected game controllers (nil: none).
	Controllers interface{ List() []gamepad.Controller }
	// Input is the virtual keyboard and mouse (nil when /dev/uinput is not available).
	Input VirtualInput
	// Bluetooth manages adapters, devices and gamepad auto-pairing (nil without a system bus).
	Bluetooth Bluetooth
	// Network is NetworkManager: status, Wi-Fi (nil without a system bus).
	Network Network
	// Audio is PipeWire (through its PulseAudio protocol).
	Audio Audio
	// Power is systemd-logind: shut down, restart, suspend (nil without a system bus).
	Power Power
	// Apps starts and closes games and apps in the console session (nil without the user's systemd).
	Apps Apps
	// Display is Settings → Display: screens, modes, brightness, keyboard layout (nil: not available).
	Display Display
	// Update is the testers' update from a USB stick (nil without a system bus).
	Update Update
	// SystemUpdate is the updates of an installed OwneetOS (nil without a system bus).
	SystemUpdate SystemUpdate
	// Catalog installs and removes the optional apps (nil without a system bus).
	Catalog Catalog
	// WebApps connects the console's Brave extension with the interface (nil: not available).
	WebApps WebApps
	// Windows makes Windows games ready (nil: not available).
	Windows Windows
	// Installs installs games from their installers (nil: not available).
	Installs Installs
	// Pointer makes the controller a mouse for an app's window (nil: not available).
	Pointer Pointer
	// Clock reads and sets the time zone (nil without a system bus).
	Clock Clock
	// Xone installs the Xbox wireless adapter's firmware (nil without a system bus).
	Xone Xone
	// Installer installs OwneetOS from the USB stick (nil without a system bus).
	Installer Installer
	// DiskPrep prepares a disk for games from Settings → Disks (nil without a system bus).
	DiskPrep DiskPrep
	// Moves copies and moves games between disks.
	Moves Moves
	// Eject unmounts a USB disk before it is unplugged (nil without a system bus).
	Eject Eject
	// Player plays the Videos and Music pages' files (nil: not available).
	Player Player
	// Legend is the command legend's state (nil: not available).
	Legend Legend

	started time.Time
}

// Handler returns the HTTP handler with every v1 route.
func (s *Server) Handler() http.Handler {
	if s.started.IsZero() {
		s.started = time.Now()
	}
	mux := http.NewServeMux()
	mux.HandleFunc("GET /v1/status", s.handleStatus)
	mux.HandleFunc("GET /v1/events", s.handleEvents)
	mux.HandleFunc("GET /v1/controllers", s.handleControllers)
	mux.HandleFunc("POST /v1/input/text", s.handleInputText)
	mux.HandleFunc("POST /v1/input/key", s.handleInputKey)
	mux.HandleFunc("POST /v1/input/pointer", s.handleInputPointer)
	mux.HandleFunc("POST /v1/input/click", s.handleInputClick)
	mux.HandleFunc("GET /v1/input/layout", s.handleGetLayout)
	mux.HandleFunc("PUT /v1/input/layout", s.handlePutLayout)
	mux.HandleFunc("GET /v1/bluetooth", s.handleBluetooth)
	mux.HandleFunc("POST /v1/bluetooth/auto-pair", s.handleBluetoothAutoPair)
	mux.HandleFunc("POST /v1/bluetooth/devices/{address}/connect", s.handleBluetoothDevice(Bluetooth.Connect))
	mux.HandleFunc("POST /v1/bluetooth/devices/{address}/disconnect", s.handleBluetoothDevice(Bluetooth.Disconnect))
	mux.HandleFunc("DELETE /v1/bluetooth/devices/{address}", s.handleBluetoothDevice(Bluetooth.Forget))
	mux.HandleFunc("GET /v1/network", s.handleNetwork)
	mux.HandleFunc("GET /v1/network/wifi", s.handleWifiNetworks)
	mux.HandleFunc("POST /v1/network/wifi/scan", s.handleWifiScan)
	mux.HandleFunc("POST /v1/network/wifi/connect", s.handleWifiConnect)
	mux.HandleFunc("POST /v1/network/wifi/disconnect", s.handleWifiDisconnect)
	mux.HandleFunc("DELETE /v1/network/wifi/{ssid}", s.handleWifiForget)
	mux.HandleFunc("PUT /v1/network/wifi/enabled", s.handleWifiEnabled)
	mux.HandleFunc("GET /v1/audio", s.handleAudio)
	mux.HandleFunc("PUT /v1/audio/volume", s.handleAudioVolume)
	mux.HandleFunc("PUT /v1/audio/mute", s.handleAudioMute)
	mux.HandleFunc("PUT /v1/audio/output", s.handleAudioOutput)
	mux.HandleFunc("GET /v1/power", s.handlePower)
	mux.HandleFunc("POST /v1/power/shutdown", s.handlePowerAction(power.Shutdown))
	mux.HandleFunc("POST /v1/power/restart", s.handlePowerAction(power.Restart))
	mux.HandleFunc("POST /v1/power/suspend", s.handlePowerAction(power.Suspend))
	mux.HandleFunc("GET /v1/display", s.handleDisplay)
	mux.HandleFunc("PUT /v1/display/screen", s.handleDisplayScreen)
	mux.HandleFunc("PUT /v1/display/mode", s.handleDisplayMode)
	mux.HandleFunc("PUT /v1/display/brightness", s.handleDisplayBrightness)
	mux.HandleFunc("POST /v1/display/confirm", s.handleDisplayAction(Display.Confirm))
	mux.HandleFunc("POST /v1/display/revert", s.handleDisplayAction(Display.Revert))
	mux.HandleFunc("GET /v1/apps", s.handleApps)
	mux.HandleFunc("POST /v1/apps/launch", s.handleAppLaunch)
	mux.HandleFunc("GET /v1/apps/catalog", s.handleCatalog)
	mux.HandleFunc("POST /v1/apps/catalog/{id}/install", s.handleCatalogAction(func(c Catalog, id string, _ *http.Request) error { return c.Install(id) }))
	mux.HandleFunc("POST /v1/apps/catalog/{id}/remove", s.handleCatalogAction(removeApp))
	mux.HandleFunc("POST /v1/apps/catalog/{id}/open", s.handleCatalogOpen)
	mux.HandleFunc("GET /v1/webapps/widevine", s.handleWidevine)
	mux.HandleFunc("POST /v1/webapps/widevine/accept", s.handleWidevineAccept)
	mux.HandleFunc("POST /v1/webapps/widevine/terms", s.handleWidevineTerms)
	mux.HandleFunc("GET /v1/webapps/look", s.handleWebAppsLook)
	mux.HandleFunc("GET /v1/webapps/keyboard", s.handleWebAppsKeyboardState)
	mux.HandleFunc("POST /v1/webapps/keyboard", s.handleWebAppsKeyboard)
	mux.HandleFunc("POST /v1/webapps/keyboard/shown", s.handleWebAppsKeyboardShown)
	mux.HandleFunc("POST /v1/webapps/text", s.handleWebAppsText)
	mux.HandleFunc("POST /v1/webapps/ask-close", s.handleWebAppsAskClose)
	mux.HandleFunc("POST /v1/apps/{id}/close", s.handleAppAction(Apps.Close))
	mux.HandleFunc("POST /v1/apps/{id}/kill", s.handleAppAction(Apps.Kill))
	mux.HandleFunc("POST /v1/apps/{id}/focus", s.handleAppAction(func(a Apps, id string) error {
		err := a.FocusApp(id)
		if err == nil && s.Log != nil {
			s.Log.Info("back to the app, asked by the interface", "id", id) // e.g. Resume (Guide logs its own)
		}
		return err
	}))
	mux.HandleFunc("GET /v1/update", s.handleUpdate)
	mux.HandleFunc("POST /v1/update/check", s.handleUpdateAction(Update.Check))
	mux.HandleFunc("POST /v1/update/apply", s.handleUpdateAction(Update.Apply))
	mux.HandleFunc("GET /v1/system-update", s.handleSystemUpdate)
	mux.HandleFunc("POST /v1/system-update/check", s.handleSystemUpdateAction(SystemUpdate.Check))
	mux.HandleFunc("POST /v1/system-update/install", s.handleSystemUpdateAction(SystemUpdate.Install))
	mux.HandleFunc("POST /v1/system-update/go-back", s.handleSystemUpdateAction(SystemUpdate.GoBack))
	mux.HandleFunc("POST /v1/system-update/size", s.handleSystemUpdateVersion(SystemUpdate.Size))
	mux.HandleFunc("POST /v1/system-update/go-to", s.handleSystemUpdateVersion(SystemUpdate.GoTo))
	mux.HandleFunc("POST /v1/system-update/notice-seen", s.handleSystemUpdateNoticeSeen)
	mux.HandleFunc("GET /v1/time", s.handleTime)
	mux.HandleFunc("PUT /v1/time/zone", s.handleTimeZone)
	mux.HandleFunc("GET /v1/time/zones", s.handleTimeZones)
	mux.HandleFunc("PUT /v1/time/now", s.handleTimeNow)
	mux.HandleFunc("GET /v1/xone", s.handleXone)
	mux.HandleFunc("POST /v1/xone/install", s.handleXoneInstall)
	if s.Moves != nil {
		mux.HandleFunc("GET /v1/moves", s.handleMoves)
		mux.HandleFunc("POST /v1/moves", s.handleMovesStart)
		mux.HandleFunc("POST /v1/moves/pause", s.handleMovesPause)
		mux.HandleFunc("POST /v1/moves/resume", s.handleMovesResume)
		mux.HandleFunc("POST /v1/moves/stop", s.handleMovesStop)
		mux.HandleFunc("POST /v1/moves/skip", s.handleMovesSkip)
		mux.HandleFunc("POST /v1/moves/same", s.handleMovesSame)
	}
	mux.HandleFunc("GET /v1/installer", s.handleInstaller)
	mux.HandleFunc("GET /v1/installer/disks", s.handleInstallerDisks)
	mux.HandleFunc("POST /v1/installer/start", s.handleInstallerStart)
	mux.HandleFunc("GET /v1/disks", s.handleDisks)
	mux.HandleFunc("GET /v1/disks/prepare", s.handleDiskPrepStatus)
	mux.HandleFunc("POST /v1/disks/prepare", s.handleDiskPrep)
	if s.Eject != nil {
		mux.HandleFunc("POST /v1/disks/eject", s.handleDiskEject)
	}
	mux.HandleFunc("GET /v1/windows", s.handleWindows)
	mux.HandleFunc("POST /v1/windows/needed", s.handleWindowsNeeded)
	mux.HandleFunc("GET /v1/installs", s.handleInstalls)
	mux.HandleFunc("POST /v1/installs", s.handleInstall)
	mux.HandleFunc("POST /v1/installs/inspect", s.handleInstallInspect)
	mux.HandleFunc("POST /v1/installs/stop", s.handleInstallStop)
	mux.HandleFunc("POST /v1/installs/uninstall", s.handleUninstall)
	mux.HandleFunc("POST /v1/installs/delete", s.handleDelete)
	mux.HandleFunc("POST /v1/installs/delete-installer", s.handleDeleteInstaller)
	mux.HandleFunc("GET /v1/pointer", s.handlePointer)
	mux.HandleFunc("POST /v1/pointer", s.handlePointerSet)
	mux.HandleFunc("GET /v1/steam", s.handleSteamStatus)
	mux.HandleFunc("POST /v1/steam", s.handleSteam)
	mux.HandleFunc("GET /v1/player", s.handlePlayer)
	mux.HandleFunc("POST /v1/player", s.handlePlayerOpen)
	mux.HandleFunc("GET /v1/legend", s.handleLegend)
	mux.HandleFunc("POST /v1/legend", s.handleLegendAction)
	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		WriteError(w, http.StatusNotFound, "not_found", "no such endpoint: "+r.Method+" "+r.URL.Path)
	})
	return mux
}

// Listen creates the Unix socket at path, readable and writable only by the current user.
// A stale socket left by a previous run is replaced; a socket still in use is an error.
func Listen(path string) (net.Listener, error) {
	if _, err := os.Stat(path); err == nil {
		if conn, err := net.DialTimeout("unix", path, time.Second); err == nil {
			conn.Close()
			return nil, fmt.Errorf("%s is in use: is owneetd already running?", path)
		}
		if err := os.Remove(path); err != nil {
			return nil, err
		}
	}
	ln, err := net.Listen("unix", path)
	if err != nil {
		return nil, err
	}
	if err := os.Chmod(path, 0o600); err != nil {
		ln.Close()
		return nil, err
	}
	return ln, nil
}

// Serve runs the API on ln until ctx is cancelled, then shuts down gracefully.
func (s *Server) Serve(ctx context.Context, ln net.Listener) error {
	srv := &http.Server{
		Handler:           s.Handler(),
		ReadHeaderTimeout: 5 * time.Second,
		// Request contexts end with ctx, so open event streams close on shutdown.
		BaseContext: func(net.Listener) context.Context { return ctx },
	}
	errc := make(chan error, 1)
	go func() { errc <- srv.Serve(ln) }()
	select {
	case err := <-errc:
		return err
	case <-ctx.Done():
		shutdownCtx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		if err := srv.Shutdown(shutdownCtx); err != nil {
			return err
		}
		if err := <-errc; !errors.Is(err, http.ErrServerClosed) {
			return err
		}
		return nil
	}
}

// Status is the body of GET /v1/status.
type Status struct {
	DaemonVersion   string `json:"daemon_version"`
	OwneetOSVersion string `json:"owneetos_version"`
	SessionMode     string `json:"session_mode"`
	Mode            string `json:"mode"` // live (from the USB stick), tester or installed (live.Mode)
	UptimeSeconds   int64  `json:"uptime_seconds"`
}

func (s *Server) handleStatus(w http.ResponseWriter, _ *http.Request) {
	WriteJSON(w, http.StatusOK, Status{
		DaemonVersion:   version.Version,
		OwneetOSVersion: osReleaseValue(s.OSRelease, "IMAGE_VERSION"),
		SessionMode:     readTrimmed(s.SessionModeFile),
		Mode:            live.Mode(),
		UptimeSeconds:   int64(time.Since(s.started).Seconds()),
	})
}

func (s *Server) handleControllers(w http.ResponseWriter, _ *http.Request) {
	list := []gamepad.Controller{}
	if s.Controllers != nil {
		list = s.Controllers.List()
	}
	WriteJSON(w, http.StatusOK, map[string]any{"controllers": list})
}

// handleEvents streams events as Server-Sent Events until the client or the daemon goes away.
func (s *Server) handleEvents(w http.ResponseWriter, r *http.Request) {
	flusher, ok := w.(http.Flusher)
	if !ok {
		WriteError(w, http.StatusInternalServerError, "internal", "streaming not supported")
		return
	}
	ch, cancel := s.Broker.Subscribe(64)
	defer cancel()

	w.Header().Set("Content-Type", "text/event-stream")
	w.Header().Set("Cache-Control", "no-cache")
	w.WriteHeader(http.StatusOK)
	fmt.Fprint(w, ": connected\n\n")
	flusher.Flush()

	heartbeat := s.Heartbeat
	if heartbeat <= 0 {
		heartbeat = 15 * time.Second
	}
	tick := time.NewTicker(heartbeat)
	defer tick.Stop()
	for {
		select {
		case <-r.Context().Done():
			return
		case <-tick.C:
			fmt.Fprint(w, ": keep-alive\n\n")
			flusher.Flush()
		case ev, open := <-ch:
			if !open {
				return
			}
			data, err := json.Marshal(ev)
			if err != nil {
				s.Log.Error("cannot encode event", "type", ev.Type, "err", err)
				continue
			}
			fmt.Fprintf(w, "event: %s\ndata: %s\n\n", ev.Type, data)
			flusher.Flush()
		}
	}
}

// WriteJSON writes v as JSON with the given status.
func WriteJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}

// ErrorBody is the JSON shape of every error. Code is stable and is what the UI translates;
// Message is English, for logs.
type ErrorBody struct {
	Error struct {
		Code    string `json:"code"`
		Message string `json:"message"`
	} `json:"error"`
}

// WriteError writes an error response.
func WriteError(w http.ResponseWriter, status int, code, message string) {
	var body ErrorBody
	body.Error.Code = code
	body.Error.Message = message
	WriteJSON(w, status, body)
}

func readTrimmed(path string) string {
	if path == "" {
		return ""
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return ""
	}
	return strings.TrimSpace(string(data))
}

// osReleaseValue returns KEY from an os-release file ("" if missing).
func osReleaseValue(path, key string) string {
	if path == "" {
		path = "/etc/os-release"
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return ""
	}
	for _, line := range strings.Split(string(data), "\n") {
		k, v, ok := strings.Cut(line, "=")
		if ok && k == key {
			return strings.Trim(v, `"'`)
		}
	}
	return ""
}
