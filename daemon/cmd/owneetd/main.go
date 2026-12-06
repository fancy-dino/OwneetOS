// SPDX-License-Identifier: GPL-3.0-or-later

// owneetd is the OwneetOS system daemon. It runs as a systemd user service of the console user
// and serves its API on a Unix socket ([[owneetd-design]]).
package main

import (
	"context"
	"flag"
	"fmt"
	"log/slog"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"syscall"
	"time"

	"github.com/fancy-dino/OwneetOS/daemon/internal/api"
	"github.com/fancy-dino/OwneetOS/daemon/internal/apps"
	"github.com/fancy-dino/OwneetOS/daemon/internal/audio"
	"github.com/fancy-dino/OwneetOS/daemon/internal/bluetooth"
	"github.com/fancy-dino/OwneetOS/daemon/internal/catalog"
	"github.com/fancy-dino/OwneetOS/daemon/internal/clock"
	"github.com/fancy-dino/OwneetOS/daemon/internal/config"
	"github.com/fancy-dino/OwneetOS/daemon/internal/diskprep"
	"github.com/fancy-dino/OwneetOS/daemon/internal/display"
	"github.com/fancy-dino/OwneetOS/daemon/internal/eject"
	"github.com/fancy-dino/OwneetOS/daemon/internal/events"
	"github.com/fancy-dino/OwneetOS/daemon/internal/gamepad"
	"github.com/fancy-dino/OwneetOS/daemon/internal/installer"
	"github.com/fancy-dino/OwneetOS/daemon/internal/installs"
	"github.com/fancy-dino/OwneetOS/daemon/internal/legend"
	"github.com/fancy-dino/OwneetOS/daemon/internal/live"
	"github.com/fancy-dino/OwneetOS/daemon/internal/moves"
	"github.com/fancy-dino/OwneetOS/daemon/internal/network"
	"github.com/fancy-dino/OwneetOS/daemon/internal/player"
	"github.com/fancy-dino/OwneetOS/daemon/internal/pointer"
	"github.com/fancy-dino/OwneetOS/daemon/internal/power"
	"github.com/fancy-dino/OwneetOS/daemon/internal/sdldb"
	"github.com/fancy-dino/OwneetOS/daemon/internal/sysupdate"
	"github.com/fancy-dino/OwneetOS/daemon/internal/update"
	"github.com/fancy-dino/OwneetOS/daemon/internal/version"
	"github.com/fancy-dino/OwneetOS/daemon/internal/vinput"
	"github.com/fancy-dino/OwneetOS/daemon/internal/webapps"
	"github.com/fancy-dino/OwneetOS/daemon/internal/webpad"
	"github.com/fancy-dino/OwneetOS/daemon/internal/windows"
	"github.com/fancy-dino/OwneetOS/daemon/internal/xone"
)

func main() {
	configPath := flag.String("config", config.DefaultPath, "configuration file (optional)")
	showVersion := flag.Bool("version", false, "print the version and exit")
	flag.Parse()
	if *showVersion {
		fmt.Println("owneetd", version.Version)
		return
	}
	if err := run(*configPath); err != nil {
		fmt.Fprintln(os.Stderr, "owneetd:", err)
		os.Exit(1)
	}
}

func run(configPath string) error {
	cfg, err := config.Load(configPath)
	if err != nil {
		return err
	}
	level, _ := cfg.SlogLevel()
	// stderr goes to the journal: journalctl --user -u owneetd
	log := slog.New(slog.NewTextHandler(os.Stderr, &slog.HandlerOptions{Level: level}))

	ln, err := api.Listen(cfg.Socket)
	if err != nil {
		return err
	}
	defer os.Remove(cfg.Socket)

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	broker := events.NewBroker()

	db, dbErr := sdldb.Load(cfg.ControllerDB)
	if dbErr != nil {
		log.Warn("controller database not loaded: generic controllers may lack a Guide button", "err", dbErr)
	}
	bt := &bluetooth.Manager{
		Broker:                    broker,
		Log:                       log,
		AutoPairWithoutController: cfg.BluetoothAutoPairWithoutController,
	}
	runtimeDir := filepath.Dir(cfg.Socket)
	appsMgr := &apps.Manager{
		Broker: broker,
		Log:    log,
		Session: func() (apps.Session, error) {
			return apps.ReadSession(filepath.Join(runtimeDir, "owneet", "session-env"))
		},
		FocusFor: apps.GamescopeFocus(log),
		UnitOf:   apps.UnitOfPID,
	}
	var appsAPI api.Apps
	if units, err := apps.NewSystemd(log); err != nil {
		log.Warn("games and apps cannot be started", "err", err)
	} else {
		defer units.Close()
		appsMgr.Units = units
		appsAPI = appsMgr
		go appsMgr.Run(ctx.Done())
	}

	pads := &gamepad.Manager{Broker: broker, Log: log, DB: db, BluetoothName: bt.Name}
	if appsAPI != nil {
		// The Guide button belongs to the system ([[controller-input-map]]).
		pads.OnGuide = func(_ string, down bool) { appsMgr.Guide(down) }
		appsMgr.SetReleased(pads.WhenReleased)
	}
	bt.Controllers = func() int { return len(pads.List()) }
	go func() {
		if err := pads.Run(ctx); err != nil {
			log.Error("controller tracking stopped", "err", err)
		}
	}()

	// The virtual keyboard and mouse: made as soon as /dev/uinput can be opened (the session may
	// not be active yet when owneetd starts)
	var input api.VirtualInput
	vin, err := vinput.NewRetrying(ctx, cfg.KeyboardLayout, 3*time.Second, log)
	if err != nil {
		log.Warn("virtual keyboard and mouse not available", "err", err)
	} else {
		defer vin.Close()
		input = vin
		select {
		case <-vin.Ready():
		default:
			log.Info("virtual keyboard and mouse: waiting for access to /dev/uinput")
		}
	}

	var btAPI api.Bluetooth
	if backend, err := bluetooth.NewBlueZ(log, bt); err != nil {
		log.Warn("Bluetooth not available", "err", err)
	} else {
		defer backend.Close()
		bt.Backend = backend
		btAPI = bt
		go bt.Run(ctx)
	}

	var netAPI api.Network
	if nm, err := network.NewNM(log, broker); err != nil {
		log.Warn("networking not available", "err", err)
	} else {
		defer nm.Close()
		netAPI = nm
		go nm.Run(ctx)
	}

	sound := &audio.Pulse{Log: log, Broker: broker}
	if appsAPI != nil {
		// a game or a video app behind the home screen goes silent (owner, 2026-11-09)
		sound.SetSilence(appsMgr.SilentNow)
		screen, stop := broker.Subscribe(64)
		defer stop()
		go func() {
			for ev := range screen {
				if ev.Type == "focus.changed" {
					sound.ApplySilence()
				}
			}
		}()
	}
	go sound.Run(ctx)

	var powerAPI api.Power
	if logind, err := power.New(log, broker); err != nil {
		log.Warn("power control not available", "err", err)
	} else {
		defer logind.Close()
		powerAPI = logind
		go logind.Run(ctx)
	}

	// Settings → Display: files shared with owneet-session (it starts gamescope with them)
	configDir, err := os.UserConfigDir()
	if err != nil {
		configDir = filepath.Join(os.Getenv("HOME"), ".config")
	}
	screen := &display.Manager{
		Broker:            broker,
		Log:               log,
		Session:           appsMgr.Session,
		AppsOpen:          func() bool { return len(appsMgr.Status().Apps) > 0 },
		SysDRM:            "/sys/class/drm",
		SysBacklight:      "/sys/class/backlight",
		PNPFile:           "/usr/share/hwdata/pnp.ids",
		Modes:             display.ModeFile{Path: filepath.Join(configDir, "owneet", "gamescope-modes")},
		Prefs:             display.Prefs{Path: filepath.Join(configDir, "owneet", "display.conf")},
		RestartFile:       filepath.Join(runtimeDir, "owneet", "restart"),
		ConfirmTime:       15 * time.Second,
		ScreenConfirmTime: 30 * time.Second,
	}
	if bl, err := display.NewLogindBacklight(); err == nil {
		defer bl.Close()
		screen.Backlight = bl
	}
	if _, err := exec.LookPath("ddcutil"); err == nil {
		screen.DDC = &display.DDC{Command: "ddcutil", Log: log}
	}
	if helper, err := display.NewSystemdHelper(); err == nil {
		defer helper.Close()
		screen.Helper = helper
	}
	go screen.Run(ctx)

	// Testers' updates from a USB stick ([[step-4.2b-updates-from-a-usb-stick]])
	// and the optional apps, installed from the ISO's bundled repository
	// ([[step-5.0.0-optional-web-apps]]): both start root units that polkit allows
	var updateAPI api.Update
	var systemUpdateAPI api.SystemUpdate
	var catalogAPI api.Catalog
	var xoneAPI api.Xone
	var installerAPI api.Installer
	var diskPrepAPI api.DiskPrep
	if starter, err := update.NewSystemdStarter(); err == nil {
		defer starter.Close()
		// The Xbox wireless adapter's firmware, after the player's consent ([[step-6.1-first-boot-flow]])
		adapter := &xone.Manager{Broker: broker, Log: log, Units: starter,
			NeededFile: "/run/owneet/xone-firmware-needed", StateFile: "/run/owneet/xone-firmware.json"}
		go adapter.Run(ctx.Done())
		xoneAPI = adapter
		// Installing OwneetOS from the USB stick ([[step-6.4-installer-ui]])
		installerAPI = &installer.Manager{Broker: broker, Log: log, Units: starter,
			Command: "/usr/lib/owneet/owneet-install", RequestFile: "/run/owneet-install/request",
			StateFile: "/run/owneet/install.json", Live: func() bool { return live.Mode() == live.ModeLive }}
		// A disk prepared for games from Settings → Disks ([[step-6.7-preparing-other-disks]])
		diskPrepAPI = &diskprep.Manager{Broker: broker, Log: log, Units: starter,
			Command: "/usr/lib/owneet/owneet-prepare-disk", RequestFile: "/run/owneet-prepare/request",
			StateFile: "/run/owneet/prepare.json", Live: func() bool { return live.Mode() == live.ModeLive }}
		updateAPI = &update.Manager{Broker: broker, Log: log, Units: starter,
			StateFile: "/run/owneet/update.json", TesterMark: "/etc/owneet/tester"}
		stateDir := os.Getenv("XDG_STATE_HOME")
		if stateDir == "" {
			stateDir = filepath.Join(os.Getenv("HOME"), ".local", "state")
		}
		// The updates of an installed OwneetOS, from Settings → System ([[step-7.1-updates]],
		// [[step-7.1b-going-back-to-any-version]])
		updates := &sysupdate.Manager{Broker: broker, Log: log, Units: starter,
			StateFile: "/run/owneet/system-update.json", ReleasesFile: "/run/owneet/releases.json",
			RollbackFile: "/run/owneet/rollback.json", GotoFile: "/run/owneet/system-goto.json",
			VersionFile:   "/usr/share/owneet/version",
			InstalledMark: "/etc/owneet/installed", SeenFile: filepath.Join(stateDir, "owneetd", "system-update.json")}
		go updates.Run(ctx.Done())
		systemUpdateAPI = updates
		dataDir := os.Getenv("XDG_DATA_HOME")
		if dataDir == "" {
			dataDir = filepath.Join(os.Getenv("HOME"), ".local", "share")
		}
		// the web apps open in the console session ([[step-5.1-brave-in-the-os]])
		var launcher catalog.Launcher
		if appsAPI != nil {
			launcher = appsMgr
		}
		webApps := &catalog.Manager{Broker: broker, Log: log, Units: starter,
			CatalogFile: "/usr/share/owneet/apps.json", StateFile: "/run/owneet/apps.json",
			ChosenFile: filepath.Join(stateDir, "owneetd", "webapps.json"),
			PacmanDB:   "/var/lib/pacman/local",
			Allowed:    func() bool { return live.Allowed(live.MinRAM) },
			FreeMiB:    func() int64 { return catalog.DiskFreeMiB("/") }}
		webApps.Apps, webApps.Session = launcher, appsMgr.Session
		webApps.ProfilesDir = filepath.Join(dataDir, "owneet", "webapps")
		webApps.ExtensionDir = "/usr/share/owneet/extension"
		// Steam, an optional app (5.0.1): not removed while it runs; its folder cleaned after its package
		webApps.SteamRunning = func() bool {
			for _, a := range appsMgr.Status().Apps {
				if a.ID == apps.SteamID {
					return true
				}
			}
			return false
		}
		webApps.SteamCleanup = func(deleteGames bool) error {
			home, _ := os.UserHomeDir() // Steam's folder, as apps.Manager has it
			return apps.RemoveSteamFiles(filepath.Join(home, ".local", "share", "Steam"), filepath.Join(home, ".steam"), deleteGames)
		}
		webApps.RuntimeDir = runtimeDir // the emulation program's pipe for its menu on Guide
		webApps.ConsentFile = filepath.Join(stateDir, "owneetd", "widevine.json")
		catalogAPI = webApps
		if appsAPI != nil {
			appsMgr.SetSilent(webApps.SilentBehindHome)
		}
	}

	// The console's Brave extension and the interface ([[extension-design]])
	hub := &webapps.Hub{Broker: broker, Log: log}
	if appsAPI != nil {
		hub.Screen = appsMgr
	}
	hub.HomePID = func() int {
		sess, err := appsMgr.Session()
		if err != nil {
			return 0
		}
		return sess.HomePID
	}
	go hub.Follow(ctx.Done())

	// Windows games ([[step-4.5-windows-games-proton]]): Proton and its runtime, downloaded once
	// by umu-launcher when the library has a Windows game and the console is online
	home, _ := os.UserHomeDir()
	cacheDir, err := os.UserCacheDir()
	if err != nil {
		cacheDir = filepath.Join(home, ".cache")
	}
	winData := filepath.Join(home, ".local", "share", "owneet", "windows")
	winMgr := &windows.Manager{Broker: broker, Log: log, DataDir: winData}
	if netAPI != nil {
		winMgr.Online = func() bool { return netAPI.Status().State == "connected" }
	}
	if umu, err := exec.LookPath("umu-run"); err == nil {
		u := &windows.Umu{Command: umu, PrefixDir: filepath.Join(winData, "prepare"),
			CacheDir: filepath.Join(cacheDir, "umu"), UmuDir: filepath.Join(home, ".local", "share", "umu")}
		// what Windows games need, then what native games run in ([[umu-fixes-and-runtime]])
		winMgr.Preparer, winMgr.Native = u, u
	} else {
		log.Warn("Windows games not available: umu-run not found")
	}
	go winMgr.Run(ctx)

	// Games installed from their installers ([[step-4.6-installers]]), on the console's disk;
	// Windows installers run in the console's session (its DISPLAY), never shown
	instMgr := &installs.Manager{Broker: broker, Log: log, Home: home,
		StateDir: filepath.Join(home, ".config", "owneet"), WindowsRun: "/usr/lib/owneet/owneet-windows-run",
		WindowsReady: winMgr.Ready,
		Env: func() []string {
			if sess, err := appsMgr.Session(); err == nil {
				return sess.Env
			}
			return nil
		}}
	go instMgr.Run(ctx)

	// The controller as a mouse for an app's window ([[step-4.7-controller-pointer]]): the
	// virtual mouse, the controllers read without a grab, gamescope's X server for what is on
	// screen and the pointer's shape
	var pointerAPI api.Pointer
	if vin != nil && appsAPI != nil {
		pointerAPI = &pointer.Manager{Broker: broker, Log: log, Mouse: vin, Apps: appsMgr,
			Screen: func() (pointer.Screen, error) {
				sess, err := appsMgr.Session()
				if err != nil {
					return nil, err
				}
				return pointer.DialX(sess.Display)
			},
			Pads: pointer.ReadPads(db, log)}
		// a window of a game's install script (a publisher's installer, made for a mouse) gets the
		// pointer by itself (owner, 2026-11-19, [[controller-input-map]])
		pm := pointerAPI.(*pointer.Manager)
		appsMgr.PointerOn = func(app string) error { return pm.OnAnyWindow(app) }
		appsMgr.PointerOff = func(reason string) { pm.Off(reason) }
		pm.Changed = func(st pointer.Status) { appsMgr.PointerChanged(st.On) }
	}

	// The web apps' controller ([[architecture-stack]], open item 60): while a web app is on screen
	// and the pointer is off, owneetd reads the controllers (no grab) and owneet-bridge passes their
	// state to the extension, instead of Brave's Gamepad API
	webpadMgr := &webpad.Manager{Broker: broker, Log: log, Pads: pointer.ReadControls(db, log, webpad.Controls)}
	go webpadMgr.Run(ctx)

	// The time zone, chosen at the first start and in Settings ([[step-6.1-first-boot-flow]])
	var clockAPI api.Clock
	if td, err := clock.NewTimedated(); err != nil {
		log.Warn("the time zone cannot be set", "err", err)
	} else {
		defer td.Close()
		clockAPI = &clock.Manager{Bus: td, Broker: broker, Log: log}
	}

	movesMgr := &moves.Manager{Broker: broker, Log: log, Home: os.Getenv("HOME"), Media: "/run/media/owneet"}
	// Settings → Advanced → "Remove a disk safely" (open item 44): owneet-eject@ units, which polkit lets
	// the console user start; the limit only stops a wait for a unit that never ends (it has its own)
	var ejectAPI api.Eject
	if runner, err := eject.NewSystemdRunner(3 * time.Minute); err == nil {
		defer runner.Close()
		ejectAPI = &eject.Manager{Log: log, Units: runner, StateDir: "/run/owneet-mount"}
	}
	// The Videos and Music pages' player ([[step-5.6-local-videos-and-music]]): mpv with OwneetOS's
	// configuration, one at a time like a game; its saved positions on the console's disk, where
	// the interface reads them
	var playerAPI api.Player
	// The command legend ([[step-5.6a-command-legend]]): View in a web app or the player
	var legendAPI api.Legend
	if appsAPI != nil {
		legends := &legend.Manager{Broker: broker, Log: log, Screen: appsMgr}
		go legends.Run(ctx.Done())
		legendAPI = legends
		stateHome := os.Getenv("XDG_STATE_HOME")
		if stateHome == "" {
			stateHome = filepath.Join(home, ".local", "state")
		}
		mediaPlayer := &player.Manager{Apps: appsMgr, Broker: broker, Log: log, Session: appsMgr.Session,
			ConfigDir: "/usr/share/owneet/player", RuntimeDir: filepath.Join(runtimeDir, "owneet"),
			WatchLaterDir: filepath.Join(stateHome, "owneet", "watch_later"), Legend: legends}
		go mediaPlayer.Run(ctx.Done())
		playerAPI = mediaPlayer
	}

	srv := &api.Server{
		Broker:          broker,
		Log:             log,
		SessionModeFile: filepath.Join(runtimeDir, "owneet", "session-mode"),
		Controllers:     pads,
		Input:           input,
		Bluetooth:       btAPI,
		Network:         netAPI,
		Audio:           sound,
		Power:           powerAPI,
		Apps:            appsAPI,
		Display:         screen,
		Update:          updateAPI,
		SystemUpdate:    systemUpdateAPI,
		Catalog:         catalogAPI,
		WebApps:         hub,
		Windows:         winMgr,
		Installs:        instMgr,
		Pointer:         pointerAPI,
		Clock:           clockAPI,
		Xone:            xoneAPI,
		Installer:       installerAPI,
		DiskPrep:        diskPrepAPI,
		Moves:           movesMgr,
		Eject:           ejectAPI,
		Player:          playerAPI,
		Legend:          legendAPI,
	}
	log.Info("owneetd started", "version", version.Version, "socket", cfg.Socket, "controller_db_entries", db.Len())
	err = srv.Serve(ctx, ln)
	// stopped (the console shuts down): a copy of games ends first, its partial copy removed
	movesMgr.Abort(20 * time.Second)
	log.Info("owneetd stopped")
	return err
}
