// SPDX-License-Identifier: GPL-3.0-or-later
// The OwneetOS theme: the shell around the sections (top bar, sections on LB / RB, prompt bar,
// windows). Foundations: [[step-3.3-theme-foundations]] (design/demos/3.3-theme-foundations.html);
// home: [[step-3.6-home-screen]] (design/demos/3.6-home.html). Library (3.7) and Settings (3.9) are
// temporary pages for now.
import QtQuick 2.15
import QtQuick.Window 2.15
import "foundation"
import "foundation/apps.js" as Apps

FocusScope {
    id: root
    focus: true

    // ---- Preferences, saved in the theme's memory (moved to Settings in [[step-3.9-settings]])
    Binding { target: Theme; property: "width"; value: root.width }
    Binding { target: Theme; property: "height"; value: root.height }
    // The display area: the frontend's main.qml draws the theme inside it (3y)
    readonly property real displayAreaX: Theme.areaX
    readonly property real displayAreaY: Theme.areaY
    readonly property real screenWidth: Window.width        // the whole screen (an Item reads it)
    readonly property real screenHeight: Window.height
    Binding { target: Theme; property: "bleed"; value: Math.ceil(Math.max(Theme.areaX * root.screenWidth, Theme.areaY * root.screenHeight)) + 2 }
    readonly property var prefs: [
        ["palette", "paletteKey"], ["textScale", "textScale"], ["glyphs", "glyphSetting"],
        ["reduceMotion", "reduceMotion"], ["displayAreaX", "areaX"], ["displayAreaY", "areaY"], ["uiSounds", "uiSounds"],
        ["uiSoundsVolume", "uiSoundsVolume"], ["keyboard", "keyboardSetting"]
    ]
    property string librarySort: "recent"
    onLibrarySortChanged: save("librarySort", librarySort)
    // The Apps section's sort (5.7c, approved demo design/demos/5.7c-apps-disks-sort.html): fixed, name, used
    property string appsSort: "fixed"
    onAppsSortChanged: save("appsSort", appsSort)
    // Videos (5.6): the next video of the folder starts by itself (on for a new console)
    property bool mediaAutoplay: true
    onMediaAutoplayChanged: save("mediaAutoplay", mediaAutoplay)
    // Videos (5.6): the preferred audio and subtitle language, the last chosen in the player (X,
    // Menu; subtitles also "off"; "" until a choice), for every video ([[local-media]])
    property string mediaAudioLanguage: ""
    onMediaAudioLanguageChanged: save("mediaAudioLanguage", mediaAudioLanguage)
    property string mediaSubtitles: ""
    onMediaSubtitlesChanged: save("mediaSubtitles", mediaSubtitles)
    // The apps (5.7): how many times each was opened from the console ({ key: count }; the home
    // shows the five most used from the seventh installed app, foundation/apps.js)
    property var appUses: ({})
    onAppUsesChanged: save("appUses", JSON.stringify(appUses))
    property bool loaded: false
    Component.onCompleted: {
        prefs.forEach(p => { if (api.memory.has(p[0])) Theme[p[1]] = api.memory.get(p[0]); });
        if (api.memory.has("librarySort")) librarySort = api.memory.get("librarySort");
        if (api.memory.has("appsSort") && Apps.SORTS.indexOf(String(api.memory.get("appsSort"))) >= 0)
            appsSort = String(api.memory.get("appsSort"));
        if (api.memory.has("mediaAutoplay")) mediaAutoplay = api.memory.get("mediaAutoplay") === true;
        if (api.memory.has("mediaAudioLanguage")) mediaAudioLanguage = String(api.memory.get("mediaAudioLanguage"));
        if (api.memory.has("mediaSubtitles")) mediaSubtitles = String(api.memory.get("mediaSubtitles"));
        if (api.memory.has("appUses")) {
            try { appUses = JSON.parse(String(api.memory.get("appUses"))) || {}; } catch (e) { appUses = {}; }
        }
        loaded = true;
        // The interface restarts when the console moves to another screen (and when it comes
        // back): it opens again on Settings → Display, where the move was asked
        // (kept for two minutes: going back to the previous screen restarts it once more)
        if (api.memory.has("rescanReturn")) {            // after reading the games again (4.2)
            const r = String(api.memory.get("rescanReturn")).split("|");
            api.memory.unset("rescanReturn");
            if (Date.now() - Number(r[0]) < 60000 && sections.indexOf(r[1]) >= 0) {
                section = r[1];
                library.startOnAddGames = r[2] === "add";
            }
        }
        if (api.memory.has("displayReturn")) {
            if (Date.now() - api.memory.get("displayReturn") < 120000) {
                settings.section = "display";
                section = "settings";
            } else {
                api.memory.unset("displayReturn");
            }
        }
        updatePad();
        findCoverPictures();
        // once per boot, not when the interface restarts: the start-up animation with its sound
        if (systemInfo.firstStartThisBoot()) {
            intro.show();
            introHold.start();
        }
        // The first start (6.1): until "Ready" on an installed console; from the USB stick at
        // every start, since nothing there is kept at power-off
        if (!api.memory.has("firstStartDone"))
            firstStart.start();
        refreshGames();
        refreshDaemon();          // owneetd may have connected before the theme was loaded
        knownVolumes = volumeKeys();
        diskNotices();            // a disk plugged in or out made the games be read again (4.3)
    }
    function save(key, value) {
        if (loaded && api.memory.get(key) !== value)
            api.memory.set(key, value);
    }
    Connections {
        target: Theme
        function onPaletteKeyChanged() { save("palette", Theme.paletteKey); }
        function onTextScaleChanged() { save("textScale", Theme.textScale); }
        function onGlyphSettingChanged() { save("glyphs", Theme.glyphSetting); }
        function onReduceMotionChanged() { save("reduceMotion", Theme.reduceMotion); }
        function onAreaXChanged() { save("displayAreaX", Theme.areaX); }
        function onAreaYChanged() { save("displayAreaY", Theme.areaY); }
        function onUiSoundsChanged() { save("uiSounds", Theme.uiSounds); }
        function onUiSoundsVolumeChanged() { save("uiSoundsVolume", Theme.uiSoundsVolume); }
        function onKeyboardSettingChanged() { save("keyboard", Theme.keyboardSetting); root.applyKeyboard(); }
    }

    // ---- Controller: its name, and the button prompts that match it
    readonly property var pads: Internal.gamepad.devices
    property string padName: ""
    function updatePad() {
        const pad = pads.count > 0 ? pads.get(0) : null;
        padName = pad ? pad.name : "";
        // By the names SDL and the kernel give the controllers: PlayStation ("PS5 Controller",
        // "DualSense Wireless Controller", "Sony ... Wireless Controller"), Nintendo ("Nintendo
        // Switch Pro Controller", "Joy-Con"); everything else (Xbox, generic pads) gets the
        // Xbox-style letters.
        if (pad) {
            const n = pad.name;
            if (/xbox|microsoft/i.test(n))
                Theme.padKind = "xbox";
            else if (/nintendo|switch|joy-?con/i.test(n))
                Theme.padKind = "nintendo";
            else if (/sony|dualsense|dualshock|playstation|wireless controller|\bps[345]\b/i.test(n))
                Theme.padKind = "ps";
            else
                Theme.padKind = "xbox";
        }
    }
    Connections {
        target: root.pads
        function onCountChanged() { root.updatePad(); }
    }
    Connections {             // the name can arrive after the controller
        target: root.pads.count > 0 ? root.pads.get(0) : null
        function onNameChanged() { root.updatePad(); }
    }
    Component.onDestruction: Theme.previewKey = ""

    // ---- Games, most recently played first (shared by the sections); the home screen shows the
    // installed ones only (every owned Steam game is in the library, 4.2c)
    property var games: []
    // 5.0.1: while Steam is not installed its games leave the console's lists (approved demo 5.0.1b)
    function refreshGames() { games = GameInfo.recent(api.allGames).filter(g => root.steamInstalled || !GameInfo.isSteam(g)); }
    onSteamInstalledChanged: refreshGames()
    // A download's time left: minutes up to an hour, then hours and minutes ("1 h 56 min", not
    // "116 min"; no "about": owner, 2026-11-09)
    function timeLeft(seconds) {
        if (seconds < 60) return Tr.tr("details.left.less");
        const minutes = Math.round(seconds / 60);
        if (minutes < 60) return Tr.tr("details.left.minutes", { n: minutes });
        const h = Math.floor(minutes / 60), m = minutes % 60;
        return m === 0 ? Tr.tr("details.left.hours.whole", { h: h }) : Tr.tr("details.left.hours", { h: h, m: m });
    }
    readonly property var homeGames: GameInfo.sorted(games.filter(g => GameInfo.installed(g)), "played")

    // ---- Steam's games as owneetd sees them (4.2c): installed, downloading, on a disk that is not
    // connected (GET /v1/steam and "steam.changed"). The console reads its games again when you
    // come back to the home screen and Steam has a game it does not list (e.g. a free game
    // installed from the store), or the licences changed after a visit to the store.
    readonly property bool online: network === null || (network.available !== false
        && ((network.ethernet && network.ethernet.connected) || (network.wifi && network.wifi.state === "connected")))
    Binding { target: GameInfo; property: "online"; value: root.online }
    property var steamBaseline: null          // app ids Steam had when the games were read
    property real steamLicencesSeen: 0
    property bool storeVisited: false
    property var steamAsked: ({})             // app id → { title, kind: install / uninstall / cancel }
    function steamIds(st) { return (st.games || []).concat((st.downloads || []).map(d => d.appid)); }
    function steamGame(appid) { return games.find(g => GameInfo.appid(g) === appid) || null; }
    function refreshSteam(check) {
        if (!owneetd.connected) return;
        owneetd.get("/v1/steam", (status, st) => {
            if (status !== 200) return;
            root.steamChanged(st);
            if (check) root.checkSteamGames();
        });
    }
    function checkSteamGames() {
        const st = GameInfo.steam;
        if (!st) return;
        const known = {};
        games.forEach(g => { const id = GameInfo.appid(g); if (id) known[id] = true; });
        const fresh = steamIds(st).filter(id => !steamBaseline[id] && !known[id]);
        const bought = storeVisited && (st.licences || 0) > steamLicencesSeen;
        if (fresh.length === 0 && !bought)
            return;
        console.log("Steam has games the console does not list yet: reading the games again");
        // reading the games again rebuilds the interface: it comes back where it was
        api.memory.set("rescanReturn", [Date.now(), root.section,
            root.section === "library" && library.addGamesSelected ? "add" : ""].join("|"));
        Internal.settings.reloadProviders();
    }
    // What changed: a download asked here has started, a game is ready, a game is gone
    function steamChanged(st) {
        const before = GameInfo.steam;
        GameInfo.steam = st;
        if (steamBaseline === null) {
            const base = {};
            steamIds(st).forEach(id => { base[id] = true; });
            steamBaseline = base;
            steamLicencesSeen = st.licences || 0;
        }
        if (!before) return;
        const has = (list, id) => (list || []).indexOf(id) >= 0;
        const downloading = s => (s.downloads || []).map(d => d.appid);
        const asked = Object.assign({}, steamAsked);
        Object.keys(asked).forEach(id => {
            const a = asked[id];
            if (a.kind === "install" && has(downloading(st), id)) {
                toast.show(Tr.tr("toast.steam.queued", { title: a.title }));
                delete asked[id];
            } else if (a.kind !== "install" && !has(st.games, id) && !has(downloading(st), id)) {
                toast.show(Tr.tr(a.kind === "cancel" ? "toast.steam.cancelled" : "toast.steam.uninstalled", { title: a.title }));
                delete asked[id];
            }
        });
        steamAsked = asked;
        downloading(before).forEach(id => {
            if (!has(downloading(st), id) && has(st.games, id)) {
                const g = steamGame(id);
                // not for the game starting or running (Steam updated it before starting it)
                const starting = g && ((steamPrep.visible && steamPrep.gameTitle === g.title)
                                       || (runningGame && runningGame.name === g.title));
                if (g && !starting) notify({ key: "notices.steam.ready", args: { name: g.title }, icon: "check", kind: "info",
                                action: "play", game: g.title });
            }
        });
    }
    // The downloads notice on the home screen: the game Steam works on, and how many wait
    readonly property var steamNotices: {
        const ds = GameInfo.steam && GameInfo.steam.downloads ? GameInfo.steam.downloads : [];
        const g = ds.length > 0 ? steamGame(ds[0].appid) : null;
        if (!g) return [];
        const p = ds[0].total > 0 ? Math.floor(ds[0].done * 100 / ds[0].total) : 0;
        // while Steam prepares it, no percentage ([[open-items]] 8, approved demo 4.2c-steam-preparing)
        const text = !online ? Tr.tr("home.notice.paused")
            : Tr.tr(ds[0].state === "updating" ? "home.notice.update" : ds[0].state === "preparing" ? "home.notice.preparing"
                    : "home.notice.download", { title: g.title, p: p })
              + (ds.length > 1 ? "  ·  " + Tr.tr("home.notice.more", { n: ds.length - 1 }) : "");
        return [{ text: text, game: g }];
    }
    Connections {
        target: api.allGames
        function onCountChanged() { root.refreshGames(); }
    }

    // ---- Sections (LB / RB)
    // the Apps section between Library and Settings (owner, 2026-11-28, approved demo 5.7b, open item 39)
    readonly property var sections: ["home", "library", "apps", "settings"]
    property string section: "home"
    // the Videos or Music page (5.6), opened from its tile: over Home or over the Apps section;
    // `mediaFrom`: where its tile was ("home", or "apps": the Apps section), where B goes back to
    property string mediaKind: ""
    property string mediaFrom: "home"
    readonly property Item page: mediaKind !== "" && (section === "home" || section === "apps") ? mediaPage
                                 : section === "home" ? home : section === "library" ? library : section === "apps" ? appsPage : settings
    // Guide while nothing runs (owner, 2026-11-14: it did nothing): back to the home screen, the
    // windows over the pages closed (as B or Cancel would); the copy of games goes on behind its
    // window (6.6e). Not during the first start or the installer.
    function guideHome() {
        if (firstStart.visible || installer.visible)
            return;
        const was = windowOpen || fileManager.visible;
        if (moveSheet.visible) { if (moveSheet.running) moveSheet.hide(); else moveSheet.close(true); }
        for (const w of [osk, dialog, quick, notices, controls, credits, palettes, languages, zoneSheet, versionsSheet, removeSheet, coverSheet])
            if (w.visible) w.close(true);
        if (clockSheet.visible) clockSheet.close(true);
        if (displayArea.visible) displayArea.close(false);
        if (fileManager.visible) fileManager.close();
        if (section !== "home") goSection("home");
        else if (mediaKind !== "") { mediaKind = ""; mediaFrom = "home"; Nav.feedback("section"); }
        else if (was) Nav.feedback("sheet-close");
        backToPage();
    }
    function goSection(name) {
        if (name === section)
            return;
        section = name;
        mediaKind = "";
        mediaFrom = "home";
        Nav.feedback("section");
        page.focusStart();
    }
    readonly property bool modalOpen: firstStart.visible || installer.visible || windowOpen
    // a window over the pages (the first start is not one: the Wi-Fi window opens over it)
    readonly property bool windowOpen: palettes.visible || languages.visible || credits.visible || dialog.visible || osk.visible
                                       || zoneSheet.visible || clockSheet.visible || displayArea.visible || fileManager.visible || moveSheet.visible || versionsSheet.visible || removeSheet.visible
                                       || coverSheet.visible
                                       || notices.visible || quick.visible || controls.visible || steamPrep.visible || webPrep.visible
                                       || webKeys.shown || legend.visible
    function backToPage() {
        Qt.callLater(() => {
            // the file manager's own windows (6.11): back to it once they close
            if (fileManager.visible && !dialog.visible && !osk.visible) {
                fileManager.refocus();
                return;
            }
            if (root.windowOpen)
                return;
            if (installer.visible)
                installer.refocus();
            else if (firstStart.visible)
                firstStart.refocus();
            else
                root.page.forceActiveFocus();
        });
    }

    // ---- Buttons the sections leave to the whole interface (section 9.1)
    Keys.onPressed: {
        const a = Nav.action(event);
        if (a === "page" && section === "home" && mediaKind === "" && !modalOpen) {
            notices.openSheet();                    // Y: notifications (demo 3.11)
        } else if ((a === "section-prev" || a === "section-next") && !modalOpen) {
            const i = sections.indexOf(section) + (a === "section-next" ? 1 : -1);
            goSection(sections[(i + sections.length) % sections.length]);
        } else if (a.startsWith("section-") || a.startsWith("filter-") || a === "page") {
            Nav.feedback("edge");         // no filters or page options on these pages yet
        } else {
            return;
        }
        event.accepted = true;
    }

    // ---- owneetd (3.8): running apps, what is on screen, controllers, network
    property var apps: []                 // running games and apps: { id, name, kind, started }
    // the Home prompt only while Guide does something: nothing runs (with a game, a media app or
    // Steam, Guide goes back to it), and not on the home screen itself with no window over it
    // (owner, 2026-11-17)
    // the Home prompt where Guide does something while nothing runs: another section, a window over
    // the pages, or the Videos or Music page, or the Apps section (owner, 2026-11-21: Guide back to the home page)
    Binding { target: Nav; property: "homePrompt"; value: root.apps.length === 0 && (root.section !== "home" || root.windowOpen || root.mediaKind !== "") }
    property string focusedApp: ""        // "home", an app id, or "" (cage)
    property string sessionMode: ""       // "gamescope" or "cage"
    // live (from the USB stick), tester or installed (owneetd's /v1/status, 6.2)
    property string systemMode: ""
    readonly property bool liveSystem: systemMode === "live"
    property var controllers: []
    property var network: null
    readonly property var runningGame: {
        for (let i = 0; i < apps.length; i++)
            if (apps[i].kind === "game")
                return apps[i];
        return null;
    }
    // An open web app (5.1): treated like a game, one game or web app at a time
    readonly property var runningWebApp: apps.find(a => a.kind === "webapp") || null
    // The Videos and Music pages' player (5.6): treated like a game too
    readonly property var runningPlayer: apps.find(a => a.kind === "media") || null
    // Steam open (open item 52): shown open as a web app on the home and the Apps section (approved demos 5.0.1b,
    // 5.7d: its tile's dot, the home's card with Resume and Close), after a game, a web app or the player
    readonly property var runningSteam: apps.find(a => a.id === "steam") || null
    // The name of what is open, for "{name} is open: close it first."
    function openName() {
        if (runningGame) return runningGame.name;
        if (runningPlayer) return Tr.tr(player.kind === "music" ? "app.music" : "app.videos");
        const w = runningWebApp ? webApps.find(a => "web:" + a.id === runningWebApp.id) : null;
        return w ? Tr.tr(w.nameKey) : (runningWebApp ? runningWebApp.name : "");
    }
    // then: called once the list is updated (and the pages have reacted to it)
    function refreshApps(then) {
        owneetd.get("/v1/apps", (status, data) => {
            if (status === 200) { apps = (data.apps || []).map(named); focusedApp = data.focus || ""; }
            if (then) Qt.callLater(then);
        });
    }
    // Google's terms page (5.4) runs like a web app: shown by its name, never by its id
    readonly property string termsAppId: "web:widevine-terms"
    function named(a) { return a.id === termsAppId ? Object.assign({}, a, { name: Tr.tr("widevine.terms.name") }) : a; }
    function refreshControllers() {
        owneetd.get("/v1/controllers", (status, data) => { if (status === 200) controllers = data.controllers || []; });
    }
    // ---- Time (6.1): the console's time zone, its date and time (owneetd), the zones' distance
    // from UTC now (TimeZones.offsets). The clock in the top bar is UTC plus the zone's distance:
    // the interface's own idea of the local time stays the one it started with.
    property var timeStatus: null
    function refreshTime() {
        owneetd.get("/v1/time", (status, data) => { if (status === 200) root.timeStatus = data; });
        refreshZones();
    }
    function refreshZones() {
        const zones = TimeZones.allZones.slice();
        const own = timeStatus ? timeStatus.zone : "";
        if (own !== "" && zones.indexOf(own) < 0) zones.push(own);
        owneetd.get("/v1/time/zones?" + zones.map(z => "zone=" + encodeURIComponent(z)).join("&"), (status, data) => {
            if (status !== 200)
                return;
            const map = {};
            (data.zones || []).forEach(z => { map[z.zone] = z.offset; });
            TimeZones.offsets = map;
        });
    }
    onTimeStatusChanged: if (timeStatus && TimeZones.offsets[timeStatus.zone] === undefined) refreshZones()
    Timer { interval: 3600000; running: true; repeat: true; onTriggered: root.refreshZones() }   // summer time
    // Date and time by hand (without the internet), from the first start or Settings → Language, in
    // a zone: the first start's city (the console's zone is not set yet), or the console's own zone
    function openClock(zone) {
        owneetd.get("/v1/time", (status, data) => {
            if (status !== 200) { toast.show(Tr.tr("clock.failed")); return; }
            root.timeStatus = data;
            const z = zone || data.zone;
            clockSheet.open(TimeZones.fieldsIn(data.date, data.time, data.zone, z), z);
        });
    }
    function openTimeZones() {
        const zone = timeStatus ? timeStatus.zone : "";
        zoneSheet.openPicker(TimeZones.cityOf(zone, api.memory.has("city") ? api.memory.get("city") : ""));
    }
    // Terms to read on a phone, as a code with the address under it (Microsoft's, for the Xbox
    // adapter's firmware at the first start: the same window as a game's licence agreement, 4.2c)
    function showTerms(title, text, url) {
        dialog.game = null;
        dialog.mode = "agreement";
        dialog.agreementUrl = url;
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.title = title;
        dialog.text = text;
        dialog.buttons = [{ text: Tr.tr("prompt.close"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.prompts = [{ buttons: ["a"], label: Tr.tr("prompt.close") }, { buttons: ["b"], label: Tr.tr("prompt.close") }];
        dialog.open();
    }

    function refreshDaemon() {
        owneetd.get("/v1/status", (status, data) => {
            if (status === 200) { sessionMode = data.session_mode || ""; systemMode = data.mode || ""; }
        });
        owneetd.get("/v1/network", (status, data) => { if (status === 200) { network = data; lastNetwork = data; } });
        refreshApps();
        owneetd.get("/v1/player", (status, data) => { if (status === 200) root.setPlayer(data); });
        owneetd.get("/v1/legend", (status, data) => { if (status === 200) root.setLegend(data); });
        refreshControllers();
        applyKeyboard();          // the on-screen keyboard and physical keyboards follow the chosen layout
        refreshSteam(false);
        refreshWindows();
        refreshInstalls();
        owneetd.get("/v1/pointer", (status, data) => { if (status === 200) root.pointerStatus = data; });
        owneetd.get("/v1/update", (status, data) => { if (status === 200) root.updateStatus = data; });
        owneetd.get("/v1/system-update", (status, data) => { if (status === 200) root.systemUpdateReceived(data, true); });
        refreshCatalog();
        refreshTime();
        checkDisplayPending();
        // a web keyboard opened while the interface was restarting
        owneetd.get("/v1/webapps/keyboard", (status, data) => { if (status === 200 && data.open) root.webKeyboard(data); });
    }
    Connections {
        target: owneetd
        function onConnectedChanged() { if (owneetd.connected) root.refreshDaemon(); }
        function onEvent(type, data) {
            root.noticeFor(type, data);
            // Guide with nothing to go back to (owneetd's "home.requested"): the home screen
            if (type === "home.requested")
                root.guideHome();
            if (type === "app.started" || type === "app.exited") {
                // Google's terms page closed: its question again, but only once the home screen has
                // caught up (it selects its hero when the running app changes, which would take
                // the selection away from a question opened before)
                root.refreshApps(type === "app.exited" && data.id === root.termsAppId ? root.termsClosed : null);
                // a Steam game started: its licence agreement, if any, has been accepted
                if (type === "app.started" && String(data.id).startsWith("steam:"))
                    root.agreementAccepted(String(data.id).slice(6));
                if (type === "app.exited" && (data.id === "steam" || String(data.id).startsWith("steam:")))
                    root.refreshSteam(true);
                if (type === "app.exited" && data.id === "player")
                    root.playerEnded();
            } else if (type === "legend.changed") {
                root.setLegend(data);
            } else if (type === "player.changed") {
                root.setPlayer(data);
            } else if (type === "steam.launch_failed") {
                if (data && data.reason === "linux_version") root.askWindowsVersion(String(data.appid));
            } else if (type === "focus.changed") {
                if (root.pointerTextApp !== "" && data.focus === root.pointerTextApp) root.sendPointerTextNow();
                if (data.focus !== "home") steamPrep.emuGame = null;    // it showed something (4.9)
                if (data.focus === "home") root.refreshSteam(true);
                // Back on the home screen from a game or an app (Guide, or it closed): the "launch" sound,
                // the other way (owner's test with Steam, 2026-11-05)
                const fromApp = root.focusedApp !== "home" && root.focusedApp !== "";
                root.focusedApp = data.focus;
                if (data.focus === "home" && fromApp)
                    sounds.play("launch");
                // Guide over Google's terms page: back to the question it was opened from
                if (data.focus === "home")
                    root.closeTerms();
            } else if (type.startsWith("controller.")) {
                root.refreshControllers();
            } else if (type === "time.changed") {
                root.timeStatus = data;
            } else if (type === "network.changed") {
                root.network = data;
            } else if (type.startsWith("bluetooth.")) {
                root.pairingEvent(type, data);
            } else if (type.startsWith("display.")) {
                root.displayEvent(type, data);
            } else if (type === "steam.changed") {
                root.steamChanged(data);
            } else if (type === "windows.changed") {
                root.windowsChanged(data);
            } else if (type === "pointer.changed") {
                root.pointerStatus = data || { on: false };
            } else if (type === "pointer.type") {
                if (data) root.showPointerKeyboard(String(data.app));
            } else if (type === "installs.changed") {
                GameInfo.installs = (data && data.installs) || [];
            } else if (type === "install.done" || type === "install.failed") {
                root.installEnded(type, data);
            } else if (type === "install.stalled") {      // 6.8: nothing written for 10 minutes
                if (data) root.notify({ key: "notices.install.stalled", args: { name: data.title }, icon: "alert", kind: "attention" });
            } else if (type === "update.changed") {
                root.updateStatus = data;
                root.showUpdate(data);
            } else if (type === "system-update.changed") {
                root.systemUpdateReceived(data, false);
            } else if (type === "apps.catalog.changed") {
                root.catalogChanged(data);
            } else if (type === "webapp.keyboard") {
                root.webKeyboard(data);
            } else if (type === "webapp.ask_close") {
                root.askCloseWebApp(data);
            }
        }
    }
    // Errors from owneetd come as "owneetd:CODE" and are translated (error.CODE)
    Connections {
        target: api
        function onEventLaunchError(msg) {
            const code = msg.startsWith("owneetd:") ? msg.slice(8) : "";
            steamPrep.close(true);
            if (code === "steam.needs_install") {
                root.showSteamNeedsInstall();
                return;
            }
            const key = "error." + code;
            toast.show(code && Tr.tr(key) !== key ? Tr.tr(key) : Tr.tr("error.launch"));
        }
    }
    function resume(app) {
        if (app.id === "steam") { openSteam("store"); return; }      // as A on its tile (Steam may run hidden)
        owneetd.post("/v1/apps/" + encodeURIComponent(app.id) + "/focus", {}, (status, data) => {
            if (status !== 200 && status !== 204)
                toast.show(Tr.tr("error.resume"));
        });
    }
    // The console's keyboard for a web app's text field (5.2): opened and closed by owneetd
    function webKeyboard(k) {
        if (!k.open) {
            webKeys.dismiss();
            return;
        }
        const w = webApps.find(a => a.id === k.app);
        webKeys.open(k, w ? Tr.tr(w.nameKey) : (k.app || ""));
    }
    // B with nothing to go back to in a web app (5.2): owneetd brought the console in front;
    // Cancel or B bring the web app back
    function askCloseWebApp(data) {
        if ("web:" + data.app === termsAppId) {       // Google's terms page: back to the question
            closeTerms();
            return;
        }
        const app = apps.find(a => a.id === "web:" + data.app);
        if (app)
            confirmClose(app, () => root.resume(app));
    }
    // ---- The controller as a mouse (4.7, approved demo design/demos/4.7-controller-pointer.html):
    // "Resume with the pointer" on the running game's card; owneetd follows that window only and
    // turns it off when another window takes the screen. Its buttons are explained once (until
    // "Don't show again") and always in the quick menu's Controls. GET / POST /v1/pointer,
    // "pointer.changed"; "pointer.type": the keyboard here, its text then goes to the window.
    property var pointerStatus: ({ on: false })
    property string pointerText: ""            // typed for the window, sent once it is back on screen
    function resumeWithPointer(app) { pointerHelp(() => root.startPointer(app)); }
    // What the pointer's buttons do, until "Don't show again"; then `go`
    function pointerHelp(go, text) {
        if (api.memory.has("pointerHelpHidden")) { go(); return; }
        dialog.game = null;
        dialog.mode = "pointerHelp";
        dialog.contentWidth = Theme.px(1000);
        dialog.icon = "";
        dialog.title = Tr.tr("pointer.help.title");
        dialog.text = text || Tr.tr("pointer.help.text");
        noticeNever.checked = false;
        dialog.buttons = [{ text: Tr.tr("pointer.help.ok"), style: "primary", action: () => {
            if (noticeNever.checked) api.memory.set("pointerHelpHidden", true);
            dialog.close(true);
            go();
        } }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function startPointer(app) {
        owneetd.post("/v1/pointer", { on: true, app: app.id }, status => {
            if (status === 204) { Nav.feedback("launch"); root.resume(app); return; }
            toast.show(Tr.tr("error.pointer"));
            Nav.feedback("error");
        });
    }
    function turnPointerOff() {
        owneetd.post("/v1/pointer", { on: false }, status => { if (status === 204) toast.show(Tr.tr("toast.pointer.off")); });
    }
    // Y in the window, or a click on a text field: owneetd shows the home screen; the keyboard
    // opens here, Send types the text into the window once it is back on screen
    function showPointerKeyboard(appId) {
        const app = apps.find(a => a.id === appId);
        if (!app) return;
        pointerInput.text = "";
        dialog.game = null;
        dialog.mode = "pointerType";
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.title = Tr.tr("pointer.type.title", { app: app.name });
        dialog.text = "";
        dialog.buttons = [
            { text: Tr.tr("pointer.type.send"), style: "primary", action: () => root.sendPointerText(app) },
            { text: Tr.tr("prompt.cancel"), action: () => { osk.close(true); dialog.close(); root.resume(app); } }];
        dialog.defaultIndex = 0;
        dialog.initialItem = pointerField;
        dialog.open();
        dialog.backAction = () => { osk.close(true); dialog.close(true); root.resume(app); };
        Qt.callLater(() => { if (dialog.visible && dialog.mode === "pointerType") osk.open(pointerInput, false); });
    }
    function sendPointerText(app) {
        pointerText = pointerInput.text;
        pointerTextApp = pointerText !== "" ? app.id : "";
        osk.close(true);
        dialog.close(true);
        root.resume(app);
    }
    // the text goes to the app as soon as its window is on screen again (owneetd's "focus.changed":
    // no time waited, [[waiting-for-events]])
    property string pointerTextApp: ""
    function sendPointerTextNow() {
        const text = root.pointerText;
        root.pointerText = "";
        root.pointerTextApp = "";
        owneetd.post("/v1/input/text", { text: text }, status => {
            if (status !== 204) toast.show(Tr.tr("error.pointer.text"));
        });
    }
    // back: what Cancel and B also do (e.g. bring the web app back)
    function confirmClose(app, back) {
        const web = app.kind === "webapp";
        dialog.game = null;
        dialog.mode = "close";
        dialog.appId = app.id;
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("close.title", { title: web ? openName() : app.name });
        dialog.text = Tr.tr(web ? "closeapp.text" : "close.text");
        dialog.buttons = [
            { text: Tr.tr(web ? "home.closeapp" : "home.close"), action: () => {
                dialog.close();
                closingApps[app.id] = true;          // closed on purpose: not "closed unexpectedly"
                owneetd.post("/v1/apps/" + encodeURIComponent(app.id) + "/close", {}, (status) => {
                    if (status >= 300 || status === 0) toast.show(Tr.tr("error.close"));
                });
            } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => { dialog.close(); if (back) back(); } }
        ];
        dialog.defaultIndex = 1;             // Cancel first: no game closed by accident
        dialog.open();
        if (back)
            dialog.backAction = () => { dialog.close(true); back(); };
    }

    // ---- Notifications (3.11, approved demo design/demos/3.11-notifications.html): banners at the top
    // right, the bell in the top bar, the list on Y from the home screen. "attention": something to
    // act on (in the accent); "info": news. Both play "notify" (owner, 2026-11-03). Kept until the console restarts (30 at most).
    property var noticeList: []
    property int unseen: 0
    property var quietPads: ({})              // controllers turned off from Settings: id → time
    property var closingApps: ({})            // games closed on purpose
    property var warnedBattery: ({})          // controllers already warned about their battery
    property real quietNetUntil: 0
    property bool lostNetwork: false          // a "lost" notice was given: "back online" is news
    property var lastNetwork: null
    function quietNetwork() { quietNetUntil = Date.now() + 15000; }
    // While a game is on screen nothing is drawn over it (the overlay comes in Wave 2) and no
    // sound plays: the notification waits in the list, the bell counts it
    readonly property bool gameOnScreen: (runningGame !== null || runningWebApp !== null || runningPlayer !== null) && focusedApp !== "home"
    function notify(n) {
        n.time = Date.now();
        noticeList = [n].concat(noticeList).slice(0, 30);
        if (notices.visible)
            return;
        unseen++;
        if (gameOnScreen)
            return;
        Nav.feedback("notify");
        const detailKey = n.detailKey !== undefined ? n.detailKey : n.key + ".detail";
        banners.show({ title: Tr.tr(n.key, n.args), detail: detailKey ? Tr.tr(detailKey, n.args) : "",
                       icon: n.icon, crossed: n.crossed, kind: n.kind });
    }
    function controllerName(id) {           // a connected controller's name
        const c = controllers.find(c => c.id === id);
        return c ? c.name : "";
    }
    function batteryLow(c) {
        return c.battery !== undefined ? c.battery <= 15 : c.battery_level === "low" || c.battery_level === "critical";
    }
    function noticeFor(type, data) {
        if (type === "controller.added" && data && data.name) {
            if (Date.now() - (quietPads["paired:" + (data.id || "").toLowerCase()] || 0) < 15000)
                return;                         // just paired from Settings: "… paired" said it
            const pct = data.battery !== undefined;
            notify({ key: "notices.pad.connected", args: { name: data.name, battery: data.battery }, icon: "controller",
                     kind: "info", detailKey: pct ? "notices.pad.connected.detail" : "" });
        } else if (type === "controller.removed") {
            const name = controllerName(data.id);
            delete warnedBattery[data.id];
            if (!name || Date.now() - (quietPads[(data.id || "").toLowerCase()] || 0) < 15000)
                return;
            notify({ key: "notices.pad.off", args: { name: name }, icon: "controller", kind: "attention", action: "controllers" });
        } else if (type === "controller.battery" && data && data.id) {
            if (!batteryLow(data)) {
                if (data.battery === undefined || data.battery > 25)
                    delete warnedBattery[data.id];
                return;
            }
            if (warnedBattery[data.id])
                return;
            warnedBattery[data.id] = true;
            const pct = data.battery !== undefined;
            notify({ key: "notices.pad.low", args: { name: data.name || controllerName(data.id), battery: data.battery }, icon: "battery",
                     kind: "attention", action: "controllers",
                     detailKey: pct ? "notices.pad.low.detail" : "notices.pad.low.level.detail" });
        } else if (type === "bluetooth.paired" && data) {
            quietPads["paired:" + (data.address || "").toLowerCase()] = Date.now();
        } else if (type === "network.changed" && data) {
            const online = n => n && n.available !== false && ((n.ethernet && n.ethernet.connected) || (n.wifi && n.wifi.state === "connected"));
            const before = lastNetwork;
            lastNetwork = data;
            if (!before || Date.now() < quietNetUntil)
                return;
            if (online(before) && !online(data)) {
                // Wi-Fi turned off on purpose (Settings, or a switch on the computer) is not news
                if (before.wifi && before.wifi.state === "connected" && data.wifi && data.wifi.enabled === false)
                    return;
                lostNetwork = true;
                const wifi = before.wifi && before.wifi.state === "connected";
                notify({ key: wifi ? "notices.net.lost" : "notices.net.cable", args: { ssid: wifi ? before.wifi.ssid : "" },
                         icon: wifi ? "wifi" : "ethernet", crossed: true, kind: "attention", action: "network" });
            } else if (!online(before) && online(data) && lostNetwork) {
                lostNetwork = false;
                const wifi = data.wifi && data.wifi.state === "connected";
                notify({ key: wifi ? "notices.net.back" : "notices.net.back.cable", args: { ssid: wifi ? data.wifi.ssid : "" },
                         icon: wifi ? "wifi" : "ethernet", kind: "info", detailKey: "notices.net.back.detail" });
            }
        } else if (type === "app.exited" && data) {
            if (data.id === root.emuInstallId) { root.emuInstalled(); return; }    // 4.9d
            const app = apps.find(a => a.id === data.id);
            // "Close …?" open for it: it went by itself, as the user wanted; no notice
            const asked = dialog.visible && dialog.mode === "close" && dialog.appId === data.id;
            if (asked) dialog.close(true);
            const wanted = closingApps[data.id] || asked;
            delete closingApps[data.id];
            // an emulator of the user's closed before it showed anything: a window says so (4.9)
            const emuGame = steamPrep.emuGame;
            if (emuGame && emuGame.title === (data.name || (app ? app.name : ""))) {
                steamPrep.emuGame = null;
                steamPrep.close(true);
                if (!wanted) root.emuClosed(emuGame);
                return;
            }
            if (wanted || !app || app.kind !== "game" || ["exit-code", "signal", "core-dump"].indexOf(data.result) < 0)
                return;
            notify({ key: "notices.game.crash", args: { name: data.name || app.name }, icon: "alert", kind: "attention",
                     action: "play", game: data.name || app.name });
        }
    }
    function openNotice(n) {
        notices.close(true);
        if (n.action === "controllers" || n.action === "network" || n.action === "system") {
            settings.section = n.action;
            goSection("settings");
        } else if (n.action === "play") {
            const g = games.find(g => g.title === n.game);
            if (g) root.launch(g); else Nav.feedback("edge");
        }
    }

    // ---- Games: launch, details, options
    function launch(game, agreementShown) {
        // 6.6e: a game being copied is never started: A shows the copy's window
        if (GameInfo.placeDir(game) !== "" && moveSheet.badge(GameInfo.placeDir(game)) !== null) { moveSheet.reopen(); return; }
        // a game with only an installer (4.6): installed first, after the console's question
        if (GameInfo.hasInstaller(game)) { installStart(game); return; }
        // Steam (4.2c): a game not installed is installed first; one being downloaded or on a disk
        // that is not connected shows its details; Steam's first start needs the internet; a
        // licence agreement Steam asks to accept at the first start is shown here first
        if (GameInfo.isSteam(game)) {
            const s = GameInfo.steamState(game);
            if (s === "none") { askInstall(game); return; }
            if (s !== "installed" && s !== "updating") { showDetails(game); return; }
            if (!(runningGame && runningGame.name === game.title) && steamOffline("play")) return;
            // a game Steam calls unsupported, never asked about (installed from Steam's pages, 4.8)
            if (!runningGame && !runningWebApp && !runningPlayer && warningPending(game)) {
                showWarning(game, "compat.play", () => root.launch(game, agreementShown));
                return;
            }
            if (!agreementShown && !runningGame && agreementPending(game)) { showAgreement(game); return; }
        }
        // a game for an emulator of the user's: which one, which file, told once (4.9)
        if (GameInfo.emulated(game) && !(runningGame && runningGame.name === game.title) && !emuReady(game)) return;
        // a Windows game before what it needs is ready: its progress, or "connect" (4.5)
        if (GameInfo.isWindows(game) && !windowsReady && !(runningGame && runningGame.name === game.title)) {
            showWindowsNotReady(game);
            return;
        }
        // a game on a disk with several files to start: which one, asked once (4.3)
        if (GameInfo.onDisk(game) && diskGames.chosen(game) === "" && !(runningGame && runningGame.name === game.title)) {
            chooseFile(game, true);
            return;
        }
        // the game already running (same title, as on the home screen): back to it
        if (runningGame && owneetd.connected && runningGame.name === game.title) {
            Nav.feedback("launch");
            root.resume(runningGame);
            return;
        }
        if ((runningWebApp || runningPlayer) && owneetd.connected) {   // one game, web app or player at a time (5.1, 5.6)
            toast.show(Tr.tr("toast.app.busy", { name: openName() }));
            Nav.feedback("edge");
            return;
        }
        if (runningGame && owneetd.connected) {     // one game at a time
            toast.show(Tr.tr("error.apps.game_running"));
            Nav.feedback("edge");
            return;
        }
        Nav.feedback("launch");
        if (GameInfo.isWindows(game))               // "Preparing {game}…" until its first picture (4.5)
            steamPrep.start(diskGames.firstStart(game), game.title, true);
        else if (GameInfo.emulated(game)) {
            steamPrep.start(false, game.title, false, true);
            steamPrep.emuGame = game;
        } else if (GameInfo.onDisk(game))           // "Starting {game}…" until its first picture (owner, 2026-11-11)
            steamPrep.start(false, game.title, false, true);
        else
            toast.show(Tr.tr("toast.launch", { title: game.title }));
        if (GameInfo.isSteam(game) && owneetd.connected) {
            // Steam starts the game; while Steam itself starts, the console says so
            owneetd.get("/v1/steam", (status, st) => {
                // also when Steam runs: it stays hidden, e.g. while it prepares the game's shaders
                if (status === 200 && st.allowed) steamPrep.start(!st.prepared, game.title);
            });
        }
        game.launch();                    // through owneetd, [[step-3.8-frontend-daemon-bridge]]
    }
    // play counts, play time and "last played" change: the recent games again, when the games say
    // so (no time waited, [[waiting-for-events]])
    Connections {
        target: api.allGames
        function onDataChanged() { root.refreshGames(); }
    }
    // Details: Play an installed game, Install one that is not, otherwise Close; the facts follow
    // the download while the window is open (4.2c)
    function showDetails(game) {
        const s = GameInfo.steamState(game);
        dialog.game = game;
        dialog.mode = "details";
        dialog.contentWidth = 0;
        dialog.title = game.title;
        dialog.text = "";
        dialog.buttons = [s === "installed" || s === "updating"
            ? { text: Tr.tr("home.play"), style: "primary", action: () => { dialog.close(true); root.launch(game); } }
            : s === "none"
            ? { text: Tr.tr("options.install"), style: "primary", action: () => {
                    dialog.close(true);
                    if (GameInfo.hasInstaller(game)) root.installStart(game); else root.askInstall(game);
                } }
            : { text: Tr.tr("prompt.close"), style: "primary", action: () => dialog.close() }];
        if (GameInfo.hasInstaller(game) && GameInfo.usableInstaller(game))
            inspectInstaller(game, null);     // the space it needs, for the facts
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function detailsFacts(game) {
        const facts = [[Tr.tr("details.source"), GameInfo.source(game)]];
        const s = GameInfo.steamState(game), d = GameInfo.download(game);
        if (GameInfo.isSteam(game))
            facts.push([Tr.tr("details.state"), s === "installed" ? Tr.tr("steam.state.installed") : GameInfo.stateText(game)]);
        if (mayNotWork(game)) {                   // 4.8: what Steam says of it
            facts.push([Tr.tr("details.compat"), Tr.tr("details.compat.value")],
                       [Tr.tr("details.compat.why"), Tr.tr(game.extra["steam.unsupported"] === "anticheat"
                           ? "details.compat.why.anticheat" : "details.compat.why.other")]);
            const month = warningMonth(game);
            if (month !== "") facts.push([Tr.tr("details.compat.date"), month]);
        }
        if (GameInfo.hasInstaller(game)) {        // 4.6: its state, its installer, the space it needs
            facts.push([Tr.tr("details.state"), GameInfo.stateText(game)],
                       [Tr.tr("details.installer"), String(game.extra["disk.installer"]).split("/").pop()]);
            const info = installInfos[game.extra["disk.installer"]];
            if (info && GameInfo.usableInstaller(game))
                facts.push([Tr.tr("details.needs"), GameInfo.sizeAuto(info.need)]);
        }
        if (d && (s === "downloading" || s === "updating" || s === "paused"))
            facts.push([Tr.tr("details.done"), Tr.tr("details.done.value", { done: GameInfo.size1(d.done), total: GameInfo.size1(d.total) })]);
        if (d && (s === "downloading" || s === "updating") && d.rate > 0) {
            const left = (d.total - d.done) / d.rate;
            facts.push([Tr.tr("details.speed"), Number(d.rate / 1e6).toLocaleString(Qt.locale(), "f", 1) + " MB/s"],
                       [Tr.tr("details.left"), root.timeLeft(left)]);
        }
        if (s === "queued") {
            const first = (GameInfo.steam.downloads || [])[0];
            const g = first && first.appid !== GameInfo.appid(game) ? steamGame(first.appid) : null;
            if (g) facts.push([Tr.tr("details.done"), Tr.tr("details.queue", { title: g.title })]);
        }
        facts.push([Tr.tr("details.last"), GameInfo.lastPlayed(game)],
                   [Tr.tr("details.time"), GameInfo.played(game) ? GameInfo.playTime(game) : "\u2014"]);
        if (GameInfo.onDisk(game))
            facts.push([Tr.tr("details.disk"), diskName(GameInfo.diskRoot(game))]);
        if (GameInfo.emulated(game)) {            // 4.9: the console's name, the emulator, how it starts, where
            const list = emulators.list(game), id = emulators.chosen(game);
            facts[0] = [Tr.tr("details.emu.console"), GameInfo.source(game)];
            facts.splice(1, 0, [Tr.tr("details.emu"), list.length === 0 ? Tr.tr("details.emu.none") : id !== "" ? emuName(game, id) : list.map(e => e.name).join(", ")]);
            if (id !== "") {
                const line = emulators.options(game, id);
                facts.splice(2, 0, [Tr.tr("details.emu.how"), line === "" ? Tr.tr("emu.how.alone") : line]);
            }
            facts.push([Tr.tr("details.disk"), diskName(String(game.extra["emu.root"]))]);
        }
        // a GOG DOS game on a disk left read only keeps its saves on the console (6.5, approved demo
        // 6.5-saves-read-only); on a writable disk they go with it, and nothing is said
        if (GameInfo.onDisk(game) && game.extra["disk.dos"] === true) {
            const v = storage.volumes().find(v => v.key === GameInfo.diskRoot(game));
            if (v && v.readOnly)
                facts.push([Tr.tr("details.saves"), Tr.tr("details.saves.console")]);
        }
        return facts;
    }
    function showOptions(game) {
        const s = GameInfo.steamState(game), steam = GameInfo.isSteam(game);
        // the game running now: what the home screen's card offers (approved demo 3.7c, open item 2)
        const app = runningGame && owneetd.connected && runningGame.name === game.title ? runningGame : null;
        const pointerOn = app !== null && pointerStatus.on === true && pointerStatus.app === app.id;
        dialog.game = game;
        dialog.mode = "options";
        dialog.contentWidth = 0;
        dialog.title = game.title;
        dialog.text = "";
        dialog.buttons = (app
            ? [{ text: Tr.tr("home.resume"), style: "primary", action: () => { dialog.close(true); Nav.feedback("launch"); root.resume(app); } },
               { text: Tr.tr(pointerOn ? "home.pointer.off" : "home.pointer"), action: () => {
                    dialog.close(true);
                    if (pointerOn) root.turnPointerOff(); else root.resumeWithPointer(app);
                } },
               { text: Tr.tr("home.close"), action: () => { dialog.close(true); root.confirmClose(app); } }]
            : s === "installed"
            ? [{ text: Tr.tr("home.play"), style: "primary", action: () => { dialog.close(true); root.launch(game); } }]
            : s === "none"
            ? [{ text: Tr.tr("options.install"), style: "primary", action: () => {
                    dialog.close(true);
                    if (GameInfo.hasInstaller(game)) root.installStart(game); else root.askInstall(game);
                } }]
            : []).concat([
            { text: Tr.tr("home.details"), action: () => { dialog.close(true); root.showDetails(game); } },
        ], GameInfo.emulated(game) ? root.emuOptions(game) : [
            // 6.6: a game on a disk moves with the console; a Steam game is moved by Steam
            { text: Tr.tr("move.option"), action: () => {
                dialog.close(true);
                if (!steam && moveSheet.running) { toast.show(Tr.tr("move.busy")); return; }   // 6.6e: one copy at a time
                if (steam) moveSheet.openSteam(game); else moveSheet.openMove(game);
            } }
        ], [
            { text: Tr.tr(game.favorite ? "options.unfavorite" : "options.favorite"), action: () => {
                game.favorite = !game.favorite;
                library.favoritesRevision++;
                dialog.close();
                toast.show(Tr.tr(game.favorite ? "toast.favorite" : "toast.unfavorite"));
            } }
        ]);
        // 6.9 (approved demo 6.9): a local game's cover from a picture on a disk plugged in; not
        // for a game on a disk mounted read only
        if (!steam && (GameInfo.onDisk(game) || GameInfo.emulated(game)) && coverImages.available && !root.diskReadOnly(game))
            dialog.buttons = dialog.buttons.concat([{ text: Tr.tr(game.assets.boxFront ? "options.cover.change" : "options.cover.add"), action: () => {
                dialog.close(true);
                if (root.coverPictures.length > 0)
                    coverSheet.openFor(game, root.coverPictures);
                root.findCoverPictures();
            } }]);
        // a Steam game can always be uninstalled, and its download cancelled, without Steam's interface
        if (steam && (s === "installed" || s === "updating"))
            dialog.buttons = dialog.buttons.concat([{ text: Tr.tr("options.uninstall"), action: () => { dialog.close(true); root.askUninstall(game, false); } }]);
        if (steam && (s === "downloading" || s === "preparing" || s === "queued" || s === "paused"))
            dialog.buttons = dialog.buttons.concat([{ text: Tr.tr("options.cancel_install"), action: () => { dialog.close(true); root.askUninstall(game, true); } }]);
        if (GameInfo.diskFiles(game).length > 1)
            dialog.buttons = dialog.buttons.concat([{ text: Tr.tr("options.choose_file"), action: () => { dialog.close(true); root.chooseFile(game, false); } }]);
        // 4.6: an install stops; a game the console installed is uninstalled (its installer stays)
        if (GameInfo.hasInstaller(game) && (s === "installing" || s === "queued"))
            dialog.buttons = dialog.buttons.concat([{ text: Tr.tr("options.stop_install"), action: () => { dialog.close(true); root.askStopInstall(game); } }]);
        // 6.8: every game on a disk can be uninstalled: the copy the console installed, otherwise its
        // folder (a game ready to start, an installer); the installer of an installed game goes apart.
        // Not while it runs, an install works in it, or its disk is read only.
        const running = runningGame && runningGame.name === game.title;
        const busy = GameInfo.hasInstaller(game) && (s === "installing" || s === "queued");
        if (GameInfo.onDisk(game) && !steam && !running && !busy && !root.diskReadOnly(game)) {
            if (GameInfo.installedHere(game)) {
                dialog.buttons = dialog.buttons.concat([{ text: Tr.tr("options.uninstall"), action: () => { dialog.close(true); root.askRemoveInstalled(game); } }]);
                if (root.installerLeft(game) > 0)
                    dialog.buttons = dialog.buttons.concat([{ text: Tr.tr("options.delete_installer"), action: () => { dialog.close(true); root.askDeleteInstaller(game); } }]);
            } else {
                dialog.buttons = dialog.buttons.concat([{ text: Tr.tr("options.uninstall"), action: () => { dialog.close(true); root.askDeleteGame(game); } }]);
            }
        }
        if (section !== "library")
            dialog.buttons = dialog.buttons.concat([{ text: Tr.tr("options.library"), action: () => {
                dialog.close(true);
                root.goSection("library");
                library.select(game);
            } }]);
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function showHowToAdd() {
        dialog.game = null;
        dialog.mode = "how";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("how.title");
        dialog.text = Tr.tr("how.steam") + "\n\n" + Tr.tr("how.local");
        dialog.buttons = [{ text: Tr.tr("home.empty.store"), style: "primary", action: () => { dialog.close(true); root.openSteam("store"); } }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function notYet() { toast.show(Tr.tr("toast.later")); }
    // "Install OwneetOS" from the USB stick (6.2): the installer (6.4)
    function openInstaller() {
        Nav.feedback("sheet-open");
        installer.open();
    }
    // The installer's "Change the name" (6.4, approved demo 6.4-installer): the console's keyboard
    // opens under the field; Done (or Enter) keeps the name, B goes back without it
    property var consoleNameDone: null
    function renameConsole(name, done) {
        dialog.game = null;
        dialog.mode = "consoleName";
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.title = Tr.tr("installer.name.change");
        dialog.text = "";
        dialog.buttons = [];
        consoleNameInput.text = name;
        consoleNameDone = done;
        dialog.initialItem = consoleNameField;
        dialog.open();
        dialog.backAction = () => { osk.close(true); dialog.close(); };
        Qt.callLater(() => { if (dialog.visible && dialog.mode === "consoleName") osk.open(consoleNameInput, false); });
    }
    function keepConsoleName() {
        const name = consoleNameInput.text.trim();
        if (dialog.mode === "emuText") {        // 4.9: a console's name, an emulator's options
            if (name === "") return;
            osk.close(true);
            emuTextDone(name);
            return;
        }
        if (consoleNameDone) consoleNameDone(name !== "" ? name : "OwneetOS");
        osk.close(true);
        dialog.close();
    }

    // ---- A disk's name ([[step-6.7-preparing-other-disks]], approved demos 6.7): the installer's
    // disks for games (Done keeps it; a name that cannot be given keeps the old one and says why) and
    // Settings → Disks (`inline`: why under the field, Continue off until the name can be given).
    // `check(name)` gives "" or the message key of the problem.
    property var diskNameDone: null
    property var diskNameCheck: null
    property bool diskNameInline: false
    property string diskNameProblem: ""
    function renameDisk(title, name, maxBytes, check, done) {
        openDiskName(title, "", name, check, done, false);
    }
    function openDiskName(title, text, name, check, done, inline) {
        const following = dialog.visible;
        dialog.game = null;
        dialog.mode = "diskName";
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.title = title;
        dialog.text = text;
        diskNameCheck = check;
        diskNameDone = done;
        diskNameInline = inline;
        diskNameInput.text = name;
        diskNameProblem = inline ? check(name.trim()) : "";
        dialog.buttons = inline ? diskNameButtons() : [];
        dialog.defaultIndex = 0;
        dialog.initialItem = diskNameField;
        dialog.prompts = Qt.binding(() => dialog.defaultPrompts);
        dialog.open(following);
        dialog.backAction = () => { osk.close(true); dialog.close(); };
        if (!inline)
            Qt.callLater(() => { if (dialog.visible && dialog.mode === "diskName") osk.open(diskNameInput, false); });
    }
    function diskNameButtons() {
        return [{ text: Tr.tr("installer.continue"), style: "primary", enabled: diskNameProblem === "", action: () => root.keepDiskName() },
                { text: Tr.tr("prompt.cancel"), action: () => { osk.close(true); dialog.close(); } }];
    }
    function keepDiskName() {
        const name = diskNameInput.text.trim();
        const problem = diskNameCheck ? diskNameCheck(name) : "";
        const done = diskNameDone;
        osk.close(true);
        if (diskNameInline) {
            diskNameProblem = problem;
            dialog.buttons = diskNameButtons();
            if (problem !== "") {
                Nav.feedback("error");
                Qt.callLater(() => dialog.focusDefault());
            } else if (done) {
                done(name);
            }
            return;
        }
        dialog.close();
        if (problem !== "") {
            Nav.feedback("error");
            toast.show(Tr.tr(problem, { name: name }));
        } else if (done) {
            done(name);
        }
    }
    // A name a disk may get: ext4's label (1 to 16 bytes, no "/"), never one another disk keeps;
    // `skip`: the disks whose names go (they are erased)
    function diskNameProblemFor(name, disks, skip, keys) {
        if (name === "" || name.indexOf("/") >= 0 || name.charAt(0) === ".")
            return keys.empty;
        if (unescape(encodeURIComponent(name)).length > 16)
            return keys.long;
        const lower = name.toLowerCase();
        for (let i = 0; i < disks.length; i++) {
            if (skip.indexOf(disks[i].path) >= 0)
                continue;
            if ((disks[i].partitions || []).some(p => (p.label || "").toLowerCase() === lower))
                return keys.taken;
        }
        return "";
    }

    // ---- Preparing a disk for games from Settings → Disks (6.7, approved demo 6.7-settings-disks):
    // the question (what is on it, Windows's switch), its name, A held three seconds, the wait, then a
    // notice. owneetd: POST /v1/disks/prepare, "disks.prepare.changed".
    property var prepDisk: null
    property var prepDisks: []
    property string prepShown: ""         // the disk as the list shows it (its name, else its model)
    property string prepName: ""
    property bool prepUnderstood: false
    readonly property bool prepWindows: prepDisk !== null && (prepDisk.windows || prepDisk.bitlocker)
    function prepareDisk(disk, disks, shown) {
        // what is on it now (the list may be a moment old); gone: nothing to ask
        owneetd.get("/v1/disks", (status, data) => {
            const now = status === 200 ? (data.disks || []) : disks;
            const fresh = now.find(d => d.path === disk.path && d.serial === disk.serial && d.size === disk.size);
            if (!fresh || fresh.console || fresh.owneetlog) {
                Nav.feedback("error");
                toast.show(Tr.tr("disk.prep.failed", { disk: shown }));
                settings.refresh();
                return;
            }
            root.prepDisk = fresh;
            root.prepDisks = now;
            root.prepShown = shown;
            root.prepUnderstood = false;
            root.prepAsk();
        });
    }
    function prepButtons() {
        return [{ text: Tr.tr("disk.prep.go"), enabled: !prepWindows || prepUnderstood, action: () => root.prepNaming() },
                { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
    }
    function prepAsk() {
        dialog.game = null;
        dialog.mode = "prepAsk";
        dialog.contentWidth = Theme.px(660);
        dialog.icon = "";
        dialog.title = Tr.tr("disk.prep.title", { disk: prepShown });
        dialog.text = "";
        dialog.buttons = prepButtons();
        dialog.defaultIndex = 1;
        dialog.initialItem = null;
        dialog.prompts = Qt.binding(() => dialog.defaultPrompts);
        dialog.open();
    }
    function prepToggle() {
        prepUnderstood = !prepUnderstood;
        dialog.buttons = prepButtons();
        Qt.callLater(() => dialog.focusItem(prepSwitch));
    }
    function prepNameProblem(name) {
        return diskNameProblemFor(name, prepDisks, [prepDisk.path],
                                  { empty: "disk.name.empty", long: "disk.name.long", taken: "disk.name.taken" });
    }
    function prepNaming() {
        const base = Tr.tr("disk.name.default");
        let name = base;
        for (let n = 2; prepNameProblem(name) !== ""; n++)
            name = base + " " + n;
        openDiskName(Tr.tr("disk.name.title"), Tr.tr("disk.name.text"), name, root.prepNameProblem,
                     name => { root.prepName = name; root.prepHold(); }, true);
    }
    function prepHold() {
        dialog.mode = "prepHold";
        dialog.contentWidth = Theme.px(520);
        dialog.title = Tr.tr("disk.hold.title");
        dialog.text = Tr.tr("disk.hold.text", { disk: prepShown });
        dialog.buttons = [{ text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.initialItem = prepHoldButton;
        dialog.backAction = null;
        dialog.prompts = [{ buttons: ["a"], label: Tr.tr("disk.p.hold") }, { buttons: ["b"], label: Tr.tr("prompt.cancel") }];
        dialog.focusDefault();
    }
    function prepStart() {
        const d = prepDisk;
        dialog.mode = "prepWorking";
        dialog.title = Tr.tr("disk.prep.working", { disk: prepShown });
        dialog.text = "";
        dialog.buttons = [];
        dialog.initialItem = null;
        dialog.prompts = [];
        dialog.backAction = () => {};          // it cannot be stopped half way
        Nav.feedback("confirm");
        dialog.focusDefault();
        owneetd.post("/v1/disks/prepare", { disk: d.path, size: d.size, serial: d.serial, name: prepName,
                                            folder: diskGames.gamesFolderName(Tr.language),
                                            erase_windows: prepWindows && prepUnderstood }, (code, data) => {
            if (code === 202 || code === 200)
                return;
            const refused = data && data.error ? data.error.code : "";
            root.prepEnded(refused === "disks.name_taken" || refused === "disks.bad_name" ? "name_taken" : "refused");
        });
    }
    function prepEnded(error) {
        if (dialog.visible && dialog.mode === "prepWorking")
            dialog.close(true);
        if (error === "") {
            Nav.feedback("notify");
            toast.show(Tr.tr("disk.prep.done", { disk: prepName }));
        } else {
            Nav.feedback("error");
            toast.show(Tr.tr(error === "in_use" ? "disk.prep.in_use" : error === "name_taken" ? "disk.name.taken" : "disk.prep.failed",
                             { disk: prepShown, name: prepName }));
        }
        settings.refresh();
    }
    Connections {
        target: owneetd
        function onEvent(type, data) {
            if (type !== "disks.prepare.changed" || !dialog.visible || dialog.mode !== "prepWorking" || !data)
                return;
            if (data.state === "done")
                root.prepEnded("");
            else if (data.state === "failed")
                root.prepEnded(data.error || "failed");
        }
    }

    // ---- Videos and Music (5.6, approved demo design/demos/5.6-videos-and-music.html)
    function openMedia(kind, from) {
        mediaFrom = from || "home";
        mediaKind = kind;
        countUse(kind);
        mediaPage.focusStart();
    }
    // back to where its tile was: the home screen or the Apps section
    function leaveMedia() {
        const key = mediaKind;
        mediaKind = "";
        if (mediaFrom === "apps")
            appsPage.focusApp(key);
        else
            home.focusApp(key);
    }
    // ---- The Apps section (5.7b, approved demo design/demos/5.7b-apps-section.html): every app; "All
    // apps" (the home's sixth place with more than six apps) opens it; B the quick menu, as on the Library
    function openApps() {
        goSection("apps");
    }
    // An app opened from the console counts as a use (Resume, bringing back the open app, does not)
    function countUse(key) {
        const uses = Object.assign({}, appUses);
        uses[key] = (uses[key] || 0) + 1;
        appUses = uses;
    }
    // Removing an app clears its count (once the catalogue is known)
    onWebAppsChanged: {
        if (webApps.length === 0) return;
        const kept = Apps.pruneUses(Apps.fixedOrder(webApps), appUses);
        if (kept) appUses = kept;
    }
    // ---- The player (5.6, approved demo design/demos/5.6-videos-and-music.html): mpv, started by
    // owneetd like a game (POST /v1/player), one game, web app or player at a time. Its display
    // gets the console's texts, palette, fonts and glyphs with each start; what plays comes back
    // as "player.changed". Guide shows the console while it plays (gamescope); B, its end or Close
    // bring the console back, on the list it was opened from.
    property var player: ({ open: false })   // owneetd's: { open, kind, index, path, title, folder, artist, album, position, duration, paused, autoplay, error }
    property real playerAt: 0                 // when `player` arrived (the time goes on from there)
    property real playerNow: 0
    property string playerPicture: ""         // the picture of what plays (its folder's, a song's own)
    property var playerOrigin: null           // the page it was opened from: { kind, state }
    property string playerStopped: ""         // closed because its USB disk was removed: its title
    Timer {                                   // the time of what plays, while the console shows it
        interval: 1000; repeat: true
        running: root.runningPlayer !== null && root.player.open === true && !root.player.paused && root.focusedApp !== "player"
        onTriggered: root.playerNow = Date.now()
    }
    // what the home screen's hero and the pages show of it
    readonly property var nowPlaying: {
        if (!runningPlayer || player.open !== true)
            return null;
        const video = player.kind !== "music";
        const later = player.paused ? 0 : Math.max(0, (playerNow - playerAt) / 1000);
        return {
            path: player.path || "", video: video, title: player.title || runningPlayer.name,
            line: video ? (player.folder || Tr.tr("app.videos"))
                        : [player.artist || Tr.tr("media.unknown_artist"), player.album || ""].filter(s => s !== "").join(" · "),
            position: Math.min(player.duration || 0, (player.position || 0) + later), duration: player.duration || 0,
            picture: playerPicture, seed: video ? ((player.folder || "").split(" › ")[0] || player.title || "") : (player.album || player.title || "")
        };
    }
    function setPlayer(data) {
        const path = data.path || "";
        // a song's own picture, else its folder's (cover.jpg…); a video's folder's
        if (path !== (player.path || "")) {
            const folder = path.substring(0, path.lastIndexOf("/"));
            playerPicture = !path ? "" : (data.kind === "music" ? media.details(path).picture : "")
                                         || media.folder(data.kind === "music" ? "music" : "videos", folder).picture || "";
        }
        player = data;
        playerAt = Date.now();
        playerNow = playerAt;
        // Autoplay switched in the player (Menu): the Videos page and the next start follow
        if (data.open && data.kind === "videos" && data.autoplay !== undefined && data.autoplay !== mediaAutoplay)
            mediaAutoplay = data.autoplay;
        // a language chosen in the player (X, Menu) becomes the preferred one
        if (data.open && data.kind === "videos" && typeof data.audio_language === "string")
            mediaAudioLanguage = data.audio_language;
        if (data.open && data.kind === "videos" && typeof data.subtitles === "string")
            mediaSubtitles = data.subtitles;
    }
    readonly property var playerTexts: ["player.play", "player.pause", "player.seek", "player.prevnext", "prompt.back",
        "prompt.home", "player.hold", "player.state.audio", "player.state.subtitles", "player.off", "media.autoplay",
        "media.on", "media.off", "player.track", "player.forward", "player.backward", "player.start",
        "player.last.video", "player.last.song", "player.audio", "player.subtitles", "player.resumed",
        "player.failed", "media.unknown_artist", "player.next", "player.last_song"]
    // `list`: what plays after it (the rest of its folder, or of the album)
    function playMedia(entry, list, fromStart) {
        // what plays already: back to the player
        if (runningPlayer && player.open && player.path === entry.path) {
            Nav.feedback("launch");
            root.resume(runningPlayer);
            return;
        }
        if ((runningGame || runningWebApp) && owneetd.connected) {     // one at a time
            toast.show(Tr.tr("toast.app.busy", { name: openName() }));
            Nav.feedback("edge");
            return;
        }
        const music = mediaKind === "music";
        const items = list.map(e => {
            const folder = media.trail(e.path.substring(0, e.path.lastIndexOf("/")));
            if (!music)
                return { path: e.path, title: e.name, folder: folder, hue: MediaText.hue(folder.split(" › ")[0] || e.name) };
            const d = media.details(e.path);
            const album = d.album || folder.split(" › ").pop() || "";
            return { path: e.path, title: d.title || e.name, artist: d.artist || "", album: album, hue: MediaText.hue(album || d.title || e.name) };
        });
        const hex = c => "#" + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join("");
        const texts = {};
        playerTexts.forEach(k => texts[k] = Tr.tr(k));
        texts["label.playing"] = Tr.tr("home.playing").toLocaleUpperCase();
        const codes = media.languageCodes();
        const languages = {};
        Object.keys(codes).forEach(k => { const c = codes[k]; if (!(c in languages)) languages[c] = MediaText.language(c); });
        const request = {
            kind: music ? "music" : "videos", items: items, index: Math.max(0, list.findIndex(e => e.path === entry.path)),
            from_start: fromStart === true, autoplay: mediaAutoplay, audio_language: mediaAudioLanguage,
            subtitles: mediaSubtitles, texts: texts, languages: languages, codes: codes,
            look: { bg: hex(Theme.bg), surface: hex(Theme.surface), raised: hex(Theme.raised), line: hex(Theme.line),
                    fg: hex(Theme.fg), muted: hex(Theme.muted), accent: hex(Theme.accent), onAccent: hex(Theme.onAccent),
                    displayFont: Theme.displayFont, textFont: Theme.textFont, textScale: Theme.textScale, glyphs: Theme.glyphs }
        };
        Nav.feedback("launch");
        const origin = { kind: mediaKind, from: mediaFrom, state: mediaPage.saveState() };
        owneetd.post("/v1/player", request, (status, data) => {
            if (status === 201) {
                playerOrigin = origin;
                playerStopped = "";
                setPlayer(data);
                return;
            }
            const code = data && data.error ? data.error.code : "";
            toast.show(code === "apps.game_running" ? Tr.tr("toast.app.busy", { name: openName() }) : Tr.tr("error.player"));
            Nav.feedback("error");
        });
    }
    // Close on the home screen's hero: at once (its position kept), no question
    function closePlayer() {
        const title = nowPlaying ? nowPlaying.title : "";
        closingApps["player"] = true;
        owneetd.post("/v1/apps/player/close", {}, status => {
            if (status >= 300 || status === 0) { toast.show(Tr.tr("error.close")); return; }
            Nav.feedback("confirm");
            if (title !== "") toast.show(Tr.tr("toast.closed", { title: title }));
        });
    }
    // The player has quit: the positions are read again; when it was on screen, the console is
    // back on the list it was opened from, the selection on what played last. A file that could
    // not be played, or its USB disk removed, is said.
    function playerEnded() {
        const last = player;
        const onTop = focusedApp === "player" || focusedApp === "";
        media.refreshPositions();
        if (playerStopped !== "" || (last.path && !media.fileExists(last.path))) {
            toast.show(Tr.tr("toast.usb", { title: playerStopped || last.title || "" }));
        } else if (last.error && last.error === last.path) {
            toast.show(Tr.tr("player.failed", { title: last.title || "" }));
        }
        playerStopped = "";
        const o = playerOrigin;
        playerOrigin = null;
        if (!onTop || !o || modalOpen)
            return;
        if (section !== "home") goSection("home");
        mediaFrom = o.from || "home";
        mediaKind = o.kind;
        mediaPage.restoreState(o.state, last.path || "");
        mediaPage.focusStart();
    }
    // A USB disk removed while the player plays one of its files: the player stops (mpv keeps the
    // video's position as it quits), the console says so when it has ended
    Connections {
        target: media
        function onRevisionChanged() {
            if (!root.runningPlayer || !root.player.open || !root.player.path || media.fileExists(root.player.path))
                return;
            root.playerStopped = root.player.title || "";
            root.closingApps["player"] = true;
            owneetd.post("/v1/apps/player/close", {});
        }
    }
    // Menu on a started video: resume it, or watch it from the start
    function mediaOptions(entry, list) {
        const position = media.details(entry.path).position || 0;
        dialog.game = null;
        dialog.mode = "options";
        dialog.contentWidth = 0;
        dialog.title = entry.name;
        dialog.text = Tr.tr("media.stopped", { t: MediaText.clock(position), d: MediaText.clock(media.details(entry.path).duration) });
        dialog.buttons = [
            { text: Tr.tr("media.resume_from", { t: MediaText.clock(position) }), style: "primary", action: () => { dialog.close(true); root.playMedia(entry, list, false); } },
            { text: Tr.tr("media.from_start"), action: () => { dialog.close(true); root.playMedia(entry, list, true); } }
        ];
        dialog.defaultIndex = 0;
        dialog.open();
    }

    // ---- Optional web apps (5.0.0, approved demo design/demos/5.0.0-optional-apps.html): installed
    // and removed from the home screen's Apps grid. The engine behind them is never named.
    property var catalogApps: []              // owneetd's catalogue: { id, kind, nameKey, icon, installed, busy, sizeMiB }
    // the web apps and programs on their tiles; Steam (kind "store", 5.0.1) on its own tile
    readonly property var webApps: catalogApps.filter(a => a.kind !== "store")
    readonly property var steamApp: catalogApps.find(a => a.kind === "store") || null
    readonly property bool steamInstalled: steamApp === null || steamApp.installed === true
    function refreshCatalog() {
        owneetd.get("/v1/apps/catalog", (status, data) => { if (status === 200) catalogApps = data.apps || []; });
    }
    function catalogChanged(data) {
        catalogApps = data.apps || [];
        const r = data.result;
        if (!r)
            return;
        const app = catalogApps.find(a => a.id === r.id);
        const name = app ? Tr.tr(app.nameKey) : r.id;
        if (r.ok) {
            if (r.action === "install") Nav.feedback("notify");
            toast.show(Tr.tr(r.action === "install" ? "toast.app.installed" : "toast.app.removed", { app: name }));
        } else if (app) {
            Nav.feedback("notify");
            appMessage(Tr.tr("apps.fail.title", { app: name }), Tr.tr("apps.fail.text"), () => root.installApp(app));
        }
    }
    function openWebApp(app) {
        if (app.kind === "store" && app.installed && !app.busy) { openSteam("store"); return; }   // Steam (5.0.1)
        if (app.busy) toast.show(Tr.tr("toast.app.wait"));
        else if (!app.installed) confirmInstall(app);
        else openAfterConsent(app);
    }

    // ---- Google's terms for Widevine (5.4, approved demo design/demos/5.4-widevine-consent.html):
    // asked before a web app opens, the first time and after every Widevine update, one consent per
    // user (owneetd keeps it). "Read the terms" shows Google's live page in the web apps' window,
    // never a copy; B, Guide or its end bring the question back.
    readonly property string termsAddress: "policies.google.com/terms"     // shown, not translated
    property var termsFor: null           // { app, updated }: the question waiting for Google's page
    function openAfterConsent(app) {
        // already open (brought back), or another one open ("close it first"), or a program (the
        // emulation program, 5.0.1), which plays no protected video: nothing to ask
        if (runningGame || runningWebApp || runningPlayer || app.kind === "program") {
            startWebApp(app);
            return;
        }
        owneetd.get("/v1/webapps/widevine", (status, data) => {
            if (status === 200 && data.ask) askWidevine(app, data.updated);
            else startWebApp(app);
        });
    }
    function askWidevine(app, updated) {
        dialog.game = null;
        dialog.mode = "widevine";
        dialog.contentWidth = Theme.px(640);
        dialog.title = Tr.tr(updated ? "widevine.update.title" : "widevine.first.title");
        dialog.text = Tr.tr(updated ? "widevine.update.text" : "widevine.first.text", { app: Tr.tr(app.nameKey) });
        dialog.buttons = [
            { text: Tr.tr("widevine.accept"), style: "primary", action: () => {
                owneetd.post("/v1/webapps/widevine/accept", {}, (status) => {
                    if (status !== 204 && status !== 200) {
                        toast.show(Tr.tr("error.widevine.accept"));
                        return;
                    }
                    dialog.close(true);
                    root.startWebApp(app);
                });
            } },
            { text: Tr.tr("widevine.read"), action: () => { dialog.close(true); root.readWidevineTerms(app, updated); } },
            { text: Tr.tr("widevine.notnow"), action: () => dialog.close() }
        ];
        dialog.defaultIndex = 0;
        dialog.open();
        dialog.prompts = [{ buttons: ["a"], label: Tr.tr("prompt.select") }, { buttons: ["b"], label: Tr.tr("widevine.notnow") }];
    }
    function readWidevineTerms(app, updated) {
        termsFor = { app: app, updated: updated };
        Nav.feedback("launch");
        owneetd.post("/v1/webapps/widevine/terms", { language: Tr.language }, (status, data) => {
            if (status === 204 || status === 200)
                return;
            termsFor = null;
            const code = data && data.error ? data.error.code : "";
            toast.show(Tr.tr(code === "apps.game_running" ? "error.apps.game_running" : "error.apps.open"));
            root.askWidevine(app, updated);
        });
    }
    function closeTerms() {
        if (!termsFor || termsFor.closing || !apps.some(a => a.id === termsAppId))
            return;
        termsFor.closing = true;                 // once: B and Guide may both bring the console back
        owneetd.post("/v1/apps/" + encodeURIComponent(termsAppId) + "/close", {});
    }
    function termsClosed() {
        const t = termsFor;
        termsFor = null;
        if (t)
            askWidevine(t.app, t.updated);
    }
    // Opens an installed web app ([[step-5.1-brave-in-the-os]]): owneetd starts it like a game, or
    // brings it back when it is already open
    function startWebApp(app) {
        const open = runningWebApp !== null && runningWebApp.id === "web:" + app.id;
        if (!open && (runningGame || runningWebApp || runningPlayer)) {
            toast.show(Tr.tr("toast.app.busy", { name: openName() }));
            Nav.feedback("edge");
            return;
        }
        Nav.feedback("launch");
        if (!open)
            toast.show(Tr.tr("toast.app.open", { app: Tr.tr(app.nameKey) }));
        // The extension draws with the console's accent and language (5.2, [[extension-design]])
        const hex = c => "#" + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join("");
        const look = { accent: hex(Theme.accent), language: Tr.language };
        owneetd.post("/v1/apps/catalog/" + encodeURIComponent(app.id) + "/open", look, (status, data) => {
            if (!open && (status === 204 || status === 200 || status === 202))
                countUse("web:" + app.id);        // opened (not brought back): a use (5.7)
            if (status === 204 || status === 200)
                return;
            if (status === 202) {                 // its first opening: Brave first gets Widevine (5.4)
                webPrep.app = app;
                webPrep.start(true);
                return;
            }
            const code = data && data.error ? data.error.code : "";
            if (code === "apps.game_running")
                toast.show(Tr.tr("toast.app.busy", { name: openName() }));
            else if (code === "apps.not_installed" || code === "apps.widevine_consent" || code === "apps.preparing")
                toast.show(Tr.tr("error." + code));
            else
                toast.show(Tr.tr("error.apps.open"));
        });
    }
    // Until the user has accepted Google's terms for Widevine, the confirmation says they come at
    // the first opening (5.4)
    function confirmInstall(app) {
        if (app.kind === "program" || app.kind === "store") {   // the emulation program, Steam (5.0.1): no Widevine
            showInstall(app, false);
            return;
        }
        owneetd.get("/v1/webapps/widevine", (status, data) => root.showInstall(app, status !== 200 || data.ask));
    }
    function showInstall(app, widevineLater) {
        dialog.game = null;
        dialog.mode = "app";
        dialog.contentWidth = widevineLater ? Theme.px(640) : 0;      // room for the notice
        dialog.title = Tr.tr("apps.install.title", { app: Tr.tr(app.nameKey) });
        dialog.text = "";
        const space = [Tr.tr("apps.install.space"), app.sizeMiB > 0 ? Tr.tr("apps.install.space.about", { mb: app.sizeMiB })
                                                                    : Tr.tr("apps.install.space.small")];
        // a program (the emulation program, 5.0.1) needs no internet and plays no protected video; Steam
        // (5.0.1b) needs the internet, and its own first download is its space
        dialog.facts = app.kind === "store" ? [[Tr.tr("apps.install.space"), Tr.tr("steam.install.space")],
                                               [Tr.tr("apps.install.requirements"), Tr.tr("apps.install.internet")]]
                     : app.kind === "program" ? [space] : [
            space,
            [Tr.tr("apps.install.requirements"), Tr.tr("apps.install.internet")],
            [Tr.tr("apps.install.widevine"), Tr.tr("apps.install.widevine.value")]
        ];
        dialog.note = widevineLater ? Tr.tr("apps.install.widevine.later", { app: Tr.tr(app.nameKey) }) : "";
        dialog.buttons = [
            { text: Tr.tr("apps.install"), style: "primary", action: () => { dialog.close(true); root.installApp(app); } },
            { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }
        ];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function installApp(app) {
        owneetd.post("/v1/apps/catalog/" + encodeURIComponent(app.id) + "/install", {}, (status, data) => {
            if (status === 202)
                return;
            const code = data && data.error ? data.error.code : "";
            const name = Tr.tr(app.nameKey);
            if (code === "apps.needs_install")
                appMessage(Tr.tr("apps.ram.title"), Tr.tr("apps.ram.text"));
            else if (code === "apps.no_space")
                appMessage(Tr.tr("apps.disk.title"), Tr.tr("apps.disk.text", { app: name, mb: app.sizeMiB }));
            else if (code === "apps.busy")
                toast.show(Tr.tr("toast.app.wait"));
            else
                appMessage(Tr.tr("apps.fail.title", { app: name }), Tr.tr("apps.fail.text"), () => root.installApp(app));
        });
    }
    // A message about an app, with "Try again" when retry is given
    function appMessage(title, text, retry) {
        dialog.game = null;
        dialog.mode = "appMessage";
        dialog.contentWidth = Theme.px(560);
        dialog.title = title;
        dialog.text = text;
        const ok = { text: Tr.tr("prompt.ok"), style: retry ? "" : "primary", action: () => dialog.close() };
        dialog.buttons = retry ? [{ text: Tr.tr("prompt.retry"), style: "primary", action: () => { dialog.close(true); retry(); } }, ok]
                               : [ok];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function webAppOptions(app) {
        if (app.kind === "store" && apps.some(a => a.id === "steam")) { steamAppOptions(); return; }   // Steam running: Open, Close
        dialog.game = null;
        dialog.mode = "appOptions";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr(app.nameKey);
        dialog.text = "";
        dialog.buttons = app.installed
            ? [{ text: Tr.tr("prompt.open"), style: "primary", action: () => { dialog.close(true); root.openAfterConsent(app); } },
               { text: Tr.tr("apps.remove"), action: () => { dialog.close(true); if (app.kind === "store") root.confirmRemoveSteam(app); else root.confirmRemove(app); } }]
            : [{ text: Tr.tr("apps.install"), style: "primary", action: () => { dialog.close(true); root.confirmInstall(app); } }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    // 5.7d (open item 45, approved demo design/demos/5.7d-apps-close-app.html): Menu on the open app (its tile on
    // the home or in the Apps section, or the home's card): Resume (selected), Close (as the home's Close) and, for
    // a catalogue app, Remove (refused while it is open, as on the demo)
    function openAppOptions(app) {
        if (app.id === "steam") { steamAppOptions(); return; }      // Steam: Open, Close, as on its tile
        const web = app.kind === "webapp" ? webApps.find(w => "web:" + w.id === app.id) || null : null;
        dialog.game = null;
        dialog.mode = "appOptions";
        dialog.contentWidth = 0;
        dialog.title = app.kind === "media" ? Tr.tr(player.kind === "music" ? "app.music" : "app.videos") : web ? Tr.tr(web.nameKey) : app.name;
        dialog.text = "";
        dialog.buttons = (sessionMode === "gamescope" ? [{ text: Tr.tr("home.resume"), style: "primary", action: () => { dialog.close(true); root.resume(app); } }] : [])
            .concat([{ text: Tr.tr("home.closeapp"), style: sessionMode === "gamescope" ? "" : "primary", action: () => { dialog.close(true); root.closeOpenApp(app); } }])
            .concat(web ? [{ text: Tr.tr("apps.remove"), action: () => { dialog.close(true); toast.show(Tr.tr("toast.app.busy", { name: Tr.tr(web.nameKey) })); } }] : []);
        dialog.defaultIndex = 0;
        dialog.open();
    }
    // Close on the home's card, and in the options above: the player at once, a game or web app asks first
    function closeOpenApp(app) {
        if (app.kind === "media") closePlayer(); else if (app.id === "steam") confirmCloseSteam(); else confirmClose(app);
    }
    // 5.0.1 (approved demo 5.0.1b): removing Steam: keep the games (and the saves and the sign-in, owner
    // 2026-11-29), or delete them too after a last question; Cancel selected; never while Steam runs
    function confirmRemoveSteam(app) {
        if (apps.some(a => a.id === "steam")) { toast.show(Tr.tr("toast.app.busy", { name: Tr.tr(app.nameKey) })); return; }
        dialog.game = null;
        dialog.mode = "appRemove";
        dialog.contentWidth = Theme.px(600);
        dialog.title = Tr.tr("apps.remove.title", { app: Tr.tr(app.nameKey) });
        dialog.text = Tr.tr("steam.remove.text");
        dialog.facts = [];
        dialog.note = "";
        dialog.buttons = [
            { text: Tr.tr("steam.remove.keep"), action: () => { dialog.close(true); root.removeSteam(app, false); } },
            { text: Tr.tr("steam.remove.all"), action: () => root.confirmDeleteSteamGames(app) },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }
        ];
        dialog.defaultIndex = 2;
        dialog.open();
    }
    function confirmDeleteSteamGames(app) {
        const st = GameInfo.steam || {};
        const n = (st.games || []).length;
        dialog.title = n > 0 ? Tr.trn("steam.games.title", n, { size: GameInfo.sizeAuto(st.gamesBytes || 0) }) : Tr.tr("steam.games.none.title");
        dialog.text = Tr.tr(n > 0 ? "steam.games.text" : "steam.games.none.text");
        dialog.buttons = [
            { text: Tr.tr("steam.games.go"), action: () => { dialog.close(true); root.removeSteam(app, true); } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }
        ];
        dialog.defaultIndex = 1;
        dialog.focusDefault();
    }
    function removeSteam(app, deleteGames) {
        owneetd.post("/v1/apps/catalog/" + encodeURIComponent(app.id) + "/remove", { deleteGames: deleteGames }, (status, data) => {
            if (status === 202)
                return;
            const code = data && data.error ? data.error.code : "";
            toast.show(code === "apps.open" ? Tr.tr("toast.app.busy", { name: Tr.tr(app.nameKey) })
                     : code === "apps.busy" ? Tr.tr("toast.app.wait") : Tr.tr("error.apps.remove"));
        });
    }
    function confirmRemove(app) {
        dialog.game = null;
        dialog.mode = "appRemove";
        dialog.contentWidth = Theme.px(560);
        dialog.title = Tr.tr("apps.remove.title", { app: Tr.tr(app.nameKey) });
        // a web app's data goes (its login); a program's stays (the emulation program's saves, 5.0.1)
        dialog.text = Tr.tr(app.kind === "program" ? "apps.remove.text.program" : "apps.remove.text");
        dialog.buttons = [
            { text: Tr.tr("apps.remove"), action: () => {
                dialog.close(true);
                owneetd.post("/v1/apps/catalog/" + encodeURIComponent(app.id) + "/remove", {}, (status, data) => {
                    if (status === 202) return;
                    const code = data && data.error ? data.error.code : "";
                    toast.show(Tr.tr(code === "apps.busy" ? "toast.app.wait" : "error.apps.remove"));
                });
            } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }
        ];
        dialog.defaultIndex = 1;             // Cancel first: nothing removed by accident
        dialog.open();
    }

    // ---- Windows games (4.5, approved demo design/demos/4.5-windows-games.html): what they need is
    // downloaded once by owneetd, only once the library has one (POST /v1/windows/needed), while
    // the console is online; its progress in the home screen's notices and Settings → System, a
    // banner when ready. GET /v1/windows and "windows.changed": { state, percent, needed }.
    property var windowsStatus: null
    readonly property bool windowsReady: windowsStatus !== null && windowsStatus.state === "ready"
    readonly property bool hasWindowsGames: games.some(g => GameInfo.isWindows(g)
        || ["inno", "nsis", "msi"].indexOf(GameInfo.installerKind(g)) >= 0)
    onHasWindowsGamesChanged: tellWindowsNeeded()
    function refreshWindows() {
        if (!owneetd.connected) return;
        owneetd.get("/v1/windows", (status, st) => {
            if (status !== 200) return;
            windowsStatus = st;
            tellWindowsNeeded();
        });
    }
    function tellWindowsNeeded() {
        if (hasWindowsGames && owneetd.connected && windowsStatus !== null && !windowsStatus.needed)
            owneetd.post("/v1/windows/needed", {});
    }
    function windowsChanged(st) {
        const before = windowsStatus;
        windowsStatus = st;
        if (before && before.state !== "ready" && st.state === "ready")
            notify({ key: "notices.windows.ready", args: {}, icon: "check", kind: "info" });
        if (dialog.visible && dialog.mode === "windowsWait" && dialog.game) {
            if (st.state === "ready") { const g = dialog.game; dialog.close(true); root.launch(g); }
            else showWindowsNotReady(dialog.game, true);
        }
    }
    function windowsText(st) {           // Settings → System and the home screen's notice
        if (!st) return "";
        if (st.state === "ready") return Tr.tr("windows.ready");
        if (st.state === "downloading") return Tr.tr("windows.getting", { p: st.percent });
        if (st.state === "failed") return Tr.tr("windows.failed");
        return Tr.tr("windows.waiting");
    }
    readonly property var windowsNotices: windowsStatus && windowsStatus.needed && windowsStatus.state !== "ready"
        ? [{ text: windowsStatus.state === "downloading" ? Tr.tr("windows.notice", { p: windowsStatus.percent }) : Tr.tr("windows.notice.wait"),
             game: null }]
        : []
    // A Windows game started before it can: the progress (online), or "connect to the internet"
    function showWindowsNotReady(game, refresh) {
        const st = windowsStatus;
        const offline = !online || !st || st.state === "waiting" || st.state === "failed";
        dialog.game = game;
        dialog.mode = "windowsWait";
        dialog.contentWidth = Theme.px(560);
        if (offline) {
            dialog.title = Tr.tr("windows.off.title", { title: game.title });
            dialog.text = Tr.tr("windows.off.text");
            dialog.buttons = [
                { text: Tr.tr("windows.off.network"), style: "primary", action: () => {
                    dialog.close(true);
                    settings.section = "network";
                    root.goSection("settings");
                } },
                { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
        } else {
            dialog.title = Tr.tr("windows.wait.title");
            dialog.text = Tr.tr(GameInfo.hasInstaller(game) ? "windows.wait.text.install" : "windows.wait.text", { p: st.percent, title: game.title });
            dialog.buttons = [{ text: Tr.tr("prompt.ok"), style: "primary", action: () => dialog.close() }];
        }
        dialog.defaultIndex = 0;
        if (refresh) dialog.focusDefault(); else dialog.open();
    }

    // ---- Installers (4.6, approved demo design/demos/4.6-installers.html): a game with only an
    // installer is installed by owneetd on the console's disk, one at a time, after the console's
    // question with the game's licence ([[games-on-disk]]). GOG's Linux installers show their
    // percentage, Windows installers a moving bar; Windows installers wait for Windows games to be
    // ready. The installed copy replaces the game in the library (the games are read again
    // quietly); Options stop an install or uninstall a game the console installed.
    property var installInfos: ({})           // installer → { need, exact, free, licence }
    function refreshInstalls() {
        if (!owneetd.connected) return;
        owneetd.get("/v1/installs", (status, st) => { if (status === 200) GameInfo.installs = st.installs || []; });
    }
    function inspectInstaller(game, done) {
        const installer = game.extra["disk.installer"];
        owneetd.post("/v1/installs/inspect", { installer: installer, kind: GameInfo.installerKind(game) }, (status, info) => {
            if (status !== 200) {
                if (done) { toast.show(Tr.tr("error.installer")); Nav.feedback("error"); }
                return;
            }
            const infos = Object.assign({}, installInfos);
            infos[installer] = info;
            installInfos = infos;
            if (done) done(info);
        });
    }
    function installStart(game) {
        const s = GameInfo.steamState(game);
        if (s === "unusable") { showInstallUnusable(game); return; }
        if (s !== "none") { showDetails(game); return; }
        if (!owneetd.connected) { toast.show(Tr.tr("error.daemon.unavailable")); Nav.feedback("error"); return; }
        // a Windows installer runs with what Windows games need (4.5)
        if (GameInfo.installerKind(game) !== "sh" && !windowsReady) { showWindowsNotReady(game); return; }
        inspectInstaller(game, info => {
            if (info.free > 0 && info.need > info.free) showInstallSpace(game, info);
            else showInstallAsk(game, info, false);
        });
    }
    function showInstallAsk(game, info, back) {
        dialog.game = game;
        dialog.mode = "installAsk";
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.prompts = dialog.defaultPrompts;
        dialog.backAction = null;
        dialog.title = Tr.tr("installer.ask.title", { title: game.title });
        dialog.text = Tr.tr("installer.ask.text", { size: GameInfo.sizeAuto(info.need), disk: root.installDisk(game) });
        dialog.buttons = [
            { text: Tr.tr("installer.read"), action: () => root.showInstallLicence(game, info) },
            { text: Tr.tr("installer.go"), style: "primary", action: () => { dialog.close(true); root.requestInstall(game); } },
            { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
        dialog.defaultIndex = 1;
        dialog.open(back);
    }
    // [Read]: the licence's text when the console found it (the right stick scrolls it), else
    // where to find it; B goes back to the question
    function showInstallLicence(game, info) {
        const back = () => { Nav.feedback("sheet-close"); root.showInstallAsk(game, info, true); };
        dialog.mode = "licence";
        dialog.licence = info.licence || "";
        dialog.contentWidth = Theme.px(680);
        dialog.title = Tr.tr("installer.licence.title", { title: game.title });
        dialog.text = info.licence ? "" : Tr.tr("installer.licence.missing");
        dialog.prompts = info.licence ? [{ buttons: ["rs"], label: Tr.tr("prompt.scroll") }, { buttons: ["a", "b"], label: Tr.tr("prompt.back") }]
                                      : [{ buttons: ["a", "b"], label: Tr.tr("prompt.back") }];
        dialog.backAction = back;
        dialog.buttons = [{ text: Tr.tr("prompt.back"), style: "primary", action: back }];
        dialog.defaultIndex = 0;
        licenceFlick.contentY = 0;
        dialog.open(true);
    }
    function showInstallSpace(game, info) {
        dialog.game = game;
        dialog.mode = "installSpace";
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.prompts = dialog.defaultPrompts;
        dialog.backAction = null;
        dialog.title = Tr.tr("installer.space.title", { title: game.title });
        dialog.text = Tr.tr("installer.space.text", { title: game.title, size: GameInfo.sizeAuto(info.need), free: GameInfo.sizeAuto(info.free), disk: root.installDisk(game) });
        dialog.buttons = [{ text: Tr.tr("prompt.ok"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function showInstallUnusable(game) {
        dialog.game = game;
        dialog.mode = "installUnusable";
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.prompts = dialog.defaultPrompts;
        dialog.backAction = null;
        dialog.title = Tr.tr("installer.unusable.title", { title: game.title });
        dialog.text = Tr.tr(GameInfo.installerKind(game) === "galaxy" ? "installer.unusable.galaxy" : "installer.unusable.unknown");
        dialog.buttons = [{ text: Tr.tr("prompt.ok"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function requestInstall(game) {
        const req = diskGames.installRequest(game, Tr.language);
        const waiting = (GameInfo.installs || []).length > 0;     // another one in progress: this one waits
        Nav.feedback("launch");
        owneetd.post("/v1/installs", req, (status, data) => {
            if (status === 202) {
                if (waiting) toast.show(Tr.tr("toast.install.queued", { title: game.title }));
                return;
            }
            const code = data && data.error ? data.error.code : "";
            if (code === "installs.no_space") { root.inspectInstaller(game, info => root.showInstallSpace(game, info)); return; }
            toast.show(code === "installs.exists" ? Tr.tr("error.install.exists", { disk: root.diskOf(req.dest) }) : Tr.tr("error.installer"));
            Nav.feedback("error");
        });
    }
    function askStopInstall(game) {
        const inst = GameInfo.install(game);
        if (!inst) return;
        dialog.game = null;
        dialog.mode = "installStop";
        dialog.contentWidth = 0;
        dialog.icon = "";
        dialog.prompts = dialog.defaultPrompts;
        dialog.backAction = null;
        dialog.title = Tr.tr("installer.stop.title", { title: game.title });
        dialog.text = Tr.tr("installer.stop.text");
        dialog.buttons = [
            { text: Tr.tr("installer.stop.go"), style: "primary", action: () => {
                dialog.close(true);
                owneetd.post("/v1/installs/stop", { dest: inst.dest }, status => {
                    toast.show(Tr.tr(status === 204 ? "toast.install.stopped" : "error.installer"));
                });
            } },
            { text: Tr.tr("installer.stop.keep"), action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    // Uninstalling a game the console installed: its folder on the console's disk goes, its
    // installer stays where it is (it can be installed again); its saves in its prefix stay
    function askRemoveInstalled(game) {
        const dir = String(game.extra["disk.dir"]);
        const from = String(game.extra["disk.installed.from"] || "");
        const vol = storage.volumes().find(v => v.key !== "internal" && from.startsWith(v.key + "/"));
        dialog.game = null;
        dialog.mode = "installRemove";
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.prompts = dialog.defaultPrompts;
        dialog.backAction = null;
        dialog.title = Tr.tr("installer.uninstall.title", { title: game.title });
        // 6.8: moved to another disk, or its installer deleted: the text says so
        const size = GameInfo.sizeAuto(diskGames.folderSize(dir));
        const here = GameInfo.diskRoot(game) === "internal" || GameInfo.diskRoot(game) === "";
        // the installer gone too: a Windows or DOS game on a disk inside the console takes its saves
        // and settings with it (owneetd, 6.11, owner 2026-11-12 / 2026-11-17)
        const gameVol = storage.volumes().find(v => v.key !== "internal" && dir.startsWith(v.key + "/"));
        const ownData = (GameInfo.isWindows(game) || game.extra["disk.dos"] === true) && !(gameVol && gameVol.usb);
        dialog.text = root.installerLeft(game) === 0
            ? Tr.tr(ownData ? "installer.uninstall.text.gone.data" : "installer.uninstall.text.gone", { size: size, where: root.diskOf(dir) })
            : here ? Tr.tr("installer.uninstall.text", { size: size, disk: vol ? diskName(vol.key) : diskName("internal") })
            : Tr.tr("installer.uninstall.text.disk", { size: size, where: root.diskOf(dir), disk: vol ? diskName(vol.key) : diskName("internal") });
        dialog.buttons = [
            { text: Tr.tr("uninstall.go"), style: "primary", action: () => {
                dialog.close(true);
                owneetd.post("/v1/installs/uninstall", { dest: dir }, (status, data) => {
                    if (status !== 204) {
                        const code = data && data.error ? data.error.code : "";
                        toast.show(Tr.tr(code === "installs.in_use" ? "error.install.in_use" : "error.installer"));
                        Nav.feedback("error");
                        return;
                    }
                    toast.show(Tr.tr("toast.install.removed", { title: game.title }));
                    root.readGamesQuietly();
                });
            } },
            { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
        dialog.defaultIndex = 1;             // Cancel first: nothing removed by accident
        dialog.open();
    }
    // ---- Games on disk (6.8, approved demo 6.8-games-on-disk): their folder or their installer deleted
    function diskReadOnly(game) {
        const root = GameInfo.emulated(game) ? String(game.extra["emu.root"]) : GameInfo.diskRoot(game);
        if (root === "" || root === "internal")
            return false;
        const v = storage.volumes().find(v => v.key === root);
        return !!v && v.readOnly === true;
    }
    // The disk a game is installed on: its installer's, or the console's own (owner, 2026-11-12)
    function installDisk(game) {
        return root.diskOf(diskGames.installRequest(game, Tr.language).dest);
    }
    function diskOf(path) {
        const v = storage.volumes().find(v => v.key !== "internal" && String(path).startsWith(v.key + "/"));
        return v ? diskName(v.key) : diskName("internal");
    }
    function installerLeft(game) {           // what deleting its installer frees; 0 when it is gone
        const from = String(game.extra["disk.installed.from"] || "");
        return from === "" ? 0 : diskGames.installerSize(from, String(game.extra["disk.dir"]));
    }
    function deleteFailed(data) {
        const code = data && data.error ? data.error.code : "";
        toast.show(Tr.tr(code === "installs.in_use" ? "error.install.in_use" : code === "installs.read_only" ? "error.delete.read_only" : "error.installer"));
        Nav.feedback("error");
    }
    // A game on a disk that the console did not install (ready to start, or only an installer): its folder
    function askDeleteGame(game) {
        const dir = String(game.extra["disk.dir"]);
        dialog.game = null;
        dialog.mode = "installRemove";
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.prompts = dialog.defaultPrompts;
        dialog.backAction = null;
        dialog.title = Tr.tr("installer.uninstall.title", { title: game.title });
        dialog.text = Tr.tr("disk.delete.text", { size: GameInfo.sizeAuto(diskGames.folderSize(dir)), disk: root.diskOf(dir) });
        dialog.buttons = [
            { text: Tr.tr("uninstall.go"), action: () => {
                dialog.close(true);
                owneetd.post("/v1/installs/delete", { dest: dir }, (status, data) => {
                    if (status !== 204) { root.deleteFailed(data); return; }
                    toast.show(Tr.tr("toast.install.removed", { title: game.title }));
                    root.readGamesQuietly();
                });
            } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 1;             // Cancel first: nothing deleted by accident
        dialog.open();
    }
    function askDeleteInstaller(game) {
        const dir = String(game.extra["disk.dir"]);
        const from = String(game.extra["disk.installed.from"] || "");
        dialog.game = null;
        dialog.mode = "installRemove";
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.prompts = dialog.defaultPrompts;
        dialog.backAction = null;
        dialog.title = Tr.tr("disk.delete_installer.title", { title: game.title });
        dialog.text = Tr.tr("disk.delete_installer.text", { title: game.title, size: GameInfo.sizeAuto(root.installerLeft(game)), disk: root.diskOf(from) });
        dialog.buttons = [
            { text: Tr.tr("disk.delete.go"), action: () => {
                dialog.close(true);
                owneetd.post("/v1/installs/delete-installer", { dest: dir }, (status, data) => {
                    if (status !== 204) { root.deleteFailed(data); return; }
                    toast.show(Tr.tr("toast.installer.deleted", { title: game.title }));
                    root.readGamesQuietly();
                });
            } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 1;
        dialog.open();
    }

    // The end of an install: the installed copy replaces the game (read again quietly), a notice
    // says so; or why it stopped
    function installEnded(type, data) {
        if (!data) return;
        if (type === "install.done") {
            notify({ key: "notices.install.ready", args: { name: data.title }, icon: "check", kind: "info", action: "play", game: data.title });
            readGamesQuietly();
        } else if (data.reason === "source_gone") {
            notify({ key: "notices.install.stopped", args: { name: data.title }, icon: "usb", kind: "info" });
        } else if (data.reason === "no_space") {
            notify({ key: "notices.install.space", args: { name: data.title, disk: root.diskOf(data.dest) }, icon: "alert", kind: "attention" });
        } else if (data.reason === "windows") {
            toast.show(Tr.tr("error.install.windows"));
        } else if (data.reason !== "cancelled") {
            notify({ key: "notices.install.failed", args: { name: data.title }, icon: "alert", kind: "attention" });
        }
    }
    // An install or uninstall changes the library at once, also while a game runs (owner,
    // 2026-10-19: the uninstalled game kept its place until the game on screen closed); the
    // reading is quiet and short (the games folders only change)
    // The file manager's windows (6.11): Options (Delete), "it may hold saves" and "Delete …?", with
    // Cancel selected; the answer goes back to it
    function filesAsk(kind, item, answer) {
        dialog.game = null;
        dialog.mode = "files";
        dialog.contentWidth = 0;
        if (kind === "options") {
            dialog.title = item.name;
            dialog.text = "";
            dialog.buttons = [{ text: Tr.tr("files.delete"), style: "primary", action: () => { dialog.close(true); answer(); } }];
            dialog.defaultIndex = 0;
        } else if (kind === "saves") {
            dialog.title = Tr.tr("files.saves.title");
            dialog.text = Tr.tr("files.saves.text", { g: item.game });
            dialog.buttons = [{ text: Tr.tr("files.continue"), action: () => { dialog.close(true); answer(); } },
                              { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
            dialog.defaultIndex = 1;
        } else {
            dialog.title = Tr.tr("files.delete.title", { name: item.name });
            dialog.text = Tr.tr("files.delete.text", { size: item.size, disk: item.disk });
            dialog.buttons = [{ text: Tr.tr("files.delete"), action: () => { dialog.close(true); answer(); } },
                              { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
            dialog.defaultIndex = 1;
        }
        dialog.open();
    }
    function readGamesQuietly() {
        console.log("Installs changed: reading the games again, quietly");
        diskGames.quietReading = true;
        Internal.settings.reloadProviders();
        // and the disks' free space (owner, 2026-11-10: after a move it changed only when the
        // library was shown again)
        library.refreshVolumes();
        appsPage.refreshVolumes();
    }
    // The home screen's notice of the install in progress (and how many wait)
    readonly property var installNotices: {
        const list = GameInfo.installs || [];
        const cur = list.find(i => i.state === "installing");
        if (!cur) return [];
        const text = (cur.total > 0 ? Tr.tr("home.notice.install", { title: cur.title, p: Math.floor(cur.done * 100 / cur.total) })
                                    : Tr.tr(cur.stalled ? "home.notice.install.stalled" : "home.notice.install.written",
                                            { title: cur.title, gb: GameInfo.sizeAuto(cur.done || 0) }))
                     + (list.length > 1 ? "  ·  " + Tr.tr("home.notice.more", { n: list.length - 1 }) : "");
        return [{ text: text, game: games.find(g => g.title === cur.title) || null }];
    }

    // ---- Games on a disk (4.3, approved demo design/demos/4.3-games-on-disk.html)
    // "Which file starts {title}?": every file the console could start, with its folder; the
    // choice is remembered (diskGames) and changed from Options
    function chooseFile(game, thenStart) {
        const files = GameInfo.diskFiles(game);
        dialog.game = game;
        dialog.mode = "chooseFile";
        dialog.files = files;
        dialog.thenStart = thenStart;
        dialog.contentWidth = Theme.px(560);
        dialog.title = Tr.tr("choose.title", { title: game.title });
        dialog.text = Tr.tr("choose.text");
        dialog.buttons = [];
        dialog.initialItem = fileRepeater.itemAt(Math.max(0, files.indexOf(diskGames.chosen(game))));
        dialog.open();
    }
    function fileChosen(file) {
        const game = dialog.game, thenStart = dialog.thenStart;
        if (!diskGames.choose(game, file)) {
            dialog.close();
            return;
        }
        dialog.close(true);
        if (thenStart)
            root.launch(game);
        else
            toast.show(Tr.tr("toast.chosen", { title: game.title, file: file.split("/").pop() }));
    }
    // ---- The user's own emulators (4.9, approved demo design/demos/4.9-users-own-emulators.html): the
    // console asks which emulator, says once that it is not part of OwneetOS, and how it starts
    property var emuTextDone: null
    property bool emuTextLong: false
    function emuName(game, id) {
        const e = emulators.list(game).find(e => e.id === id);
        return e ? e.name : "";
    }
    function emuWindow(mode, title, text, width) {
        dialog.game = null;
        dialog.mode = mode;
        dialog.contentWidth = Theme.px(width || 624);
        dialog.icon = "";
        dialog.title = title;
        dialog.text = text;
        dialog.buttons = [];
        dialog.initialItem = null;
        dialog.backAction = null;
        dialog.prompts = Qt.binding(() => dialog.defaultPrompts);
    }
    function emuRows(title, text, rows, action, back) {
        emuWindow("emuRows", title, text);
        dialog.rows = rows;
        dialog.rowAction = action;
        dialog.backAction = back || null;
        dialog.initialItem = emuRepeater.itemAt(Math.max(0, rows.findIndex(r => r.current)));
        dialog.open(dialog.visible);
    }
    // true: the game can start now; otherwise what is missing is asked, and it starts then
    function emuReady(game) {
        const list = emulators.list(game);
        if (list.length === 0) {
            emuWindow("emuNone", Tr.tr("emu.none.title", { console: GameInfo.source(game) }),
                      Tr.tr("emu.none.text", { folder: emulators.folder(game) }));
            dialog.icon = "controller";
            dialog.buttons = [{ text: Tr.tr("prompt.close"), style: "primary", action: () => dialog.close() }];
            dialog.defaultIndex = 0;
            dialog.open();
            return false;
        }
        const id = emulators.chosen(game);
        if (id === "") { emuChoose(game, true); return false; }
        if (emuOther(game, id)) return false;
        if (!emulators.told(game, id)) {
            emuWindow("emuNotice", Tr.tr("emu.notice.title", { emulator: emuName(game, id) }),
                      Tr.tr("emu.notice.text") + "\n\n" + Tr.tr("emu.notice.controller"));
            dialog.icon = "controller";
            dialog.buttons = [
                { text: Tr.tr("emu.notice.go"), action: () => {
                    emulators.setTold(game, id);
                    dialog.close(true);
                    root.launch(game);
                } },
                { text: Tr.tr("emu.open"), action: () => {
                    emulators.setTold(game, id);
                    dialog.close(true);
                    root.emuOpen(game);
                } },
                { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
            dialog.defaultIndex = 2;             // Cancel: nothing started by accident
            dialog.open();
            return false;
        }
        if (emulators.file(game) === "") {
            emuRows(Tr.tr("choose.title", { title: game.title }), Tr.tr("choose.text"),
                    emulators.files(game).map(f => ({ key: f, title: f.split("/").pop(), detail: "", current: false })),
                    key => { emulators.chooseFile(game, key); dialog.close(true); root.launch(game); });
            return false;
        }
        // a recognised emulator's system file (demo 4.9d): said where it goes when it is not there, installed
        // before the first game when it is
        const sys = emulators.systemFile(game);
        if (sys.needed && !sys.installed) {
            if (sys.found === "") {
                emuWindow("emuNone", Tr.tr("emu.sysfile.title", { emulator: emuName(game, id) }),
                          Tr.tr("emu.sysfile.text", { file: sys.name, folder: emulators.folder(game) }));
                dialog.icon = "controller";
                dialog.buttons = [{ text: Tr.tr("prompt.close"), style: "primary", action: () => dialog.close() }];
                dialog.defaultIndex = 0;
                dialog.open();
                return false;
            }
            if (emuInstalling !== game) {
                emuInstall(game, id);
                return false;
            }
        }
        return emulators.prepare(game, pads.count > 0 ? pads.get(0).name : "");
    }
    // Made for another kind of processor (demo 4.9c): said, not started. The emulator's id, or nothing
    function emuFits(e) { return e.fits !== false; }
    function emuOther(game, id) {
        const e = emulators.list(game).find(e => e.id === id);
        if (!e || emuFits(e)) return false;
        emuWindow("emuNone", Tr.tr("emu.wrong.title", { emulator: e.name }), Tr.tr("emu.wrong.text", { folder: emulators.folder(game) }));
        dialog.icon = "controller";
        dialog.buttons = [{ text: Tr.tr("prompt.close"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open(dialog.visible);
        return true;
    }
    function emuRowsOf(game, id) {
        return emulators.list(game).map(e => ({ key: e.id, title: e.name, detail: emuFits(e) ? "" : Tr.tr("emu.wrong.row"), current: e.id === id }));
    }
    // The system file installed by the emulator itself, by itself, before the game (demo 4.9d)
    property var emuInstalling: null
    readonly property string emuInstallId: "game-emuprep"
    function emuInstall(game, id) {
        if (runningGame || runningWebApp || runningPlayer) return;     // the launch says so, as for any game
        const cmd = emulators.installCommand(game);
        if (!owneetd.connected || !cmd.command) { Nav.feedback("error"); return; }
        Nav.feedback("launch");
        steamPrep.start(false, game.title, false, false);
        steamPrep.title = Tr.tr("emu.prep", { emulator: emuName(game, id) });
        emuInstalling = game;
        owneetd.post("/v1/apps/launch", { id: emuInstallId, name: emuName(game, id), kind: "game", command: cmd.command, workdir: cmd.workdir },
                     status => {
            if (status === 201) return;
            emuInstalling = null;
            steamPrep.title = "";
            steamPrep.close(true);
            toast.show(Tr.tr("error.apps.failed"));
            Nav.feedback("error");
        });
    }
    function emuInstalled() {
        const game = emuInstalling;
        steamPrep.title = "";
        if (!game) return;
        if (emulators.systemFile(game).installed) {
            // once the console knows the installing has ended: "Starting {game}…", the screen still there
            root.refreshApps(() => { emuInstalling = null; root.launch(game); });
            return;
        }
        emuInstalling = null;
        steamPrep.close(true);
        root.emuClosed(game);
    }
    function emuChoose(game, thenStart) {
        const id = emulators.chosen(game);
        emuRows(Tr.tr("emu.choose.title", { console: GameInfo.source(game) }), Tr.tr("choose.text"),
                emuRowsOf(game, id),
                key => {
                    if (root.emuOther(game, key)) return;
                    emulators.choose(game, key);
                    dialog.close(true);
                    if (thenStart) root.launch(game);
                    else toast.show(Tr.tr("emu.chosen", { console: GameInfo.source(game), emulator: emuName(game, key) }));
                });
    }
    // The options of such a game, when there is an emulator
    function emuOptions(game) {
        const list = emulators.list(game), out = [];
        const id = emulators.chosen(game);
        if (list.length > 0)
            out.push({ text: Tr.tr("emu.open"), action: () => { dialog.close(true); root.emuOpen(game); } });
        if (list.length > 1)
            out.push({ text: Tr.tr("emu.choose"), action: () => { dialog.close(true); root.emuChoose(game, false); } });
        if (list.length > 0)
            out.push({ text: Tr.tr("emu.how"), action: () => { dialog.close(true); root.emuHow(game, null); } });
        if (emulators.files(game).length > 1)
            out.push({ text: Tr.tr("options.choose_file"), action: () => { dialog.close(true); root.emuChooseFile(game); } });
        // 4.9b: the whole console moves, emulators and games
        out.push({ text: Tr.tr("emu.move", { console: GameInfo.source(game) }), action: () => {
            dialog.close(true);
            if (moveSheet.running) { toast.show(Tr.tr("move.busy")); return; }   // 6.6e: one copy at a time
            moveSheet.openConsole(game);
        } });
        return out;
    }
    function emuChooseFile(game) {
        const now = emulators.file(game);
        emuRows(Tr.tr("choose.title", { title: game.title }), Tr.tr("choose.text"),
                emulators.files(game).map(f => ({ key: f, title: f.split("/").pop(), detail: "", current: f === now })),
                key => {
                    emulators.chooseFile(game, key);
                    dialog.close();
                    toast.show(Tr.tr("toast.chosen", { title: game.title, file: key.split("/").pop() }));
                });
    }
    // Which emulator the questions are about: the chosen one, asked first when there are several
    function emuWith(game, then) {
        const id = emulators.chosen(game);
        if (id !== "") { then(id); return; }
        emuRows(Tr.tr("emu.choose.title", { console: GameInfo.source(game) }), Tr.tr("choose.text"),
                emuRowsOf(game, ""),
                key => {
                    if (root.emuOther(game, key)) return;
                    emulators.choose(game, key);
                    dialog.close(true);
                    then(key);
                });
    }
    function emuHow(game, back) { emuWith(game, id => root.emuHowFor(game, id, back)); }
    function emuHowFor(game, id, back) {
        const name = emuName(game, id), line = emulators.options(game, id);
        emuRows(Tr.tr("emu.how.title", { emulator: name }), Tr.tr("emu.how.text", { console: GameInfo.source(game) }),
                [{ key: "alone", title: Tr.tr("emu.how.alone"), detail: Tr.tr("emu.how.alone.detail"), current: line === "" },
                 { key: "options", title: Tr.tr("emu.how.options"), detail: line === "" ? Tr.tr("emu.how.options.detail") : Tr.tr("emu.how.now", { options: line }), current: line !== "" }],
                key => {
                    if (key === "alone") { root.emuHowSaved(game, id, "", name); return; }
                    root.emuText(Tr.tr("emu.options.title"), Tr.tr("emu.options.text"), line, true,
                                 text => root.emuHowSaved(game, id, text, name), () => root.emuHowFor(game, id, back));
                }, back);
    }
    function emuHowSaved(game, id, line, name) {
        emulators.setOptions(game, id, line);
        dialog.close();
        toast.show(Tr.tr("emu.how.saved", { emulator: name }));
    }
    function emuText(title, text, value, longText, done, back) {
        emuWindow("emuText", title, text, 660);
        emuTextLong = longText;
        consoleNameInput.text = value;
        emuTextDone = done;
        dialog.initialItem = consoleNameField;
        dialog.open(dialog.visible);
        dialog.backAction = () => { osk.close(true); back(); };
        Qt.callLater(() => { if (dialog.visible && dialog.mode === "emuText") osk.open(consoleNameInput, false); });
    }
    // An emulator closed before it showed anything: what to change is offered
    function emuClosed(game) {
        const id = emulators.chosen(game);
        if (id === "") return;
        emuWindow("emuClosed", Tr.tr("emu.closed.title", { emulator: emuName(game, id) }), Tr.tr("emu.closed.text"));
        dialog.icon = "controller";
        dialog.buttons = [
            { text: Tr.tr("emu.how"), style: "primary", action: () => { dialog.close(true); root.emuHowFor(game, id, () => root.emuClosed(game)); } },
            { text: Tr.tr("emu.open"), action: () => { dialog.close(true); root.emuOpen(game); } },
            { text: Tr.tr("prompt.close"), action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        Nav.feedback("error");
        dialog.open(true);
    }
    // "Open the emulator": by itself, for its own settings, with the controller pointer on by itself for
    // all its windows until it ends (owner, 2026-11-25)
    function emuOpen(game) {
        emuWith(game, id => {
            if (emuOther(game, id)) return;
            if (runningGame || runningWebApp || runningPlayer) {
                toast.show(runningGame ? Tr.tr("error.apps.game_running") : Tr.tr("toast.app.busy", { name: openName() }));
                Nav.feedback("edge");
                return;
            }
            const name = emuName(game, id), cmd = emulators.openCommand(game, id);
            if (!owneetd.connected || !cmd.command) { Nav.feedback("error"); return; }
            pointerHelp(() => {
            Nav.feedback("launch");
            steamPrep.start(false, name, false, true);
            const app = "game-emulator-" + String(Qt.md5(String(game.extra["emu.console"]) + "/" + id)).slice(0, 8);
            owneetd.post("/v1/apps/launch", { id: app, name: name, kind: "game", command: cmd.command, workdir: cmd.workdir }, (status, data) => {
                if (status === 201) { owneetd.post("/v1/pointer", { on: true, app: app, windows: "all" }); return; }
                steamPrep.close(true);
                toast.show(Tr.tr("error.apps.failed"));
                Nav.feedback("error");
            });
            }, Tr.tr("emu.pointer"));
        });
    }
    // "With an emulator of yours": the console's name, the disk, the folders made
    function emuNewName(name) {
        emuText(Tr.tr("emu.name.title"), Tr.tr("emu.name.text"), name, false, text => root.emuNewDisk(text), () => root.showAddGames("emu", true));
    }
    function emuNewDisk(name) {
        const disks = storage.volumes().filter(v => !v.readOnly);
        emuRows(Tr.tr("emu.disk.title"), Tr.tr("emu.disk.text"),
                disks.map(v => ({ key: v.key, title: root.diskName(v.key), detail: Tr.tr("emu.disk.free", { size: GameInfo.sizeAuto(v.free) }), current: false })),
                key => {
                    const made = emulators.create(name, key, Tr.language);
                    if (!made.ok) {
                        Nav.feedback("error");
                        toast.show(Tr.tr("emu.failed"));
                        return;
                    }
                    made.disk = root.diskName(key);
                    emuWindow("emuReady", Tr.tr("emu.ready.title"), Tr.tr("emu.ready.text"), 660);
                    dialog.made = made;
                    dialog.buttons = [{ text: Tr.tr("prompt.close"), style: "primary", action: () => dialog.close() }];
                    dialog.defaultIndex = 0;
                    dialog.open(true);
                }, () => root.emuNewName(name));
    }
    // A disk's name for people: its label, or "Internal disk" for the console's own
    function diskName(root) {
        if (root === "internal")
            return Tr.tr("disk.internal");
        const v = storage.volumes().find(v => v.key === root);
        return v && v.name ? v.name : root.split("/").pop();
    }
    // A disk plugged in or out: its games come and go and a notice says so; disks without a Games
    // folder change nothing, but for a folder "Other" with files (approved demo 5.0.1a: its copy is offered). The games are read again quietly: the interface stays on screen and
    // the games change once the new ones are ready (diskGames.quietReading). While a game runs,
    // the reading waits for the game's end. The notice is kept in the theme's memory, in case
    // something else reads the games again meanwhile and rebuilds the interface.
    property var knownVolumes: []
    property bool disksPending: false
    onRunningGameChanged: if (disksPending && !runningGame) checkDisks()
    function volumeKeys() { return storage.volumes().map(v => v.key).filter(k => k !== "internal"); }
    // Settings → Advanced → "Remove a disk safely" (6.12): why a disk cannot go now ("game": one of its
    // games is open; "copy": a copy to or from it is going on; "" it can); the disks being removed
    // leave without the notice of a disk unplugged (the window's own notice says it)
    property var ejecting: []
    function diskBusy(key) {
        if (runningGame && GameInfo.placeRoot(runningGame) === key)
            return "game";
        if (moveSheet.running && (moveSheet.from === key || moveSheet.to === key))
            return "copy";
        return "";
    }
    function diskEjecting(key, on) {
        ejecting = on ? ejecting.concat([key]) : ejecting.filter(k => k !== key);
    }
    function checkDisks() {
        const now = volumeKeys();
        const plugged = now.filter(k => knownVolumes.indexOf(k) < 0 && (diskGames.hasGames(k) || diskGames.keptFolders(k).length > 0));
        const gone = knownVolumes.filter(k => now.indexOf(k) < 0 && games.some(g => GameInfo.placeRoot(g) === k));
        // a disk removed from Settings → Advanced (6.12): its games go too, without the notice of a disk
        // unplugged (open item 46: they stayed listed when the notice was left out with the reading)
        const unplugged = gone.filter(k => ejecting.indexOf(k) < 0);
        ejecting = ejecting.filter(k => now.indexOf(k) >= 0);
        knownVolumes = now;
        if (plugged.length > 0 || gone.length > 0) {
            const prev = api.memory.has("diskNotice") ? JSON.parse(api.memory.get("diskNotice")) : { plugged: [], unplugged: [] };
            api.memory.set("diskNotice", JSON.stringify({ time: Date.now(), plugged: prev.plugged.concat(plugged),
                                                          unplugged: prev.unplugged.concat(unplugged) }));
            disksPending = true;
        }
        if (!disksPending || runningGame)
            return;
        disksPending = false;
        console.log("Disks changed: reading the games again, quietly");
        // a window about a game of the disk that is gone closes
        if (dialog.visible && dialog.game && gone.indexOf(GameInfo.placeRoot(dialog.game)) >= 0)
            dialog.close(true);
        diskGames.quietReading = true;
        Internal.settings.reloadProviders();
    }
    function diskNotices() {
        if (!api.memory.has("diskNotice"))
            return;
        const d = JSON.parse(api.memory.get("diskNotice"));
        api.memory.unset("diskNotice");
        if (Date.now() - d.time > 600000)
            return;
        d.plugged.forEach(k => {
            const list = games.filter(g => GameInfo.placeRoot(g) === k);
            // 5.0.1a / 6.6f: a disk with only kept folders (Other, videos, music) offers their copy too
            // (no notice of its own when the question cannot come now)
            const other = list.length === 0 && diskGames.keptFolders(k).length > 0;
            if (list.length === 0 && !other)
                return;
            // 6.6, approved demo 6.6: "Play from here / Copy to the console" (the notice when the
            // question cannot come now: another window, or a game on screen)
            // 6.6e: while a copy runs (its window closed) the notice too: one copy at a time
            if (!windowOpen && !firstStart.visible && !installer.visible && !gameOnScreen && d.plugged.length === 1 && !moveSheet.running)
                moveSheet.openPlug(k, list);
            else if (!other)
                notify({ key: "notices.disk.plugged", args: { n: list.length }, icon: "usb", kind: "info" });
        });
        if (d.unplugged.length > 0)
            notify({ key: "notices.disk.unplugged", args: {}, icon: "usb", crossed: true, kind: "info" });
    }
    Connections {
        target: storage
        // the library's disks too, at once (owner, 2026-11-19: an SSD taken out stayed listed
        // until the library was shown again)
        function onVolumesChanged() { root.checkDisks(); root.findCoverPictures(); library.refreshVolumes(); appsPage.refreshVolumes(); }
    }
    Connections {                         // the games read again quietly are ready
        target: api
        function onGamedataReady() {
            root.refreshGames();
            root.diskNotices();
        }
    }

    // ---- Updates from the USB stick (testers, 4.2b): check, install, restart
    property var updateStatus: null
    function checkUpdates() {
        dialog.game = null;
        dialog.mode = "update";
        dialog.contentWidth = Theme.px(520);
        dialog.title = Tr.tr("update.title");
        dialog.text = "";
        dialog.updateBusy = true;
        dialog.updateLines = [];
        dialog.updateNote = Tr.tr("update.checking");
        dialog.buttons = [];
        dialog.open();
        owneetd.post("/v1/update/check", {}, (status, data) => {
            if (status === 202) return;
            const code = data && data.error ? data.error.code : "";
            showUpdate({ state: "failed", message: Tr.tr(code === "update.busy" ? "update.busy" : "update.failed") });
        });
    }
    function showUpdate(st) {
        if (!dialog.visible || dialog.mode !== "update")
            return;
        const lines = (st.packages || []).map(p => p.name + "  " + p.from + "  →  " + p.to);
        const ok = { text: Tr.tr("prompt.ok"), style: "primary", action: () => dialog.close() };
        dialog.updateBusy = st.state === "installing";
        dialog.updateLines = st.state === "available" || st.state === "installing" ? lines : [];
        if (st.state === "available") {
            dialog.updateNote = Tr.tr("update.available");
            dialog.buttons = [
                { text: Tr.tr("update.install"), style: "primary", action: () => {
                    dialog.updateBusy = true;
                    dialog.updateNote = Tr.tr("update.installing");
                    dialog.buttons = [];
                    owneetd.post("/v1/update/apply", {}, (status) => {
                        if (status !== 202) showUpdate({ state: "failed", message: Tr.tr("update.failed") });
                    });
                } },
                { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
            dialog.defaultIndex = 0;
        } else if (st.state === "installing") {
            dialog.updateNote = Tr.tr("update.installing");
            dialog.buttons = [];
        } else if (st.state === "done") {
            Nav.feedback("notify");
            dialog.updateNote = Tr.tr("update.done");
            dialog.buttons = [
                { text: Tr.tr("update.restart"), style: "primary", action: () => {
                    dialog.close(true);
                    root.powerNow("restart");
                } },
                { text: Tr.tr("update.later"), action: () => dialog.close() }];
            dialog.defaultIndex = 0;
        } else {
            if (st.state === "failed") Nav.feedback("error");
            dialog.updateNote = Tr.tr(st.state === "none" ? "update.none" : st.state === "no_stick" ? "update.no_stick"
                                      : st.state === "not_tester" ? "update.not_tester" : "update.failed");
            dialog.buttons = [ok];
            dialog.defaultIndex = 0;
        }
        Qt.callLater(dialog.focusDefault);
    }

    // ---- Updates of an installed OwneetOS (7.1, approved demo design/demos/7.1-updates.html):
    // Settings → System. The console checks by itself (a notification when it finds one), installs
    // only when the player asks, then "Restart now" or "Later"; "Go back to the previous version";
    // "Other versions" (7.1b, VersionsSheet); after going back by itself it says so once.
    // GET /v1/system-update, "system-update.changed".
    property var systemUpdate: null
    property string updateAnnounced: ""        // the version a notification was given for
    property bool updateAsked: false            // "Check for updates" chosen: its answer is shown
    property bool versionsAsked: false          // "Other versions" chosen before the list was there
    property bool updateDetails: false          // the window lists the packages that change
    property bool updateDetailsFocus: false     // Details was just chosen: it keeps the selection
    property string fellBackShown: ""           // the going back by itself already told
    function updateNotes(st) {
        const notes = st.notes || {};
        return notes[Tr.language] || notes.en || "";
    }
    function systemUpdateReceived(st, quiet) {
        const before = systemUpdate;
        systemUpdate = st;
        if (!st || !st.installed)
            return;
        const open = dialog.visible && dialog.mode === "sysUpdate";
        if (st.state === "available" && st.version !== updateAnnounced) {
            updateAnnounced = st.version;           // found by the console: told once per version
            if (!quiet && !updateAsked && !open)
                notify({ key: "upd.notice", args: { v: st.version }, detailKey: "", icon: "download", kind: "info", action: "system" });
        }
        if (st.back === "done") {                   // the previous version starts at the restart
            powerNow("restart");
            return;
        }
        if (st.back === "failed") {
            owneetd.post("/v1/system-update/notice-seen", {});
            updateError("upd.error.back");
            return;
        }
        if (st.rolled_back && st.rolled_back !== fellBackShown && !dialog.visible) {
            fellBackShown = st.rolled_back;
            showFellBack(st);
            return;
        }
        const was = before ? before.state : "";
        if (open) {
            showSystemUpdate(st);
        } else if (!quiet && st.state === "ready" && was !== "ready") {
            notify({ key: "upd.ready", args: { v: st.version }, detailKey: "upd.ready.sub", icon: "download", kind: "info", action: "system" });
        } else if (!quiet && st.state === "failed" && (was === "downloading" || was === "installing") && !dialog.visible) {
            updateError(st.error === "install_failed" ? "upd.error.install" : "upd.error.download");
        }
    }
    // Settings → System's update row: the window for what the console knows, or a check now
    function openSystemUpdate() {
        const st = systemUpdate;
        if (!st) return;
        if (!online) { toast.show(Tr.tr("upd.offline")); return; }
        if (st.state === "ready") { restartForUpdate(); return; }
        updateDetails = false;
        updateDetailsFocus = false;
        if (st.state === "available" || st.state === "downloading" || st.state === "installing") {
            showSystemUpdate(st, true);
            return;
        }
        checkSystemUpdate(false);
    }
    // "Other versions": the list comes with the signed list of releases, downloaded by a check
    function otherVersions() {
        const st = systemUpdate;
        if (!st) return;
        if (!online) { toast.show(Tr.tr("upd.offline")); return; }
        if (st.listed) { versionsSheet.openList(); return; }
        checkSystemUpdate(true);
    }
    // the "Checking…" window; `forVersions`: then the list of versions, not the update found
    function checkSystemUpdate(forVersions) {
        versionsAsked = forVersions;
        updateAsked = true;
        dialog.game = null;
        dialog.mode = "sysUpdate";
        dialog.sysView = "checking";
        dialog.sysPackages = [];
        dialog.sysNotes = "";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("upd.check");
        dialog.text = "";
        dialog.buttons = [];
        dialog.prompts = [{ buttons: ["b"], label: Tr.tr("prompt.back") }];
        dialog.open();
        owneetd.post("/v1/system-update/check", {}, (status, data) => {
            const code = data && data.error ? data.error.code : "";
            if (status === 202 || code === "system_update.busy") return;
            updateAsked = false;
            dialog.close(true);
            updateError("upd.error.download");
        });
    }
    // The window open on the update follows what owneetd says
    function showSystemUpdate(st, opening) {
        const open = dialog.visible && dialog.mode === "sysUpdate";
        if (!open && !opening)
            return;
        const v = { v: st.version, size: GameInfo.sizeAuto(st.size) };
        if (dialog.sysView === "checking" && open) {
            if (st.checking) return;
            updateAsked = false;
            if (versionsAsked) {
                versionsAsked = false;
                dialog.close(true);
                if (st.listed) versionsSheet.openList();
                else if (st.state === "failed" && st.error === "offline") toast.show(Tr.tr("upd.offline"));
                else updateError("upd.error.download");
                return;
            }
            if (st.state !== "available") {
                dialog.close(true);
                if (st.state === "none") toast.show(Tr.tr("upd.uptodate"));
                else if (st.state === "failed" && st.error === "offline") toast.show(Tr.tr("upd.offline"));
                else if (st.state === "failed") updateError("upd.error.download");
                return;
            }
        }
        dialog.game = null;
        dialog.mode = "sysUpdate";
        dialog.contentWidth = 0;
        dialog.icon = "";
        dialog.sysPackages = [];
        dialog.sysNotes = "";
        if (st.state === "available") {
            const details = updateDetails;
            dialog.sysView = "available";
            dialog.contentWidth = Theme.px(details ? 900 : 860);
            dialog.title = Tr.tr("upd.available", v);
            dialog.text = Tr.tr("upd.size", v);
            dialog.sysNotes = updateNotes(st);
            dialog.sysPackages = details ? st.packages : [];
            dialog.buttons = [
                { text: Tr.tr("upd.install"), style: "primary", action: () => {
                    owneetd.post("/v1/system-update/install", {}, (status, data) => {
                        const code = data && data.error ? data.error.code : "";
                        if (status === 202 || code === "system_update.busy") return;
                        dialog.close(true);
                        updateError("upd.error.download");
                    });
                    showSystemUpdate(Object.assign({}, st, { state: "downloading", percent: 0 }));
                } },
                { text: details ? Tr.tr("upd.details.hide") : Tr.tr("upd.details") + " · " + Tr.tr("upd.details.sub"), action: () => {
                    updateDetails = !details;
                    updateDetailsFocus = true;
                    showSystemUpdate(systemUpdate);
                } },
                { text: Tr.tr("upd.later"), action: () => dialog.close() }];
            dialog.defaultIndex = updateDetailsFocus ? 1 : 0;
            dialog.prompts = [{ buttons: ["a"], label: Tr.tr("prompt.select") }, { buttons: ["b"], label: Tr.tr("prompt.back") }]
                .concat(details ? [{ buttons: ["rs"], label: Tr.tr("prompt.scroll") }] : []);
        } else if (st.state === "downloading" || st.state === "installing") {
            const downloading = st.state === "downloading" && st.percent < 100;
            dialog.sysView = "progress";
            dialog.contentWidth = Theme.px(640);
            dialog.title = Tr.tr("upd.available", v);
            dialog.text = "";
            dialog.sysMessage = downloading ? Tr.tr("upd.downloading", { p: st.percent }) : Tr.tr("upd.installing");
            dialog.sysPercent = downloading ? st.percent : 100;
            dialog.buttons = [];
            dialog.prompts = [];
        } else if (st.state === "ready") {
            Nav.feedback("notify");
            dialog.sysView = "ready";
            dialog.contentWidth = Theme.px(640);
            dialog.title = Tr.tr("upd.ready", v);
            dialog.text = Tr.tr("upd.ready.sub");
            dialog.sysNotes = Tr.tr("upd.ready.text");
            dialog.buttons = [
                { text: Tr.tr("upd.restartnow"), style: "primary", action: () => { dialog.close(true); restartForUpdate(); } },
                { text: Tr.tr("upd.later"), action: () => dialog.close() }];
            dialog.defaultIndex = 0;
            dialog.prompts = [{ buttons: ["a"], label: Tr.tr("prompt.select") }, { buttons: ["b"], label: Tr.tr("prompt.back") }];
        } else {
            dialog.close(true);
            if (st.state === "failed")
                updateError(st.error === "install_failed" ? "upd.error.install" : "upd.error.download");
            return;
        }
        if (!dialog.visible) dialog.open();
        else Qt.callLater(dialog.focusDefault);
    }
    function restartForUpdate() {
        powerNow("restart");
    }
    // "Go back to the previous version": Cancel first; the console restarts once it is ready
    function goBackVersion() {
        const st = systemUpdate;
        if (!st || !st.previous) { toast.show(Tr.tr("upd.prev.none")); return; }
        dialog.game = null;
        dialog.mode = "sysUpdateBack";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("upd.prev.confirm", { v: st.previous.version || "—" });
        dialog.text = Tr.tr("upd.prev.text");
        dialog.buttons = [
            { text: Tr.tr("upd.goback"), action: () => {
                dialog.close();
                owneetd.post("/v1/system-update/go-back", {}, status => { if (status !== 202) updateError("upd.error.back"); });
            } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 1;
        dialog.prompts = [{ buttons: ["a"], label: Tr.tr("prompt.select") }, { buttons: ["b"], label: Tr.tr("prompt.cancel") }];
        dialog.open();
    }
    function showFellBack(st) {
        dialog.game = null;
        dialog.mode = "sysUpdateBack";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("upd.fellback");
        dialog.text = Tr.tr("upd.fellback.text", { v: st.current });
        dialog.buttons = [{ text: Tr.tr("prompt.ok"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.prompts = [{ buttons: ["a"], label: Tr.tr("prompt.ok") }];
        dialog.open();
        owneetd.post("/v1/system-update/notice-seen", {});
    }
    function updateError(key) {
        Nav.feedback("error");
        dialog.game = null;
        dialog.mode = "sysUpdateError";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("update.title");
        dialog.text = Tr.tr(key);
        dialog.buttons = [{ text: Tr.tr("prompt.ok"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open(true);
    }

    // ---- Steam (4.2, 4.2c): its store, installing and uninstalling; owneetd starts Steam when
    // needed. Steam's window shows only for its store and its confirmations.
    function openSteam(page) {
        // 5.0.1: Steam not installed: its install question first (or "wait" while it installs)
        if (!steamInstalled) { if (steamApp.busy) toast.show(Tr.tr("toast.app.wait")); else confirmInstall(steamApp); return; }
        if (steamOffline(page === "store" ? "store" : "play")) return;
        withSteamNotice(() => {
            if (page === "store") {
                root.storeVisited = true;
                root.countUse("store");          // a use of the store's tile (5.7)
            }
            if (page === "storage") Nav.feedback("launch");     // an app opens, as from its tile
            steamRequest({ open: page }, null);
        });
    }
    // Asks owneetd; Steam starts if needed (its first start: "Preparing Steam")
    function steamRequest(body, done) {
        if (!owneetd.connected) {
            toast.show(Tr.tr("error.daemon.unavailable"));
            Nav.feedback("error");
            return;
        }
        owneetd.get("/v1/steam", (status, st) => {
            if (status !== 200 || !st.installed) {
                toast.show(Tr.tr("error.apps.unavailable"));
                Nav.feedback("error");
                return;
            }
            if (!st.allowed) {
                root.showSteamNeedsInstall();
                return;
            }
            Nav.feedback("launch");
            owneetd.post("/v1/steam", Object.assign({ language: Tr.language }, body), (status2, data) => {
                if (status2 === 202) {
                    if (!st.running) steamPrep.start(!st.prepared, "");
                    if (done) done();
                    return;
                }
                const code = data && data.error ? data.error.code : "";
                if (code === "steam.needs_install") { root.showSteamNeedsInstall(); return; }
                toast.show(Tr.tr(code && Tr.tr("error." + code) !== "error." + code ? "error." + code : "error.apps.failed"));
                Nav.feedback("error");
            });
        });
    }
    // Without internet, what needs it stops here with a clear message (owner, 2026-10-14):
    // installing, the store, and Steam's first start or sign-in ("play" when Steam is ready
    // needs nothing). True when blocked.
    function steamOffline(kind) {
        if (online)
            return false;
        const st = GameInfo.steam;
        const ready = st !== null && st.prepared && st.account;
        if (kind === "play" && ready)
            return false;
        if (kind === "play" || (kind === "store" && !ready))
            kind = "first";
        dialog.game = null;
        dialog.mode = "offline";
        dialog.contentWidth = 0;
        dialog.icon = "wifi";
        dialog.iconCrossed = true;
        dialog.iconAttention = true;
        dialog.title = Tr.tr("offline.title");
        dialog.text = Tr.tr("offline." + kind);
        dialog.buttons = [
            { text: Tr.tr("offline.network"), style: "primary", action: () => {
                dialog.close(true);
                settings.section = "network";
                root.goSection("settings");
            } },
            { text: Tr.tr("prompt.close"), action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        Nav.feedback("error");
        dialog.open(true);
        return true;
    }
    // Before Steam's window (installing, uninstalling, the store), on PCs where it may show display
    // errors (NVIDIA's driver) only: that they are harmless; every time until "Don't show again"
    // (owner, 2026-10-14). Since Steam's window is readable there (repaint overlay, 2026-10-15) it
    // no longer says what to press (owner, 2026-10-15).
    function withSteamNotice(next) {
        withSteamReturn(() => nvidiaNotice(next));
    }
    // How to come back from Steam (owner, 2026-10-15): at the first time Steam's window opens
    // after each start of the console, until "Don't show again". Hold Home comes back; a Steam
    // page that keeps loading is left by holding Home and closing Steam (Menu on its tile).
    function withSteamReturn(next) {
        if (api.memory.has("steamReturnNoticeHidden") || !systemInfo.onceThisBoot("steam-return-notice")) {
            next();
            return;
        }
        dialog.game = null;
        dialog.mode = "steamReturn";
        dialog.contentWidth = 0;
        dialog.icon = "controller";
        dialog.title = Tr.tr("steam.return.title");
        dialog.text = Tr.tr("steam.return.text");
        noticeNever.checked = false;
        dialog.buttons = [
            { text: Tr.tr("steam.notice.go"), style: "primary", action: () => {
                if (noticeNever.checked) api.memory.set("steamReturnNoticeHidden", true);
                dialog.close(true);
                next();
            } },
            { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function nvidiaNotice(next) {
        const nvidia = GameInfo.steam !== null && GameInfo.steam.nvidia;
        if (!nvidia || api.memory.has("steamConfirmNoticeHidden")) {
            next();
            return;
        }
        dialog.game = null;
        dialog.mode = "steamNotice";
        dialog.contentWidth = 0;
        dialog.icon = "warning";
        dialog.title = Tr.tr("steam.notice.title");
        dialog.text = Tr.tr("steam.notice.text");
        noticeNever.checked = false;
        dialog.buttons = [
            { text: Tr.tr("steam.notice.go"), style: "primary", action: () => {
                if (noticeNever.checked) api.memory.set("steamConfirmNoticeHidden", true);
                dialog.close(true);
                next();
            } },
            { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    // A licence agreement Steam asks to accept at the first start (owner, 2026-10-14): Steam's
    // window may not be readable, and its selection starts on "Decline". The console shows the
    // agreement's official address as a code to read on a phone, and what to press; owneetd shows
    // Steam at once for that start (ask). Known from Steam's caches; remembered here once the game
    // has started (it was accepted).
    function agreementPending(game) {
        const id = GameInfo.appid(game);
        return id !== "" && !!game.extra["steam.eula.url"] && !api.memory.has("steamEulaDone." + id);
    }
    function agreementAccepted(appid) {
        const g = steamGame(appid);
        if (g && g.extra["steam.eula.url"] && !api.memory.has("steamEulaDone." + appid))
            api.memory.set("steamEulaDone." + appid, true);
    }
    function showAgreement(game) {
        const id = GameInfo.appid(game);
        dialog.game = null;
        dialog.mode = "agreement";
        // Steam's caches give "http://store.steampowered.com//eula/…": the secure address, one slash
        dialog.agreementUrl = String(game.extra["steam.eula.url"]).replace(/^http:/, "https:").replace(/([^:\/])\/\/+/g, "$1/");
        dialog.contentWidth = Theme.px(560);
        dialog.icon = "";
        dialog.title = Tr.tr("eula.title", { title: game.title });
        dialog.text = Tr.tr("eula.text");
        dialog.buttons = [
            { text: Tr.tr("steam.notice.go"), style: "primary", action: () => {
                dialog.close(true);
                root.withSteamReturn(() => owneetd.post("/v1/steam", { ask: id }, () => root.launch(game, true)));
            } },
            { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    // A Steam game whose Linux version does not start (4.5, approved demo): owneetd read Steam's
    // "missing program" and kept Steam's error hidden. Try: owneetd closes Steam, sets the game's
    // version for Windows and starts it again; "Starting …" stays meanwhile
    function askWindowsVersion(appid) {
        const game = steamGame(appid);
        const title = game ? game.title : "Steam";
        steamPrep.close(true);
        dialog.game = null;
        dialog.mode = "steamBroken";
        dialog.contentWidth = 0;
        dialog.icon = "";
        dialog.title = Tr.tr("steam.broken.title", { title: title });
        dialog.text = Tr.tr("steam.broken.text");
        dialog.buttons = [
            { text: Tr.tr("steam.broken.try"), style: "primary", action: () => {
                dialog.close(true);
                Nav.feedback("launch");
                steamPrep.start(false, title);
                steamPrep.steamRestart = true;
                owneetd.post("/v1/steam", { windows: appid, name: title, language: Tr.language }, status => {
                    if (status === 202) return;
                    steamPrep.close(true);
                    toast.show(Tr.tr("error.apps.failed"));
                    Nav.feedback("error");
                });
            } },
            { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    // A Steam game Steam calls unsupported on SteamOS (4.8, approved demo): said before the install,
    // in place of its question, or before the first start, once per game; never a block: Steam's
    // rating can be old or wrong. Steam's reason, and the month of its check when known.
    function mayNotWork(game) { return GameInfo.isSteam(game) && !!game.extra["steam.unsupported"]; }
    function warningPending(game) { return mayNotWork(game) && !api.memory.has("compatWarned." + GameInfo.appid(game)); }
    function warningMonth(game) {               // "november 2024", "" when not known
        const m = String(game.extra["steam.unsupported.month"] || "").split("-");
        return m.length === 2 ? new Date(+m[0], +m[1] - 1, 1).toLocaleDateString(Qt.locale(Tr.language), Tr.tr("compat.month")) : "";
    }
    function showWarning(game, goText, go) {
        const month = warningMonth(game);
        dialog.game = null;
        dialog.mode = "compat";
        dialog.contentWidth = Theme.px(624);
        dialog.icon = "warning";
        dialog.iconPlain = true;
        dialog.title = Tr.tr("compat.title", { title: game.title });
        dialog.text = Tr.tr(game.extra["steam.unsupported"] === "anticheat" ? "compat.anticheat" : "compat.other");
        dialog.compatDate = month !== "" ? Tr.tr("compat.date", { date: month }) : "";
        dialog.buttons = [
            { text: Tr.tr(goText), action: () => {
                api.memory.set("compatWarned." + GameInfo.appid(game), true);
                dialog.close(true);
                go();
            } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 1;             // Cancel: nothing installed or started by accident
        dialog.open();
    }
    function installSteam(game) {
        const id = GameInfo.appid(game);
        root.withSteamNotice(() => root.steamRequest({ install: id }, () => {
            const asked = Object.assign({}, root.steamAsked);
            asked[id] = { title: game.title, kind: "install" };
            root.steamAsked = asked;
        }));
    }
    function askInstall(game) {
        if (steamOffline("install")) return;
        if (mayNotWork(game)) { showWarning(game, "compat.install", () => root.installSteam(game)); return; }
        dialog.game = null;
        dialog.mode = "install";
        dialog.contentWidth = 0;
        dialog.icon = "download";
        dialog.title = Tr.tr("install.title", { title: game.title });
        dialog.text = Tr.tr("install.text");
        dialog.buttons = [
            { text: Tr.tr("install.go"), style: "primary", action: () => {
                dialog.close(true);
                root.installSteam(game);
            } },
            { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    // Uninstalling, and cancelling a download: Steam's steam://uninstall, after the console asks
    function askUninstall(game, cancelling) {
        const id = GameInfo.appid(game);
        const k = cancelling ? "cancelinst" : "uninstall";
        dialog.game = null;
        dialog.mode = "uninstall";
        dialog.contentWidth = 0;
        dialog.icon = "trash";
        dialog.title = Tr.tr(k + ".title", { title: game.title });
        dialog.text = Tr.tr(k + ".text");
        dialog.buttons = [
            { text: Tr.tr(k + ".go"), action: () => {
                dialog.close(true);
                root.withSteamNotice(() => root.steamRequest({ uninstall: id }, () => {
                    const asked = Object.assign({}, root.steamAsked);
                    asked[id] = { title: game.title, kind: cancelling ? "cancel" : "uninstall" };
                    root.steamAsked = asked;
                }));
            } },
            { text: Tr.tr(cancelling ? "cancelinst.keep" : "prompt.cancel"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 1;             // keep it: nothing removed by accident
        dialog.open();
    }
    // The live system keeps Steam's files in RAM: with less than 12 GB, install first
    function showSteamNeedsInstall() {
        dialog.game = null;
        dialog.mode = "steamInstall";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("steam.install.title");
        dialog.text = Tr.tr("steam.install.text");
        dialog.buttons = [{ text: Tr.tr("prompt.ok"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        Nav.feedback("error");
        dialog.open(true);
    }
    // Closing Steam from the console (owner, 2026-10-15): Menu on the Steam tile of the home screen
    // while Steam runs, also to leave a Steam page that never finishes loading. Downloads stop; a
    // Steam game running closes too. Cancel first.
    // 5.7d (open item 45): Menu on Steam's tile while Steam runs: its options, Open (selected) and Close (the
    // question below); Steam may run hidden, so the first one opens it, as A does
    function steamAppOptions() {
        dialog.game = null;
        dialog.mode = "appOptions";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("app.store");
        dialog.text = "";
        dialog.buttons = [{ text: Tr.tr("prompt.open"), style: "primary", action: () => { dialog.close(true); root.openSteam("store"); } },
                          { text: Tr.tr("home.closeapp"), action: () => { dialog.close(true); root.confirmCloseSteam(); } }];
        dialog.defaultIndex = 0;
        dialog.open();
    }
    function confirmCloseSteam() {
        const game = runningGame && String(runningGame.id).startsWith("steam:") ? runningGame : null;
        dialog.game = null;
        dialog.mode = "closeSteam";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("steam.close.title");
        dialog.text = Tr.tr("steam.close.text") + (game ? "\n\n" + Tr.tr("steam.close.game", { title: game.name }) : "");
        dialog.buttons = [
            { text: Tr.tr("steam.close.go"), action: () => {
                dialog.close();
                closingApps["steam"] = true;             // closed on purpose: no "closed unexpectedly"
                if (game) closingApps[game.id] = true;
                owneetd.post("/v1/apps/steam/close", {}, (status) => {
                    if (status >= 300 || status === 0) toast.show(Tr.tr("steam.close.failed"));
                });
            } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }
        ];
        dialog.defaultIndex = 1;
        dialog.open();
    }
    // Library → Add games (approved demo 4.2): where games come from
    function showAddGames(selectDisk, quiet) {
        dialog.game = null;
        dialog.mode = "addGames";
        dialog.contentWidth = addChoices.implicitWidth;
        dialog.title = Tr.tr("add.title");
        dialog.text = "";
        dialog.buttons = [];
        dialog.backAction = null;
        dialog.initialItem = addRepeater.itemAt(selectDisk === "emu" ? 2 : selectDisk ? 1 : 0);
        dialog.prompts = Qt.binding(() => dialog.defaultPrompts);
        dialog.open(quiet);
    }
    function addFrom(source) {
        if (source === "steam") {
            dialog.close(true);
            root.openSteam("store");            // owned games are in the library already (4.2c)
        } else if (source === "emu") {
            emuNewName("");
        } else {
            showDiskGuide();
        }
    }
    // Read only: how to put games on a disk; B goes back to the choice
    function showDiskGuide() {
        dialog.mode = "diskGuide";
        dialog.contentWidth = Theme.px(720);
        dialog.title = Tr.tr("disk.title");
        dialog.text = "";
        dialog.initialItem = null;
        dialog.buttons = [{ text: Tr.tr("prompt.back"), style: "primary", action: () => { Nav.feedback("sheet-close"); root.showAddGames(true, true); } }];
        dialog.defaultIndex = 0;
        dialog.prompts = [{ buttons: ["a", "b"], label: Tr.tr("prompt.back") }];
        dialog.backAction = () => root.showAddGames(true, true);
        dialog.focusDefault();
    }

    // ---- Settings windows
    function choose(title, options, current, pick) {   // options: [[value, label]]
        dialog.game = null;
        dialog.mode = "choose";
        dialog.contentWidth = 0;
        dialog.title = title;
        dialog.text = "";
        dialog.buttons = options.map(o => ({ text: o[1], style: o[0] === current ? "primary" : "secondary",
                                             action: () => { dialog.close(); pick(o[0]); } }));
        dialog.defaultIndex = Math.max(0, options.findIndex(o => o[0] === current));
        dialog.open();
    }
    function chooseOutput(outputs, current) {
        choose(Tr.tr("sound.output"), outputs.map(o => [o.id, o.name]), current,
               id => owneetd.put("/v1/audio/output", { id: id }));
    }
    function chooseKeyboard(layouts, current) {
        const same = Tr.tr("language.keyboard.same", { layout: Tr.tr("keyboard." + keyboardFor(Tr.language, layouts)) });
        choose(Tr.tr("language.keyboard"), [["same", same]].concat(layouts.map(l => [l, Tr.tr("keyboard." + l)])), current,
               v => { Theme.keyboardSetting = v; });
    }
    // The on-screen keyboard's layout (owneetd): the chosen one, or the language's
    function keyboardFor(language, layouts) {
        const byLanguage = { en: "us", it: "it", de: "de", fr: "fr", es: "es" };
        const l = byLanguage[language] || "us";
        return !layouts || layouts.indexOf(l) >= 0 ? l : "us";
    }
    function applyKeyboard() {
        if (!loaded) return;
        const layout = Theme.keyboardSetting === "same" ? keyboardFor(Tr.language) : Theme.keyboardSetting;
        owneetd.put("/v1/input/layout", { layout: layout });
    }
    Connections {
        target: i18n
        function onLanguageChanged() { root.applyKeyboard(); }
    }
    // Quick menu → Power options (3.13): Sleep, Restart, Shut down, Cancel (selected first)
    function showPowerOptions() {
        dialog.game = null;
        dialog.mode = "powerOptions";
        dialog.contentWidth = powerChoices.implicitWidth;
        dialog.title = Tr.tr("quick.power");
        dialog.text = runningGame ? Tr.tr("quick.power.game") : "";
        dialog.buttons = [];
        dialog.initialItem = choiceRepeater.itemAt(3);   // Cancel
        dialog.open();
    }
    function power(action) {
        // 6.6e: during a copy of games a shutdown or a restart is confirmed first (owner, 2026-11-10)
        if (moveSheet.running && (action === "shutdown" || action === "restart")) { confirmPower(action); return; }
        quick.close(true);
        dialog.close(true);
        powerNow(action);
    }
    // A shutdown or a restart shows "Shutting down" at once, while owneetd closes the apps (7.6b,
    // approved demo design/demos/7.6b-shutting-down.html); refused, the console goes on
    function powerNow(action) {
        const off = action === "shutdown" || action === "restart";
        if (off) poweringOff.show();
        owneetd.post("/v1/power/" + action, {}, status => {
            if (status >= 300 || status === 0) {
                if (off) poweringOff.hide();
                toast.show(Tr.tr("error.power"));
            }
        });
    }
    function confirmPower(action) {
        dialog.game = null;
        dialog.mode = "power";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("system.power.confirm." + action);
        dialog.text = [runningGame ? Tr.tr("system.power.game") : "",
                       moveSheet.running && action !== "suspend" ? Tr.tr("system.power.copy") : ""].filter(t => t !== "").join(" ");
        dialog.buttons = [
            { text: Tr.tr("system.power." + action), action: () => {
                dialog.close();
                quick.close(true);
                root.powerNow(action);
            } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }
        ];
        dialog.defaultIndex = 1;             // Cancel first
        dialog.open();
    }
    // Network (part 2): connect, with a password when the network needs one; options of a saved
    // network. The password is typed with a keyboard until the on-screen keyboard
    // ([[step-3.10-on-screen-keyboard]]).
    function connectNetwork(net, problem) {
        if (net.security === "enterprise" || net.security === "wep") {
            toast.show(Tr.tr("error.network.unsupported_security"));
            Nav.feedback("error");
            return;
        }
        const needsPassword = net.security !== "open" && (!net.known || problem !== undefined);
        dialog.game = null;
        dialog.mode = "connect";
        dialog.net = net;
        dialog.contentWidth = Theme.px(460);
        dialog.title = net.ssid;
        dialog.text = "";
        dialog.problem = problem ? Tr.tr("error." + problem) : "";
        dialog.needsPassword = needsPassword;
        dialog.connecting = false;
        dialog.prompts = dialog.defaultPrompts;
        passwordInput.text = "";
        showPassword.checked = false;
        if (!needsPassword) {
            if (problem === undefined) Nav.feedback("sheet-open");
            dialog.visible = true;
            startConnect(net, "");
            return;
        }
        dialog.buttons = [
            { text: Tr.tr("network.connect"), style: "primary", action: () => root.startConnect(net, passwordInput.text) },
            { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }
        ];
        dialog.initialItem = passwordField;
        if (problem !== undefined) {         // opened again after a wrong password: no new sound
            dialog.visible = true;
            dialog.focusDefault();
        } else {
            dialog.open();
        }
        // the on-screen keyboard opens by itself under the field (demo 3.10)
        Qt.callLater(() => { if (dialog.visible && dialog.mode === "connect") osk.open(passwordInput, true); });
    }
    function startConnect(net, password) {
        osk.close(true);
        quietNetwork();                          // "Connected to …" comes as a toast
        dialog.connecting = true;
        dialog.problem = "";
        dialog.buttons = [];
        dialog.prompts = [{ buttons: ["b"], label: Tr.tr("prompt.close") }];   // it goes on in the background
        dialog.focusDefault();
        owneetd.post("/v1/network/wifi/connect", { ssid: net.ssid, password: password }, (status, data) => {
            const code = data && data.error ? data.error.code : "";
            const shown = dialog.visible && dialog.mode === "connect" && dialog.net === net;
            if (status === 204 || status === 200) {
                if (shown) dialog.close(true);
                Nav.feedback("notify");
                toast.show(Tr.tr("network.connected_to", { ssid: net.ssid }));
                return;
            }
            Nav.feedback("error");
            const again = ["network.wrong_password", "network.password_required", "network.invalid_password"];
            if (shown && again.indexOf(code) >= 0) {
                connectNetwork(Object.assign({}, net, { known: false }), code);
                return;
            }
            if (shown) dialog.close(true);
            const key = "error." + code;
            toast.show(code && Tr.tr(key) !== key ? Tr.tr(key, { ssid: net.ssid }) : Tr.tr("error.network.connect_failed", { ssid: net.ssid }));
        });
    }
    function networkOptions(net) {
        dialog.game = null;
        dialog.mode = "network";
        dialog.contentWidth = 0;
        dialog.title = net.ssid;
        dialog.text = "";
        const done = status => { if (status >= 300 || status === 0) toast.show(Tr.tr("error.network")); };
        dialog.buttons = (net.connected ? [{ text: Tr.tr("network.disconnect"), action: () => {
            dialog.close();
            root.quietNetwork();
            owneetd.post("/v1/network/wifi/disconnect", {}, done);
        } }] : []).concat([
            { text: Tr.tr("network.forget"), action: () => {
                dialog.close();
                root.quietNetwork();
                owneetd.remove("/v1/network/wifi/" + encodeURIComponent(net.ssid), status => {
                    if (status === 204 || status === 200) toast.show(Tr.tr("network.forgotten", { ssid: net.ssid }));
                    else done(status);
                });
            } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }
        ]);
        dialog.defaultIndex = dialog.buttons.length - 1;      // Cancel first
        dialog.open();
    }

    // Controllers and Bluetooth (part 2). A Bluetooth controller can be turned off (disconnected:
    // it stays known and comes back when turned on) or forgotten; wired and adapter ones are
    // removed by unplugging or turning them off.
    function bluetoothAction(method, address, toastKey, name) {
        quietPads[address.toLowerCase()] = Date.now();     // turned off on purpose: no notification
        const path = "/v1/bluetooth/devices/" + address.toUpperCase();
        const done = status => {
            if (status === 204 || status === 200) toast.show(Tr.tr(toastKey, { name: name }));
            else toast.show(Tr.tr("error.bluetooth"));
        };
        if (method === "forget") owneetd.remove(path, done);
        else owneetd.post(path + "/" + method, {}, done);
    }
    function controllerOptions(pad) {
        dialog.game = null;
        dialog.mode = "controller";
        dialog.contentWidth = 0;
        dialog.title = pad.name;
        // a Bluetooth controller's id is its address
        const address = pad.device ? pad.device.address : /^([0-9a-f]{2}:){5}[0-9a-f]{2}$/i.test(pad.id) ? pad.id : "";
        if (pad.connection !== "bluetooth" || address === "") {
            dialog.text = Tr.tr(pad.connection === "usb" ? "pad.unplug" : pad.connection === "dongle" ? "pad.dongle" : "pad.other");
            dialog.buttons = [{ text: Tr.tr("prompt.ok"), style: "primary", action: () => dialog.close() }];
            dialog.defaultIndex = 0;
            dialog.open();
            return;
        }
        dialog.text = Tr.tr("pad.remove.text");
        dialog.buttons = [
            { text: Tr.tr("pad.off"), action: () => { dialog.close(); root.bluetoothAction("disconnect", address, "pad.turned_off", pad.name); } },
            { text: Tr.tr("pad.forget"), action: () => { dialog.close(); root.bluetoothAction("forget", address, "pad.forgotten", pad.name); } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }
        ];
        dialog.defaultIndex = 2;             // Cancel first
        dialog.open();
    }
    function deviceOptions(device) {
        dialog.game = null;
        dialog.mode = "device";
        dialog.contentWidth = 0;
        dialog.title = device.name;
        dialog.text = "";
        dialog.buttons = (device.connected ? [{ text: Tr.tr("pad.off"), action: () => {
            dialog.close();
            root.bluetoothAction("disconnect", device.address, "pad.turned_off", device.name);
        } }] : []).concat([
            { text: Tr.tr("pad.forget"), action: () => { dialog.close(); root.bluetoothAction("forget", device.address, "pad.forgotten", device.name); } },
            { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }
        ]);
        dialog.defaultIndex = dialog.buttons.length - 1;
        dialog.open();
    }
    // "Pair a new controller": owneetd pairs any gamepad in pairing mode for two minutes, also
    // with a controller already connected; the window closes when one is paired.
    function pairController() {
        dialog.game = null;
        dialog.mode = "pair";
        dialog.contentWidth = Theme.px(922);
        dialog.title = Tr.tr("pair.title");
        dialog.text = "";
        dialog.pairState = "searching";
        dialog.pairName = "";
        dialog.buttons = [{ text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.prompts = pairPrompts;
        dialog.open();
        startPairing();
    }
    readonly property var pairPrompts: [{ buttons: ["a"], label: Tr.tr("prompt.cancel") }, { buttons: ["b"], label: Tr.tr("prompt.back") }]
    function startPairing() {
        dialog.pairState = "searching";
        owneetd.post("/v1/bluetooth/auto-pair", { enabled: true, seconds: 120 }, status => {
            if (status !== 204 && status !== 200 && dialog.visible && dialog.mode === "pair") {
                dialog.close(true);
                Nav.feedback("error");
                toast.show(Tr.tr("error.bluetooth"));
            }
        });
    }
    function pairingEvent(type, data) {
        if (!dialog.visible || dialog.mode !== "pair")
            return;
        if (type === "bluetooth.paired") {
            dialog.close(true);
            Nav.feedback("notify");
            toast.show(Tr.tr("pair.done", { name: data.name || Tr.tr("pair.controller") }));
        } else if (type === "bluetooth.pairing") {
            dialog.pairState = "pairing";
            dialog.pairName = data.name || Tr.tr("pair.controller");
        } else if (type === "bluetooth.pair_failed") {
            Nav.feedback("error");
            dialog.pairState = "failed";
            dialog.pairName = data.name || Tr.tr("pair.controller");
        } else if (type === "bluetooth.auto_pair" && data.enabled === false && dialog.pairState !== "") {
            dialog.pairState = "timeout";            // two minutes without a controller
            dialog.buttons = [
                { text: Tr.tr("pair.again"), style: "primary", action: () => {
                    dialog.buttons = [{ text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }];
                    dialog.prompts = root.pairPrompts;
                    dialog.focusDefault();
                    root.startPairing();
                } },
                { text: Tr.tr("prompt.cancel"), action: () => dialog.close() }
            ];
            dialog.prompts = dialog.defaultPrompts;
            dialog.focusDefault();
        }
    }

    // Display (part 3): the screen, its resolution and refresh rate. Every change asks "Keep this?"
    // and goes back after 15 s without an answer (owneetd keeps the time).
    function chooseDisplay(what, state) {
        const label = s => s.internal ? Tr.tr("display.internal")
                                       : (s.name || Tr.tr("display.screen.unnamed")) + " (" + s.connector + ")";
        const res = m => m.split("@")[0], rate = m => parseInt(m.split("@")[1]);
        const put = (path, body) => owneetd.put(path, body, (status, data) => {
            if (status === 204 || status === 200) return;
            const code = data && data.error ? data.error.code : "";
            if (api.memory.has("displayReturn")) api.memory.unset("displayReturn");   // nothing moved
            Nav.feedback("error");
            toast.show(Tr.tr(code === "display.apps_open" ? "error.display.apps_open" : "error.display"));
        });
        if (what === "screen") {
            const current = (state.screens.find(s => s.active) || {}).id;
            choose(Tr.tr("display.screen"), state.screens.map(s => [s.id, label(s)]), current, id => {
                if (id === current) return;
                // the new screen may stay black while it wakes up: say so first (owner, 2026-10-10)
                const target = state.screens.find(s => s.id === id);
                dialog.game = null;
                dialog.mode = "displayMove";
                dialog.contentWidth = 0;
                dialog.title = Tr.tr("display.move.title", { screen: label(target) });
                dialog.text = Tr.tr("display.move.text");
                dialog.buttons = [
                    { text: Tr.tr("display.move"), action: () => {
                        dialog.close(true);
                        api.memory.set("displayReturn", Date.now());   // back here after the restart
                        put("/v1/display/screen", { id: id });
                    } },
                    { text: Tr.tr("prompt.cancel"), style: "primary", action: () => dialog.close() }
                ];
                dialog.defaultIndex = 1;      // Cancel first
                dialog.open();
            });
            return;
        }
        const modes = state.modes;
        // the resolution in use: the chosen one, or the screen's preferred (listed first)
        const shown = state.mode !== "auto" ? state.mode : modes[0];
        if (what === "resolution") {
            const sizes = [];
            modes.forEach(m => { if (sizes.indexOf(res(m)) < 0) sizes.push(res(m)); });
            const options = [["auto", Tr.tr("display.auto")]].concat(sizes.map(r => [r, r.replace("x", " \u00d7 ")]));
            choose(Tr.tr("display.resolution"), options, state.mode === "auto" ? "auto" : res(state.mode), v => {
                if (v === "auto") { put("/v1/display/mode", { mode: "auto" }); return; }
                // keep the refresh rate when the new resolution has it, else its fastest
                const same = modes.find(m => m === v + "@" + rate(shown));
                const fastest = modes.filter(m => res(m) === v).sort((a, b) => rate(b) - rate(a))[0];
                const mode = same || fastest;
                if (mode !== state.mode) put("/v1/display/mode", { mode: mode });
            });
        } else {
            const rates = modes.filter(m => res(m) === res(shown)).sort((a, b) => rate(b) - rate(a));
            const options = [["auto", Tr.tr("display.auto")]].concat(rates.map(m => [m, rate(m) + " Hz"]));
            choose(Tr.tr("display.rate"), options, state.mode, v => { if (v !== state.mode) put("/v1/display/mode", { mode: v }); });
        }
    }
    // "Keep this screen / resolution?", with the seconds left; B goes back too
    function confirmDisplay(kind, seconds) {
        if (dialog.visible && dialog.mode === "displayConfirm") {
            dialog.deadline = Date.now() + seconds * 1000;
            dialog.seconds = seconds;
            if (!dialog.activeFocus) dialog.focusDefault();
            return;
        }
        if (dialog.visible)
            dialog.close(true);
        dialog.game = null;
        dialog.mode = "displayConfirm";
        dialog.answered = false;
        dialog.deadline = Date.now() + seconds * 1000;
        dialog.seconds = seconds;
        dialog.text = Tr.tr("display.keep.text", { n: seconds });
        dialog.contentWidth = Theme.px(640);   // fixed: the countdown must not resize the window
        dialog.title = Tr.tr("display.keep." + kind);
        dialog.buttons = [
            { text: Tr.tr("display.keep"), style: "primary", action: () => {
                dialog.answered = true;
                dialog.close();
                owneetd.post("/v1/display/confirm", {});
                if (api.memory.has("displayReturn")) api.memory.unset("displayReturn");
            } },
            { text: Tr.tr("display.go_back"), action: () => { dialog.close(); } }   // reverts on close
        ];
        dialog.defaultIndex = 0;
        dialog.prompts = [{ buttons: ["a"], label: Tr.tr("prompt.select") }, { buttons: ["b"], label: Tr.tr("display.go_back") }];
        dialog.open();
    }
    Timer {
        interval: 250; repeat: true
        running: dialog.visible && dialog.mode === "displayConfirm"
        // from the clock: a QML Timer follows the frames drawn, not the real time
        onTriggered: dialog.seconds = Math.max(0, Math.ceil((dialog.deadline - Date.now()) / 1000))
    }
    function displayEvent(type, data) {
        if (type === "display.pending") {
            root.confirmDisplay(data.kind, data.seconds);
        } else if (type === "display.reverted" || type === "display.confirmed") {
            if (dialog.visible && dialog.mode === "displayConfirm") {
                dialog.answered = true;
                dialog.close(true);
            }
            if (type === "display.reverted") toast.show(Tr.tr("display.reverted"));
        }
    }
    function checkDisplayPending() {          // e.g. the console has just moved to another screen
        owneetd.get("/v1/display", (status, data) => {
            if (status === 200 && data.pending) root.confirmDisplay(data.pending.kind, data.pending.seconds);
        });
    }

    function showSort() {
        const sorts = ["recent", "name", "time"];
        dialog.game = null;
        dialog.mode = "sort";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("library.sort.title");
        dialog.text = "";
        dialog.buttons = sorts.map(s => ({ text: Tr.tr("library.sort." + s), style: s === librarySort ? "primary" : "secondary",
                                           action: () => { root.librarySort = s; dialog.close(); } }));
        dialog.defaultIndex = sorts.indexOf(librarySort);
        dialog.open();
    }
    // The Apps section's sort (5.7c), a window as the Library's
    function showAppsSort() {
        dialog.game = null;
        dialog.mode = "sort";
        dialog.contentWidth = 0;
        dialog.title = Tr.tr("library.sort.title");
        dialog.text = "";
        dialog.buttons = Apps.SORTS.map(s => ({ text: Tr.tr("apps.sort." + s), style: s === appsSort ? "primary" : "secondary",
                                                action: () => { root.appsSort = s; dialog.close(); } }));
        dialog.defaultIndex = Apps.SORTS.indexOf(appsSort);
        dialog.open();
    }
    function showDisks(volumes) {
        dialog.game = null;
        dialog.mode = "disks";
        dialog.volumes = volumes;
        dialog.contentWidth = Theme.px(560);
        dialog.title = Tr.tr("disks.title");
        dialog.text = "";
        dialog.buttons = [{ text: Tr.tr("prompt.close"), style: "primary", action: () => dialog.close() }];
        dialog.defaultIndex = 0;
        dialog.open();
    }

    Rectangle {             // also past the display area, to the screen's edges
        anchors { fill: parent; margins: -Theme.bleed }
        color: Theme.bg
    }

    // ---- Top bar: wordmark, sections, controller, clock
    Item {
        id: top
        anchors {
            left: parent.left; right: parent.right; top: parent.top
            leftMargin: Theme.safeX; rightMargin: Theme.safeX; topMargin: Theme.safeTop
        }
        height: Math.max(mark.height, tabs.height)

        Logo {
            id: mark
            anchors.verticalCenter: parent.verticalCenter
        }
        Row {
            id: tabs
            anchors { left: mark.right; leftMargin: Theme.px(36); verticalCenter: parent.verticalCenter }
            spacing: Theme.px(6)
            Glyph { button: "lb"; anchors.verticalCenter: parent.verticalCenter; color: Theme.muted }
            Repeater {
                model: root.sections
                Rectangle {
                    readonly property bool current: modelData === root.section
                    width: tabText.implicitWidth + Theme.px(36)
                    height: tabText.implicitHeight + Theme.px(14)
                    radius: height / 2
                    color: current ? Theme.fg : "transparent"
                    Text {
                        id: tabText
                        anchors.centerIn: parent
                        text: Tr.tr("tab." + modelData)
                        color: parent.current ? Theme.bg : Theme.muted
                        font.family: Theme.textFont
                        font.weight: parent.current ? Font.Medium : Font.Normal
                        font.pixelSize: Theme.fs(14.5)
                    }
                }
            }
            Glyph { button: "rb"; anchors.verticalCenter: parent.verticalCenter; color: Theme.muted }
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: Theme.px(20)
            Rectangle {                    // 6.6e: a copy of games going on: its step and percentage
                visible: moveSheet.running
                anchors.verticalCenter: parent.verticalCenter
                width: jobRow.implicitWidth + Theme.px(20)
                height: jobRow.implicitHeight + Theme.px(8)
                radius: height / 2
                color: Theme.raised
                Row {
                    id: jobRow
                    anchors.centerIn: parent
                    spacing: Theme.px(8)
                    Spinner {
                        visible: !moveSheet.failedNow
                        width: Theme.fs(14); height: width
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Rectangle {            // the copy did not work
                        visible: moveSheet.failedNow
                        width: Theme.fs(14); height: width; radius: width / 2
                        color: Theme.fg
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: Theme.bg
                            font.pixelSize: Theme.fs(10)
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: moveSheet.jobText
                        color: Theme.fg
                        font.family: Theme.textFont
                        font.pixelSize: Theme.fs(14.5)
                    }
                }
            }
            Item {                         // notifications: the bell counts the ones not seen yet
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.fs(20); height: width
                Icon {
                    anchors.fill: parent
                    name: "bell"
                    color: root.unseen > 0 ? Theme.fg : Theme.muted
                }
                Rectangle {
                    visible: root.unseen > 0
                    x: parent.width - width / 2; y: -height / 2 + Theme.px(2)
                    width: Math.max(height, countText.implicitWidth + Theme.px(10)); height: Theme.fs(18)
                    radius: height / 2
                    color: Theme.accent
                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: root.unseen > 9 ? "9+" : root.unseen
                        color: Theme.onAccent
                        font.family: Theme.textFont
                        font.weight: Font.DemiBold
                        font.pixelSize: Theme.fs(11)
                    }
                }
            }
            Row {                          // controller and its battery, when known
                visible: root.padName !== ""
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.px(6)
                // A percentage when the driver gives one, otherwise a level (e.g. Nintendo pads)
                readonly property var battery: {
                    const levels = { full: 1, high: 0.75, normal: 0.5, low: 0.2, critical: 0.08 };
                    for (let i = 0; i < root.controllers.length; i++) {
                        const c = root.controllers[i];
                        if (c.battery !== undefined)
                            return { fill: c.battery / 100, percent: c.battery, low: c.battery <= 15 };
                        if (c.battery_level && levels[c.battery_level] !== undefined)
                            return { fill: levels[c.battery_level], percent: -1, low: c.battery_level === "low" || c.battery_level === "critical" };
                    }
                    return null;
                }
                Icon {
                    name: "controller"
                    color: Theme.muted
                    width: Theme.fs(20); height: width
                    anchors.verticalCenter: parent.verticalCenter
                }
                Icon {
                    visible: parent.battery !== null
                    name: "battery"
                    fill: parent.battery ? parent.battery.fill : 1
                    color: parent.battery && parent.battery.low ? Theme.accent : Theme.muted
                    width: Theme.fs(20); height: width
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    visible: parent.battery !== null && parent.battery.percent >= 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.battery ? parent.battery.percent + "%" : ""
                    color: parent.battery && parent.battery.low ? Theme.accent : Theme.muted
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(14.5)
                }
            }
            Icon {                         // network: Wi-Fi with its signal, cable, or crossed when offline
                readonly property var net: root.network
                readonly property bool wired: net !== null && net.ethernet && net.ethernet.connected
                readonly property bool wifi: net !== null && net.wifi && net.wifi.state === "connected"
                readonly property bool offline: net !== null && net.available !== false && !wired && !wifi
                visible: net !== null
                name: wired || (offline && !(net.wifi && net.wifi.present)) ? "ethernet" : "wifi"
                crossed: offline
                opacity: offline ? 0.7 : 1
                level: wifi && net.wifi.strength !== undefined ? (net.wifi.strength >= 67 ? 3 : net.wifi.strength >= 34 ? 2 : 1) : 3
                color: Theme.muted
                width: Theme.fs(20); height: width
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                id: clock
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.fg
                font.family: Theme.textFont
                font.weight: Font.Medium
                font.pixelSize: Theme.fs(14.5)
                function tick() {
                    const zone = root.timeStatus ? root.timeStatus.zone : "";
                    text = zone !== "" && TimeZones.offsets[zone] !== undefined ? TimeZones.clockAt(zone, Date.now())
                                                                               : Qt.formatTime(new Date(), "hh:mm");
                }
                Connections { target: TimeZones; function onOffsetsChanged() { clock.tick(); } }
                Connections { target: root; function onTimeStatusChanged() { clock.tick(); } }
                Component.onCompleted: tick()
                Timer {
                    interval: 10000; running: true; repeat: true
                    onTriggered: {
                        clock.tick();
                        // Settings → Language shows the date and time too: the same minute as here
                        if (root.section === "settings")
                            owneetd.get("/v1/time", (status, data) => { if (status === 200) root.timeStatus = data; });
                    }
                }
            }
        }
    }

    // ---- Sections
    FocusScope {
        id: pages
        focus: true
        anchors {
            left: parent.left; right: parent.right; top: top.bottom; bottom: prompts.top
            leftMargin: Theme.safeX; rightMargin: Theme.safeX; topMargin: Theme.px(22); bottomMargin: Theme.px(20)
        }
        HomePage {
            id: home
            anchors.fill: parent
            visible: root.section === "home" && root.mediaKind === ""
            live: root.liveSystem
            onInstall: root.openInstaller()
            focus: visible
            onOpenMedia: root.openMedia(kind, "home")
            onOpenApps: root.openApps()
            uses: root.appUses
            games: root.homeGames
            notices: root.steamNotices.concat(root.installNotices).concat(root.windowsNotices)
            onOpenNotice: if (notice.game) root.showDetails(notice.game)
            steamRunning: root.apps.some(a => a.id === "steam")
            onSteamOptions: root.steamAppOptions()
            onLaunch: root.launch(game)
            onDetails: root.showDetails(game)
            onOptions: root.showOptions(game)
            onOpenLibrary: root.goSection("library")
            onHowToAdd: root.showHowToAdd()
            onOpenStore: root.openSteam("store")
            running: root.runningGame || root.runningWebApp || root.runningPlayer || root.runningSteam
            nowPlaying: root.nowPlaying
            playerKind: root.runningPlayer ? (root.player.kind === "music" ? "music" : "videos") : ""
            canResume: root.sessionMode === "gamescope"
            onResume: root.resume(app)
            onCloseApp: root.closeOpenApp(app)
            onOpenAppOptions: root.openAppOptions(app)
            // the pointer is on for the app the card shows: a game, a web app, the player or Steam (open item 62:
            // only a game's was checked, so a web app's card offered "Resume with the pointer" again)
            pointerOn: root.pointerStatus.on === true && running !== null && root.pointerStatus.app === running.id
            onResumeWithPointer: root.resumeWithPointer(app)
            onPointerOff: root.turnPointerOff()
            onNotYet: root.notYet()
            onQuickMenu: quick.openMenu()
            webApps: root.webApps
            steamApp: root.steamApp
            onOpenWebApp: root.openWebApp(app)
            onWebAppOptions: root.webAppOptions(app)
        }
        AppsPage {
            id: appsPage
            anchors.fill: parent
            visible: root.section === "apps" && root.mediaKind === ""
            focus: visible
            webApps: root.webApps
            steamApp: root.steamApp
            running: root.runningGame || root.runningWebApp || root.runningPlayer || root.runningSteam
            playerKind: root.runningPlayer ? (root.player.kind === "music" ? "music" : "videos") : ""
            steamRunning: root.apps.some(a => a.id === "steam")
            onOpenWebApp: root.openWebApp(app)
            onWebAppOptions: root.webAppOptions(app)
            onOpenAppOptions: root.openAppOptions(app)
            onOpenMedia: root.openMedia(kind, "apps")
            onOpenStore: root.openSteam("store")
            onSteamOptions: root.steamAppOptions()
            onLeave: quick.openMenu()
            sort: root.appsSort
            uses: root.appUses
            onChooseSort: root.showAppsSort()
            onOpenDisks: root.showDisks(volumes)
        }
        MediaPage {
            id: mediaPage
            anchors.fill: parent
            visible: (root.section === "home" || root.section === "apps") && root.mediaKind !== ""
            focus: visible
            kind: root.mediaKind || "videos"
            autoplay: root.mediaAutoplay
            playingPath: root.nowPlaying ? root.nowPlaying.path : ""
            playingPosition: root.nowPlaying ? root.nowPlaying.position : 0
            onPlay: root.playMedia(entry, list, fromStart)
            onOptions: root.mediaOptions(entry, list)
            onToggleAutoplay: {
                root.mediaAutoplay = !root.mediaAutoplay;
                Nav.feedback(root.mediaAutoplay ? "toggle-on" : "toggle-off");
                toast.show(Tr.tr(root.mediaAutoplay ? "toast.autoplay.on" : "toast.autoplay.off"));
            }
            onLeave: root.leaveMedia()
        }
        LibraryPage {
            id: library
            anchors.fill: parent
            copying: moveSheet
            visible: root.section === "library"
            focus: visible
            games: root.games
            sort: root.librarySort
            onLaunch: root.launch(game)
            onDetails: root.showDetails(game)
            onOptions: root.showOptions(game)
            onChooseSort: root.showSort()
            onOpenDisks: root.showDisks(volumes)
            onAddGames: root.showAddGames(false)
            onQuickMenu: quick.openMenu()
        }
        SettingsPage {
            id: settings
            anchors.fill: parent
            visible: root.section === "settings"
            live: root.liveSystem
            onInstall: root.openInstaller()
            focus: visible
            onOpenPalettes: palettes.openPicker()
            onAdjustDisplayArea: displayArea.open()
            onOpenFiles: fileManager.open()
            onRemoveDisk: removeSheet.openList()
            onOpenLanguages: languages.openPicker()
            onOpenTimeZones: root.openTimeZones()
            onOpenClock: root.online ? toast.show(Tr.tr("language.time.auto")) : root.openClock()
            time: root.timeStatus
            online: root.online
            onChooseOutput: root.chooseOutput(outputs, current)
            onChooseKeyboard: root.chooseKeyboard(layouts, current)
            onConfirmPower: root.confirmPower(action)
            onOpenCredits: credits.openCredits()
            onNotYet: root.notYet()
            network: root.network
            windowsText: root.windowsStatus && root.windowsStatus.needed ? root.windowsText(root.windowsStatus) : ""
            controllers: root.controllers
            onConnectNetwork: root.connectNetwork(net)
            onNetworkOptions: root.networkOptions(net)
            onControllerOptions: root.controllerOptions(pad)
            onDeviceOptions: root.deviceOptions(device)
            onPairController: root.pairController()
            onFailed: toast.show(Tr.tr(message))
            onChooseDisplay: root.chooseDisplay(what, state)
            updatesFromStick: root.updateStatus !== null && root.updateStatus.tester === true
            onCheckUpdates: root.checkUpdates()
            systemUpdate: root.systemUpdate
            onOpenSystemUpdate: root.openSystemUpdate()
            onGoBackVersion: root.goBackVersion()
            onOtherVersions: root.otherVersions()
            onQuickMenu: quick.openMenu()
            onPrepareDisk: root.prepareDisk(disk, disks, shown)
        }
    }
    // after the first layout; a window already open (e.g. "Keep this screen?") keeps the focus
    Timer { interval: 0; running: true; onTriggered: if (!root.modalOpen) root.page.focusStart() }

    PromptBar {
        id: prompts
        anchors {
            left: parent.left; right: parent.right; bottom: parent.bottom
            leftMargin: Theme.safeX; rightMargin: Theme.safeX; bottomMargin: Theme.safeBottom
        }
        visible: !root.modalOpen
        prompts: root.page.prompts
        globalPrompts: [{ buttons: ["lb", "rb"], label: Tr.tr("prompt.sections") }]
                       .concat(Nav.homePrompt ? [{ buttons: ["guide"], label: Tr.tr("prompt.home") }] : [])
    }


    // ---- Windows
    Dialog {
        id: dialog
        property var game: null
        property string mode: ""
        property var volumes: []
        property var net: null              // connect: the network
        property bool needsPassword: false
        property bool connecting: false
        property string problem: ""         // connect: why the last try failed
        property string pairState: ""       // pair: searching, pairing, failed, timeout
        property string pairName: ""
        property bool answered: false       // displayConfirm: Keep or Go back was chosen
        property bool updateBusy: false     // update: checking or installing
        property var updateLines: []        // update: "name  from  →  to"
        property string updateNote: ""
        property string sysView: ""         // sysUpdate: checking, available, progress, ready (7.1)
        property string sysNotes: ""        // sysUpdate: what's new, or the ready window's note
        property var sysPackages: []        // sysUpdate: the packages that change, when Details is open
        property string sysMessage: ""      // sysUpdate: downloading or installing
        property int sysPercent: 0
        property var facts: []              // app: [label, value] lines
        property string note: ""            // app: Google's terms for Widevine come at the first opening
        property string agreementUrl: ""    // agreement: the licence agreement's address (4.2c)
        property string compatDate: ""      // compat: when Steam checked the game (4.8)
        property string licence: ""         // licence: an installer's licence text (4.6)
        scrollTarget: mode === "licence" && licence !== "" ? licenceFlick
                      : mode === "sysUpdate" && sysPackages.length > 0 ? updateFlick : null
        property string appId: ""           // close: the app it asks about
        property var files: []              // chooseFile: what the game on a disk can start (4.3)
        property bool thenStart: false      // chooseFile: the game starts once chosen
        property var rows: []               // emuRows: [{ key, title, detail, current }] (4.9)
        property var rowAction: null        // emuRows: what A on one does, with its key
        property var made: null             // emuReady: the folders made
        property int seconds: 0             // displayConfirm: until it goes back
        property real deadline: 0
        onSecondsChanged: if (mode === "displayConfirm") text = Tr.tr("display.keep.text", { n: seconds })
        keyboardOpen: osk.visible
        onVisibleChanged: {
            if (visible) return;
            osk.close(true);
            if (mode === "displayConfirm" && !answered) {
                answered = true;
                owneetd.post("/v1/display/revert", {});
            }
            // paired, or given up: no more pairing (owneetd keeps it on while no controller is connected)
            if (mode === "pair" && pairState !== "timeout")
                owneetd.post("/v1/bluetooth/auto-pair", { enabled: false });
            pairState = "";
            if (quick.visible) Qt.callLater(quick.refocus);    // back to the quick menu
            else root.backToPage();
        }
        Column {                          // update: what the stick has, and what is happening (4.2b)
            visible: dialog.mode === "update"
            width: Theme.px(520)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(12)
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.px(10)
                Spinner { visible: dialog.updateBusy; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    width: Math.min(implicitWidth, Theme.px(480))
                    text: dialog.updateNote
                    color: Theme.muted
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(17)
                    wrapMode: Text.Wrap
                }
            }
            Repeater {
                model: dialog.updateLines
                FitText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: Theme.fg
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(14.5)
                }
            }
        }
        Column {                          // sysUpdate: an update of OwneetOS (7.1, demo 7.1-updates)
            visible: dialog.mode === "sysUpdate"
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(12)
            Row {                         // checking, downloading or installing
                visible: dialog.sysView === "checking" || dialog.sysView === "progress"
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.px(10)
                Spinner { anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: dialog.sysView === "checking" ? Tr.tr("upd.checking") : dialog.sysMessage
                    color: Theme.muted
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(17)
                }
            }
            Rectangle {                   // the progress bar
                visible: dialog.sysView === "progress"
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.px(640); height: Theme.px(6)
                radius: height / 2
                color: Theme.raised
                Rectangle {
                    width: parent.width * Math.min(dialog.sysPercent, 100) / 100
                    height: parent.height
                    radius: height / 2
                    color: Theme.accent
                }
            }
            Text {
                visible: dialog.sysView === "progress"
                anchors.horizontalCenter: parent.horizontalCenter
                text: Tr.tr("upd.bg")
                color: Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(14.5)
            }
            Text {                        // "What's new"
                visible: dialog.sysView === "available" && dialog.sysNotes !== ""
                width: notesText.width
                text: Tr.tr("upd.new")
                color: Theme.muted
                font.family: Theme.textFont
                font.weight: Font.Medium
                font.pixelSize: Theme.fs(14.5)
            }
            Text {                        // the release's notes, or the ready window's note
                id: notesText
                visible: (dialog.sysView === "available" || dialog.sysView === "ready") && dialog.sysNotes !== ""
                width: Math.min(implicitWidth, Math.min(dialog.contentWidth, Theme.px(860)))
                text: dialog.sysNotes
                color: dialog.sysView === "ready" ? Theme.muted : Theme.fg
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(17)
                wrapMode: Text.Wrap
            }
            Flickable {                   // Details: the packages that change, scrolled with the right stick
                id: updateFlick
                visible: dialog.sysView === "available" && dialog.sysPackages.length > 0
                width: Theme.px(900)
                height: Math.min(contentHeight, Theme.px(330))
                clip: true
                contentHeight: packagesColumn.height
                boundsBehavior: Flickable.StopAtBounds
                Behavior on contentY { enabled: !Theme.reduceMotion; NumberAnimation { duration: Theme.motionMs; easing.type: Easing.OutCubic } }
                Column {
                    id: packagesColumn
                    width: updateFlick.width
                    spacing: Theme.px(8)
                    Repeater {
                        model: dialog.sysPackages
                        Rectangle {
                            width: packagesColumn.width
                            height: Theme.px(34)
                            radius: Theme.radiusS
                            color: Theme.surface
                            FitText {
                                anchors { left: parent.left; leftMargin: Theme.px(12); right: fromText.left; rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                                text: modelData.name
                                color: Theme.fg
                                font.family: Theme.textFont
                                font.weight: Font.Medium
                                font.pixelSize: Theme.fs(14.5)
                            }
                            FitText {
                                id: fromText
                                x: parent.width - Theme.px(428)
                                width: Theme.px(200)
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.from
                                color: Theme.muted
                                font.family: Theme.textFont
                                font.pixelSize: Theme.fs(14.5)
                            }
                            FitText {
                                x: parent.width - Theme.px(212)
                                width: Theme.px(200)
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.to
                                color: Theme.fg
                                font.family: Theme.textFont
                                font.pixelSize: Theme.fs(14.5)
                            }
                        }
                    }
                }
            }
        }
        Row {                             // addGames: Steam, or games on a disk (demo 4.2)
            id: addChoices
            visible: dialog.mode === "addGames"
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(16)
            Repeater {
                id: addRepeater
                model: [["steam", "store", "add.steam"], ["disk", "usb", "add.disk"], ["emu", "controller", "add.emu"]]
                Rectangle {
                    readonly property bool navigable: true
                    signal activated()
                    onActivated: root.addFrom(modelData[0])
                    width: Theme.px(250)
                    height: Math.max(addColumn.height + Theme.px(36), Theme.px(150))
                    radius: Theme.radiusL
                    color: Theme.surface
                    border.color: Theme.line
                    border.width: Math.max(1, Theme.px(1))
                    Column {
                        id: addColumn
                        anchors { top: parent.top; topMargin: Theme.px(20); horizontalCenter: parent.horizontalCenter }
                        width: parent.width - Theme.px(32)
                        spacing: Theme.px(8)
                        Icon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Theme.fs(32); height: width
                            name: modelData[1]
                            color: Theme.fg
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: Tr.tr(modelData[2])
                            color: Theme.fg
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(17)
                            wrapMode: Text.Wrap
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: Tr.tr(modelData[2] + ".detail")
                            color: Theme.muted
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(12.5)
                            wrapMode: Text.Wrap
                        }
                    }
                    FocusFrame {}
                }
            }
        }
        Column {                          // diskGuide: the Games folder (demo 4.2)
            visible: dialog.mode === "diskGuide"
            width: Theme.px(720)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(14)
            Rectangle {
                width: parent.width
                height: tree.height + Theme.px(28)
                radius: Theme.radiusM
                color: Theme.surface
                border.color: Theme.line
                border.width: Math.max(1, Theme.px(1))
                Column {
                    id: tree
                    x: Theme.px(20); y: Theme.px(14)
                    width: parent.width - Theme.px(40)
                    spacing: Theme.px(3)
                    Repeater {
                        // [depth, name (a label key when it starts with "@"), folder?, comment key]
                        model: [[0, "@disk.tree.root", true, ""], [1, "@disk.tree.games", true, "disk.tree.c.games"],
                                [2, "Celeste/", true, "disk.tree.c.game"], [3, "bin/ …  Celeste", false, "disk.tree.c.any"],
                                [3, "cover.jpg", false, "disk.tree.c.cover"], [2, "Stardew Valley/", true, ""],
                                [3, "setup.exe", false, "disk.tree.c.setup"]]
                        Item {
                            width: tree.width
                            height: Math.max(treeName.implicitHeight, treeNote.implicitHeight)
                            Text {
                                id: treeName
                                x: modelData[0] * Theme.px(18)
                                text: modelData[1].startsWith("@") ? Tr.tr(modelData[1].slice(1)) : modelData[1]
                                color: modelData[2] ? Theme.fg : Theme.muted
                                font.family: Theme.textFont
                                font.weight: modelData[2] ? Font.Medium : Font.Normal
                                font.pixelSize: Theme.fs(14.5)
                            }
                            Text {
                                id: treeNote
                                x: Theme.px(300)
                                width: parent.width - x
                                visible: modelData[3] !== ""
                                text: "← " + Tr.tr(modelData[3])
                                color: Theme.accent
                                font.family: Theme.textFont
                                font.pixelSize: Theme.fs(12.5)
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }
            Repeater {
                model: ["disk.step.plug", "disk.step.find", "disk.step.install", "disk.step.win"]
                Text {
                    width: parent.width
                    text: "•  " + Tr.tr(modelData)
                    color: Theme.fg
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(14.5)
                    wrapMode: Text.Wrap
                }
            }
        }
        Row {                             // powerOptions: four large choices (demo 3.13)
            id: powerChoices
            visible: dialog.mode === "powerOptions"
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(14)
            Repeater {
                id: choiceRepeater
                model: ["suspend", "restart", "shutdown", "cancel"]
                Rectangle {
                    readonly property bool navigable: true
                    signal activated()
                    onActivated: modelData === "cancel" ? dialog.close(true) : root.power(modelData)
                    readonly property string feedbackKind: modelData === "cancel" ? "sheet-close" : "confirm"
                    width: Theme.px(128)
                    height: choiceColumn.height + Theme.px(30)
                    radius: Theme.radiusL
                    color: modelData === "cancel" ? Theme.raised : Theme.surface
                    border.color: Theme.line
                    border.width: Math.max(1, Theme.px(1))
                    Column {
                        id: choiceColumn
                        anchors.centerIn: parent
                        spacing: Theme.px(10)
                        Icon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Theme.fs(30); height: width
                            name: modelData === "shutdown" ? "power" : modelData
                            color: Theme.fg
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Tr.tr(modelData === "cancel" ? "prompt.cancel" : "system.power." + modelData)
                            color: Theme.fg
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(17)
                        }
                    }
                    FocusFrame {}
                }
            }
        }
        Column {                          // app: what installing it takes (5.0.0)
            visible: dialog.mode === "app"
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(6)
            Repeater {
                model: dialog.mode === "app" ? dialog.facts : []
                Row {
                    spacing: Theme.px(18)
                    anchors.horizontalCenter: parent.horizontalCenter
                    Text { text: modelData[0]; color: Theme.muted; font.family: Theme.textFont; font.pixelSize: Theme.fs(14.5) }
                    Text { text: modelData[1]; color: Theme.fg; font.family: Theme.textFont; font.pixelSize: Theme.fs(14.5) }
                }
            }
        }
        Rectangle {                       // app: Google's terms for Widevine come at the first opening (5.4)
            visible: dialog.mode === "app" && dialog.note !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            // never wider than the window's content
            width: Math.min(noteText.implicitWidth + Theme.px(32), parent.width)
            height: noteText.height + Theme.px(24)
            radius: Theme.radiusM
            color: Theme.surface
            border.color: Theme.line
            border.width: Math.max(1, Theme.px(1))
            Text {
                id: noteText
                anchors.centerIn: parent
                width: parent.width - Theme.px(32)
                text: dialog.note
                color: Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(14.5)
                wrapMode: Text.Wrap
            }
        }
        Row {                             // widevine: where Google's terms are (5.4)
            visible: dialog.mode === "widevine"
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(8)
            Text { text: Tr.tr("widevine.terms"); color: Theme.muted; font.family: Theme.textFont; font.pixelSize: Theme.fs(14.5) }
            Text { text: root.termsAddress; color: Theme.fg; font.family: Theme.displayFont; font.weight: Font.Bold; font.pixelSize: Theme.fs(14.5) }
        }
        Text {                            // compat: when Steam checked the game (4.8)
            visible: dialog.mode === "compat" && dialog.compatDate !== ""
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: dialog.compatDate
            color: Theme.muted
            font.family: Theme.textFont
            font.pixelSize: Theme.fs(14.5)
            wrapMode: Text.Wrap
        }
        Column {                          // details: facts about the game (Steam: its download, 4.2c)
            id: factsBox
            visible: dialog.mode === "details" && dialog.game !== null
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(6)
            // a value never wider than the window: a long one (an installer's file name) is
            // shortened in the middle with "…" (owner, 2026-11-10)
            readonly property real labelWidth: {
                let w = 0;
                for (let i = 0; i < factsGrid.children.length; i++)
                    if (factsGrid.children[i].factLabel === true)
                        w = Math.max(w, factsGrid.children[i].implicitWidth);
                return w;
            }
            readonly property real valueMax: Math.max(Theme.px(80), parent.width - labelWidth - factsGrid.columnSpacing)
            Grid {
                id: factsGrid
                anchors.horizontalCenter: parent.horizontalCenter
                columns: 2
                columnSpacing: Theme.px(18)
                rowSpacing: Theme.px(6)
                Repeater {
                    model: dialog.game && dialog.mode === "details" ? root.detailsFacts(dialog.game).reduce((a, f) => a.concat(f), []) : []
                    Text {
                        readonly property bool factLabel: index % 2 === 0
                        width: factLabel ? implicitWidth : Math.min(implicitWidth, factsBox.valueMax)
                        text: modelData
                        color: factLabel ? Theme.muted : Theme.fg
                        font.family: Theme.textFont
                        font.pixelSize: Theme.fs(14.5)
                        elide: Text.ElideMiddle
                    }
                }
            }
            Rectangle {                   // the download's progress
                readonly property string s: dialog.game ? GameInfo.steamState(dialog.game) : ""
                visible: s === "downloading" || s === "updating" || s === "queued" || s === "paused" || s === "preparing"
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.px(420); height: Theme.px(8); radius: height / 2
                color: Theme.raised
                clip: true
                Rectangle {
                    visible: parent.s !== "preparing"
                    width: parent.width * (dialog.game ? GameInfo.progress(dialog.game) : 0) / 100
                    height: parent.height; radius: height / 2
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: Theme.motionMs } }
                }
                Rectangle {               // Steam prepares: no percentage, a piece that keeps moving (as the cover)
                    id: detailsMoving
                    visible: parent.s === "preparing"
                    width: parent.width * 0.35; height: parent.height; radius: height / 2
                    color: Theme.accent
                    NumberAnimation on x {
                        running: detailsMoving.visible && !Theme.reduceMotion
                        from: -detailsMoving.width; to: detailsMoving.parent.width
                        duration: 1400; loops: Animation.Infinite
                    }
                }
            }
            Text {                        // on a disk that is not connected
                visible: dialog.game !== null && GameInfo.steamState(dialog.game) === "away"
                anchors.horizontalCenter: parent.horizontalCenter
                readonly property string disk: dialog.game ? GameInfo.awayDisk(dialog.game) : ""
                text: disk !== "" ? Tr.tr("details.away", { disk: disk }) : Tr.tr("details.away.unnamed")
                color: Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(14.5)
            }
        }
        Column {                          // chooseFile: the files a game on a disk can start (demo 4.3)
            visible: dialog.mode === "chooseFile"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(560)
            spacing: Theme.px(10)
            Repeater {
                id: fileRepeater
                model: dialog.mode === "chooseFile" ? dialog.files : []
                Rectangle {
                    readonly property bool navigable: true
                    readonly property bool current: dialog.game !== null && diskGames.chosen(dialog.game) === modelData
                    signal activated()
                    onActivated: root.fileChosen(modelData)
                    width: parent.width
                    height: fileColumn.height + Theme.px(24)
                    radius: Theme.radiusM
                    color: Theme.surface
                    border.color: current ? Theme.accent : Theme.line
                    border.width: Math.max(1, Theme.px(1))
                    Column {
                        id: fileColumn
                        anchors { left: parent.left; leftMargin: Theme.px(18); right: parent.right; rightMargin: Theme.px(18)
                                  verticalCenter: parent.verticalCenter }
                        spacing: Theme.px(2)
                        Text {
                            width: parent.width
                            text: modelData.split("/").pop()
                            color: Theme.fg
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(17)
                            elide: Text.ElideMiddle
                        }
                        Text {
                            readonly property string folder: modelData.indexOf("/") < 0 ? "" : modelData.slice(0, modelData.lastIndexOf("/"))
                            width: parent.width
                            text: folder === "" ? Tr.tr("choose.file.top") : Tr.tr("choose.file.in", { folder: folder })
                            color: Theme.muted
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(12.5)
                            elide: Text.ElideMiddle
                        }
                    }
                    FocusFrame {}
                }
            }
        }
        Column {                          // emuRows: a choice, one under the other (demo 4.9)
            visible: dialog.mode === "emuRows"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(620)
            spacing: Theme.px(10)
            Repeater {
                id: emuRepeater
                model: dialog.mode === "emuRows" ? dialog.rows : []
                Rectangle {
                    readonly property bool navigable: true
                    signal activated()
                    onActivated: dialog.rowAction(modelData.key)
                    width: parent.width
                    height: emuColumn.height + Theme.px(24)
                    radius: Theme.radiusM
                    color: Theme.surface
                    border.color: modelData.current ? Theme.accent : Theme.line
                    border.width: Math.max(1, Theme.px(1))
                    Column {
                        id: emuColumn
                        anchors { left: parent.left; leftMargin: Theme.px(18); right: parent.right; rightMargin: Theme.px(18)
                                  verticalCenter: parent.verticalCenter }
                        spacing: Theme.px(2)
                        Text {
                            width: parent.width
                            text: modelData.title
                            color: Theme.fg
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(17)
                            elide: Text.ElideMiddle
                        }
                        Text {
                            visible: text !== ""
                            width: parent.width
                            text: modelData.detail || ""
                            color: Theme.muted
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(14.5)
                            wrapMode: Text.Wrap
                        }
                    }
                    FocusFrame {}
                }
            }
        }
        Rectangle {                       // emuReady: the folders made (demo 4.9)
            visible: dialog.mode === "emuReady"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(620)
            height: emuTree.height + Theme.px(32)
            radius: Theme.radiusM
            color: Theme.surface
            border.color: Theme.line
            border.width: Math.max(1, Theme.px(1))
            Column {
                id: emuTree
                anchors { left: parent.left; leftMargin: Theme.px(24); right: parent.right; rightMargin: Theme.px(24); verticalCenter: parent.verticalCenter }
                spacing: Theme.px(6)
                Repeater {
                    model: dialog.mode === "emuReady" && dialog.made
                        ? [[0, dialog.made.disk + " \u203a " + dialog.made.base + " \u203a " + dialog.made.name, ""],
                           [1, dialog.made.emulators, "emu.ready.emulators"], [1, dialog.made.titles, "emu.ready.games"]] : []
                    Row {
                        x: modelData[0] * Theme.px(28)
                        width: emuTree.width - x
                        spacing: Theme.px(10)
                        Icon {
                            id: emuFolder
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theme.fs(18); height: width
                            name: "folder"
                            color: Theme.accent
                        }
                        Column {
                            width: parent.width - emuFolder.width - parent.spacing
                            Text {
                                width: parent.width
                                text: modelData[1]
                                color: Theme.fg
                                font.family: Theme.textFont
                                font.weight: Font.Medium
                                font.pixelSize: Theme.fs(17)
                                elide: Text.ElideMiddle
                            }
                            Text {
                                visible: modelData[2] !== ""
                                width: parent.width
                                text: modelData[2] !== "" ? Tr.tr(modelData[2]) : ""
                                color: Theme.muted
                                font.family: Theme.textFont
                                font.pixelSize: Theme.fs(14.5)
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }
        }
        Rectangle {                       // licence: an installer's licence, scrolled (4.6)
            visible: dialog.mode === "licence" && dialog.licence !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(680); height: Theme.px(300)
            radius: Theme.radiusM
            color: Theme.surface
            border.color: Theme.line
            Flickable {
                id: licenceFlick
                anchors { fill: parent; margins: Theme.px(16) }
                clip: true
                contentHeight: licenceText.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                Behavior on contentY { enabled: !Theme.reduceMotion; NumberAnimation { duration: Theme.motionMs; easing.type: Easing.OutCubic } }
                Text {
                    id: licenceText
                    width: licenceFlick.width
                    text: dialog.mode === "licence" ? dialog.licence : ""
                    textFormat: Text.PlainText
                    color: Theme.fg
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(14.5)
                    wrapMode: Text.Wrap
                }
            }
        }
        Column {                          // agreement: the licence agreement's address, as a code (4.2c)
            visible: dialog.mode === "agreement"
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(8)
            QrCode {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.px(200); height: width
                text: dialog.mode === "agreement" ? dialog.agreementUrl : ""
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: dialog.agreementUrl.replace(/^https?:\/\//, "")
                color: Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(12.5)
            }
        }
        Row {                             // pointerHelp: the controller, a label at each button (4.7)
            visible: dialog.mode === "pointerHelp"
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(26)
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.px(14)
                Repeater {
                    model: [["ls", "pointer.help.move"], ["dpad", "pointer.help.steps"], ["guide", "pointer.help.home"]]
                    Prompt { anchors.right: parent.right; buttons: [modelData[0]]; label: Tr.tr(modelData[1]) }
                }
            }
            PadDrawing {
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.px(240); height: Theme.px(150)
                kind: "plain"
                color: Theme.fg
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.px(14)
                Repeater {
                    model: [["a", "pointer.help.click"], ["x", "pointer.help.right"], ["rs", "pointer.help.scroll"], ["y", "pointer.help.type"]]
                    Prompt { buttons: [modelData[0]]; label: Tr.tr(modelData[1]) }
                }
            }
        }
        Column {                          // consoleName: the installer's console name (6.4)
            visible: dialog.mode === "consoleName" || dialog.mode === "emuText"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(dialog.mode === "emuText" ? 620 : 480)
            FocusScope {
                id: consoleNameField
                // A opens the on-screen keyboard; a keyboard plugged in types here, Enter keeps it
                readonly property bool navigable: true
                signal activated()
                onActivated: osk.open(consoleNameInput, false)
                width: parent.width
                height: Theme.px(52)
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusS + Theme.px(2)
                    color: Theme.surface
                    border.color: osk.visible && osk.target === consoleNameInput ? Theme.accent : Theme.line
                    border.width: Math.max(1, Theme.px(1))
                }
                TextInput {
                    id: consoleNameInput
                    focus: true
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.px(16) }
                    color: Theme.fg
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.onAccent
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(20)
                    maximumLength: dialog.mode === "emuText" && root.emuTextLong ? 300 : 40
                    clip: true
                    cursorVisible: consoleNameField.activeFocus || (osk.visible && osk.target === consoleNameInput)
                    Keys.onReturnPressed: root.keepConsoleName()
                    Keys.onEnterPressed: root.keepConsoleName()
                }
                FocusFrame { shown: consoleNameField.activeFocus }
            }
        }
        Column {                          // diskName: a disk's name (6.7)
            visible: dialog.mode === "diskName"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(480)
            spacing: Theme.px(10)
            FocusScope {
                id: diskNameField
                // A opens the on-screen keyboard; a keyboard plugged in types here, Enter keeps it
                readonly property bool navigable: true
                signal activated()
                onActivated: osk.open(diskNameInput, false)
                width: parent.width
                height: Theme.px(52)
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusS + Theme.px(2)
                    color: Theme.surface
                    border.color: osk.visible && osk.target === diskNameInput ? Theme.accent : Theme.line
                    border.width: Math.max(1, Theme.px(1))
                }
                TextInput {
                    id: diskNameInput
                    focus: true
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.px(16) }
                    color: Theme.fg
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.onAccent
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(20)
                    maximumLength: 32
                    clip: true
                    cursorVisible: diskNameField.activeFocus || (osk.visible && osk.target === diskNameInput)
                    Keys.onReturnPressed: root.keepDiskName()
                    Keys.onEnterPressed: root.keepDiskName()
                    onTextChanged: {
                        if (!root.diskNameInline || dialog.mode !== "diskName" || !root.diskNameCheck)
                            return;
                        const problem = root.diskNameCheck(text.trim());
                        if (problem !== root.diskNameProblem) {
                            root.diskNameProblem = problem;
                            dialog.buttons = root.diskNameButtons();
                        }
                    }
                }
                FocusFrame { shown: diskNameField.activeFocus }
            }
            Text {                        // Settings: why the name cannot be given, else the rule
                visible: root.diskNameInline
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.diskNameProblem !== "" ? Tr.tr(root.diskNameProblem, { name: diskNameInput.text.trim() }) : Tr.tr("disk.name.hint")
                color: root.diskNameProblem !== "" ? Theme.accent : Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(14.5)
                wrapMode: Text.Wrap
            }
        }
        Column {                          // prepAsk: what is on the disk, what will happen (6.7)
            visible: dialog.mode === "prepAsk"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(640)
            spacing: Theme.px(14)
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.prepDisk ? (root.prepDisk.model || root.prepDisk.path) + " · " + GameInfo.size(root.prepDisk.size) : ""
                color: Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(14.5)
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.px(8)
                Repeater {
                    model: {
                        const d = root.prepDisk, t = [];
                        if (!d) return t;
                        if (d.windows) t.push(["windows", true]);
                        if (d.bitlocker) t.push(["bitlocker", true]);
                        if ((d.partitions || []).some(p => p.fstype !== "" && p.fstype !== "BitLocker")) t.push(["data", false]);
                        if (t.length === 0) t.push(["empty", false]);
                        return t;
                    }
                    Rectangle {
                        width: prepTag.implicitWidth + Theme.px(20)
                        height: prepTag.implicitHeight + Theme.px(4)
                        radius: height / 2
                        color: modelData[1] ? Theme.accent : Theme.raised
                        Text {
                            id: prepTag
                            anchors.centerIn: parent
                            text: Tr.tr("installer.disk." + modelData[0])
                            color: modelData[1] ? Theme.onAccent : Theme.fg
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(16)
                        }
                    }
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Tr.tr("disk.prep.text")
                color: Theme.fg
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(17)
                wrapMode: Text.Wrap
            }
            Rectangle {                   // Windows or BitLocker: what will be lost
                visible: root.prepWindows
                width: parent.width
                height: prepAlert.implicitHeight + Theme.px(28)
                radius: Theme.radiusM
                color: Qt.tint(Theme.bg, Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.1))
                border.color: Theme.accent
                border.width: Theme.px(2)
                Column {
                    id: prepAlert
                    anchors { left: parent.left; right: parent.right; leftMargin: Theme.px(16); rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                    spacing: Theme.px(6)
                    Text {
                        width: parent.width
                        text: root.prepDisk ? [root.prepDisk.windows ? Tr.tr("installer.warn.windows") : "",
                                               root.prepDisk.bitlocker ? Tr.tr("disk.prep.bitlocker") : ""].filter(x => x !== "").join(" · ") : ""
                        color: Theme.fg
                        font.family: Theme.textFont
                        font.weight: Font.DemiBold
                        font.pixelSize: Theme.fs(17)
                        wrapMode: Text.Wrap
                    }
                    Text {
                        width: parent.width
                        text: Tr.tr("installer.warn.windows.text")
                        color: Theme.fg
                        font.family: Theme.textFont
                        font.pixelSize: Theme.fs(14.5)
                        wrapMode: Text.Wrap
                    }
                }
            }
            Rectangle {                   // the switch to turn on before "Erase and prepare"
                id: prepSwitch
                visible: root.prepWindows
                readonly property bool navigable: true
                readonly property string feedbackKind: root.prepUnderstood ? "toggle-off" : "toggle-on"
                signal activated()
                onActivated: root.prepToggle()
                width: parent.width
                height: Math.max(Theme.px(56), prepSwitchText.implicitHeight + Theme.px(24))
                radius: Theme.radiusM
                color: Theme.surface
                border.color: Theme.line
                border.width: Math.max(1, Theme.px(1))
                Text {
                    id: prepSwitchText
                    anchors { left: parent.left; leftMargin: Theme.px(16); right: prepKnob.left; rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                    text: Tr.tr("installer.warn.understand")
                    color: Theme.fg
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(17)
                    wrapMode: Text.Wrap
                }
                Rectangle {
                    id: prepKnob
                    anchors { right: parent.right; rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                    width: Theme.px(44); height: Theme.px(24); radius: height / 2
                    color: root.prepUnderstood ? Theme.accent : Theme.raised
                    border.color: root.prepUnderstood ? Theme.accent : Theme.line
                    border.width: Math.max(1, Theme.px(1))
                    Rectangle {
                        width: Theme.px(16); height: width; radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.prepUnderstood ? Theme.px(23) : Theme.px(3)
                        color: root.prepUnderstood ? Theme.onAccent : Theme.muted
                        Behavior on x { NumberAnimation { duration: Theme.motionMs; easing.type: Easing.OutCubic } }
                    }
                }
                FocusFrame {}
            }
        }
        Column {                          // prepHold: the final confirmation (6.7)
            visible: dialog.mode === "prepHold"
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(12)
            HoldButton {
                id: prepHoldButton
                anchors.horizontalCenter: parent.horizontalCenter
                onConfirmed: root.prepStart()
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Tr.tr("disk.hold")
                color: Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(14.5)
            }
        }
        Column {                          // prepWorking: the wait (6.7)
            visible: dialog.mode === "prepWorking"
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(12)
            Spinner {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.px(32); height: width
            }
            Text {
                visible: root.prepDisk !== null && root.prepDisk.usb === true
                anchors.horizontalCenter: parent.horizontalCenter
                text: Tr.tr("disk.prep.usb")
                color: Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(17)
            }
        }
        Column {                          // pointerType: what goes to the window (4.7)
            visible: dialog.mode === "pointerType"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(480)
            FocusScope {
                id: pointerField
                // A opens the on-screen keyboard; a keyboard plugged in types here, Enter sends
                readonly property bool navigable: true
                signal activated()
                onActivated: osk.open(pointerInput, false)
                width: parent.width
                height: Theme.px(52)
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusS + Theme.px(2)
                    color: Theme.surface
                    border.color: osk.visible && osk.target === pointerInput ? Theme.accent : Theme.line
                    border.width: Math.max(1, Theme.px(1))
                }
                TextInput {
                    id: pointerInput
                    focus: true
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.px(16) }
                    color: Theme.fg
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.onAccent
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(17)
                    maximumLength: 256
                    clip: true
                    cursorVisible: pointerField.activeFocus || (osk.visible && osk.target === pointerInput)
                    Keys.onReturnPressed: if (dialog.buttons.length > 0) dialog.buttons[0].action()
                    Keys.onEnterPressed: if (dialog.buttons.length > 0) dialog.buttons[0].action()
                }
                FocusFrame { shown: pointerField.activeFocus }
            }
        }
        SettingRow {                      // steamNotice: "Don't show again" (4.2c)
            id: noticeNever
            visible: dialog.mode === "steamNotice" || dialog.mode === "steamReturn" || dialog.mode === "pointerHelp"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(360)
            text: Tr.tr("steam.notice.never")
            onActivated: checked = !checked
        }
        Column {                          // connect: password, what went wrong, "Connecting…"
            visible: dialog.mode === "connect"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(460)
            spacing: Theme.px(14)
            FocusScope {
                id: passwordField
                // A opens the on-screen keyboard; a keyboard plugged in types here, Enter connects
                readonly property bool navigable: true
                signal activated()
                onActivated: osk.open(passwordInput, true)
                visible: dialog.needsPassword && !dialog.connecting
                width: parent.width
                height: fieldColumn.height + Theme.px(24)
                readonly property real radius: Theme.radiusS + Theme.px(2)
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theme.surface
                    border.color: osk.visible && osk.target === passwordInput ? Theme.accent : Theme.line
                    border.width: Math.max(1, Theme.px(1))
                }
                Column {
                    id: fieldColumn
                    x: Theme.px(16); y: Theme.px(12)
                    width: parent.width - Theme.px(32)
                    spacing: Theme.px(4)
                    Text {
                        text: Tr.tr("network.password")
                        color: Theme.muted
                        font.family: Theme.textFont
                        font.pixelSize: Theme.fs(14.5)
                    }
                    TextInput {
                        id: passwordInput
                        focus: true
                        width: parent.width
                        echoMode: showPassword.checked ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "\u2022"
                        color: Theme.fg
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.onAccent
                        font.family: Theme.textFont
                        font.pixelSize: Theme.fs(17)
                        font.letterSpacing: showPassword.checked ? 0 : Theme.fs(17) * 0.1
                        maximumLength: 63
                        cursorVisible: passwordField.activeFocus || (osk.visible && osk.target === passwordInput)
                        Keys.onReturnPressed: if (dialog.buttons.length > 0) dialog.buttons[0].action()
                        Keys.onEnterPressed: if (dialog.buttons.length > 0) dialog.buttons[0].action()
                    }
                }
                FocusFrame { shown: passwordField.activeFocus }
            }
            SettingRow {                  // so that what was typed can be checked
                id: showPassword
                visible: passwordField.visible
                width: parent.width
                text: Tr.tr("network.password.show")
                onActivated: checked = !checked
            }
            Text {
                visible: dialog.problem !== "" && !dialog.connecting
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: dialog.problem
                color: Theme.accent
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(17)
                wrapMode: Text.Wrap
            }
            Row {
                visible: dialog.connecting
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.px(10)
                Spinner { anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: Tr.tr("network.connecting")
                    color: Theme.muted
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(17)
                }
            }
        }
        Column {                          // pair: what is happening, how to pair each kind of controller
            visible: dialog.mode === "pair"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(922)
            spacing: Theme.px(16)
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.px(10)
                Spinner {
                    visible: dialog.pairState === "searching" || dialog.pairState === "pairing"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: dialog.pairState === "pairing" ? Tr.tr("pair.pairing", { name: dialog.pairName })
                        : dialog.pairState === "failed" ? Tr.tr("pair.failed", { name: dialog.pairName })
                        : dialog.pairState === "timeout" ? Tr.tr("pair.timeout")
                        : Tr.tr("pair.searching")
                    color: dialog.pairState === "failed" || dialog.pairState === "timeout" ? Theme.accent : Theme.muted
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(17)
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.px(14)
                Repeater {
                    model: ["xbox", "ps", "nintendo", "other"]
                    Rectangle {
                        width: Theme.px(220)
                        height: brandColumn.height + Theme.px(28)
                        radius: Theme.radiusM
                        color: Theme.surface
                        border.color: Theme.line
                        border.width: Math.max(1, Theme.px(1))
                        Column {
                            id: brandColumn
                            x: Theme.px(14); y: Theme.px(14)
                            width: parent.width - Theme.px(28)
                            spacing: Theme.px(10)
                            Text {
                                text: Tr.tr("pair." + modelData)
                                color: Theme.fg
                                font.family: Theme.textFont
                                font.weight: Font.Medium
                                font.pixelSize: Theme.fs(17)
                            }
                            Rectangle {           // no drawing for "other controllers"
                                visible: modelData !== "other"
                                width: parent.width
                                height: Theme.px(104)
                                radius: Theme.radiusS + Theme.px(2)
                                color: Theme.raised
                                PadDrawing {
                                    anchors.centerIn: parent
                                    width: Theme.px(170); height: Theme.px(100)
                                    kind: modelData
                                }
                            }
                            Text {
                                width: parent.width
                                text: Tr.tr("pair." + modelData + ".how")
                                color: Theme.muted
                                font.family: Theme.textFont
                                font.pixelSize: Theme.fs(14.5)
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Tr.tr("pair.wired")
                color: Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(14.5)
                wrapMode: Text.Wrap
            }
        }
        Column {                          // disks: free space of every disk
            visible: dialog.mode === "disks"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(560)
            spacing: Theme.px(12)
            Repeater {
                model: dialog.mode === "disks" ? dialog.volumes : []
                Rectangle {
                    width: parent.width
                    height: diskColumn.height + Theme.px(24)
                    radius: Theme.radiusM
                    color: Theme.surface
                    border.color: Theme.line
                    border.width: Math.max(1, Theme.px(1))
                    Column {
                        id: diskColumn
                        x: Theme.px(16); y: Theme.px(12)
                        width: parent.width - Theme.px(32)
                        spacing: Theme.px(6)
                        Item {
                            width: parent.width
                            height: Math.max(diskName.height, diskFree.height)
                            Text {
                                id: diskName
                                text: modelData.name || Tr.tr("disk.internal")
                                color: Theme.fg
                                font.family: Theme.textFont
                                font.pixelSize: Theme.fs(17)
                            }
                            Text {
                                id: diskFree
                                anchors { right: parent.right; baseline: diskName.baseline }
                                text: Tr.tr("disk.of", { free: GameInfo.size(modelData.free), total: GameInfo.size(modelData.total) })
                                color: Theme.muted
                                font.family: Theme.textFont
                                font.pixelSize: Theme.fs(14.5)
                            }
                        }
                        Rectangle {
                            width: parent.width; height: Theme.px(6); radius: height / 2
                            color: Theme.raised
                            Rectangle {
                                width: parent.width * Math.min(1, 1 - modelData.free / modelData.total)
                                height: parent.height; radius: height / 2
                                color: Theme.accent
                            }
                        }
                        Repeater {                 // why it is read only; Windows games on NTFS (6.5, demo 3.7)
                            model: (modelData.readOnly ? [modelData.why === "windows" ? "disk.note.windows" : "disk.note.readonly"] : [])
                                   .concat(modelData.ntfs ? ["disk.note.ntfs"] : [])
                            Text {
                                width: parent.width
                                text: Tr.tr(modelData)
                                color: Theme.muted
                                font.family: Theme.textFont
                                font.pixelSize: Theme.fs(12.5)
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }
        }
    }
    Toast { id: toast }

    Banners {
        id: banners
        anchors { right: parent.right; rightMargin: Theme.safeX; top: parent.top; topMargin: Theme.px(88) }
        visible: !notices.visible
    }
    NotificationsSheet {
        id: notices
        z: 101
        notices: root.noticeList
        onVisibleChanged: {
            if (visible) {
                root.unseen = 0;               // everything in the list has been seen
                banners.clear();
            } else {
                root.backToPage();
            }
        }
        onOpenAction: root.openNotice(notice)
        onRemoveAt: {
            root.noticeList = root.noticeList.filter((n, i) => i !== index);
            Qt.callLater(() => notices.focusIndex(index));
        }
        onClearAll: {
            root.noticeList = [];
            toast.show(Tr.tr("notices.cleared"));
            Qt.callLater(() => notices.focusIndex(0));
        }
    }

    // ---- Interface sounds (3.12): what the navigation reports, silent while a game is on screen
    UiSounds {
        id: sounds
        dir: systemInfo.soundsDir
        muted: root.gameOnScreen && !webKeys.shown    // the web keyboard is the console's
        startupOnly: intro.running
    }
    Connections {
        target: Nav
        function onPlayed(kind) { sounds.play(kind); }
    }

    // ---- On-screen keyboard (3.10): its layout is Settings → Language → Keyboard layout
    Keyboard {
        id: osk
        layout: {
            const l = Theme.keyboardSetting === "same" ? root.keyboardFor(Tr.language) : Theme.keyboardSetting;
            return ["us", "it", "de", "fr", "es"].indexOf(l) >= 0 ? l : "us";
        }
        showPassword: showPassword.checked
        onTogglePassword: showPassword.checked = !showPassword.checked
        onDone: {
            if (dialog.visible && (dialog.mode === "consoleName" || dialog.mode === "emuText"))
                root.keepConsoleName();      // Done = keep the name
            else if (dialog.visible && dialog.mode === "diskName")
                root.keepDiskName();
            else if (dialog.visible && (dialog.mode === "connect" || dialog.mode === "pointerType") && dialog.buttons.length > 0)
                dialog.buttons[0].action();      // Done = Connect
            else
                close(true);
        }
        onClosed: {
            close();
            if (dialog.visible && dialog.mode === "emuText" && dialog.backAction)
                dialog.backAction();         // B: a step back (4.9)
            else if (dialog.visible && (dialog.mode === "consoleName" || (dialog.mode === "diskName" && !root.diskNameInline)))
                dialog.close();              // B: the name as it was
            else if (dialog.visible)
                Qt.callLater(() => dialog.focusButton(0));
            else
                root.backToPage();
        }
    }

    PalettePicker {
        id: palettes
        z: 101
        onVisibleChanged: if (!visible) root.backToPage()
    }
    LanguagePicker {
        id: languages
        z: 101
        onVisibleChanged: if (!visible) root.backToPage()
    }
    // ---- The time zone and the date and time (6.1)
    TimeZoneSheet {
        id: zoneSheet
        z: 101
        toast: toast
        onChosen: root.refreshTime()
        onVisibleChanged: if (!visible) root.backToPage()
    }
    // ---- The display area (Settings → Display, 3y)
    DisplayArea {
        id: displayArea
        toast: toast
        onVisibleChanged: if (!visible) root.backToPage()
    }
    FileManager {
        id: fileManager
        toast: toast
        games: root.games
        steamRunning: root.apps.some(a => a.id === "steam")
        diskName: root.diskName
        covered: dialog.visible || osk.visible
        onVisibleChanged: if (!visible) root.backToPage()
        onDeletedInGames: root.readGamesQuietly()
        onAsk: root.filesAsk(kind, item, answer)
    }
    ClockSheet {
        id: clockSheet
        toast: toast
        onSaved: root.refreshTime()
        onVisibleChanged: if (!visible) root.backToPage()
    }
    CreditsSheet {
        id: credits
        z: 101
        onVisibleChanged: if (!visible) root.backToPage()
    }
    // ---- A local game's cover from a picture on a disk (6.9, approved demo 6.9): the pictures of
    // the disks plugged in are read at the start and whenever a disk comes or goes (the option
    // shows while there are some); the chosen one is copied into the game's folder, and the games
    // are read again quietly, so the new cover shows at once
    property var coverPictures: []
    property int coverFinding: 0
    property var coverCopies: ({})          // token → the game's title, for the notice
    function findCoverPictures() { coverFinding = coverImages.find(); }
    function useCover(game, picture) {
        // a game of the user's emulators may be one file: its cover is beside it, with its name (4.9)
        const path = GameInfo.emulated(game) ? String(game.extra["emu.path"]) : "";
        const token = path === "" ? coverImages.use(picture, String(game.extra["disk.dir"]))
                    : coverImages.isFolder(path) ? coverImages.use(picture, path)
                    : coverImages.use(picture, path.slice(0, path.lastIndexOf("/")), game.title);
        const copies = coverCopies;
        copies[token] = game.title;
        coverCopies = copies;
    }
    Connections {
        target: coverImages
        function onFound(token, pictures) {
            if (token !== root.coverFinding)
                return;
            root.coverPictures = pictures;
            coverSheet.update(pictures);
        }
        function onUsed(token, ok, cover) {
            const title = root.coverCopies[token];
            if (title === undefined)
                return;
            delete root.coverCopies[token];
            if (!ok) {
                toast.show(Tr.tr("covers.failed"));
                return;
            }
            root.readGamesQuietly();
            toast.show(Tr.tr("toast.cover", { g: title }));
        }
    }
    CoverSheet {
        id: coverSheet
        z: 101
        onChosen: root.useCover(forGame, picture)
        onVisibleChanged: if (!visible) root.backToPage()
    }

    // ---- The web keyboard (5.2): the console's keyboard for a web app's text field
    WebKeyboard {
        id: webKeys
        layered: root.sessionMode === "gamescope"     // drawn over the page (part 6)
        layout: osk.layout
        onFinished: root.backToPage()
    }

    // ---- The command legend (5.6a, approved demo design/demos/5.6a-command-legend.html): View in a
    // web app or the player opens it (the app asks owneetd, "legend.changed"); over the app in
    // gamescope, a page in front in cage (B or View: back to the app)
    function setLegend(data) {
        const st = data || {};
        if (!st.open) {
            const wasPage = legend.visible;
            legend.hide();
            if (wasPage) root.backToPage();
            return;
        }
        let name = "";
        if (st.app === "player")
            name = Tr.tr(st.context === "player.song" ? "app.music" : "app.videos");
        else {
            const w = webApps.find(a => "web:" + a.id === st.app);
            const a = apps.find(x => x.id === st.app);
            name = w ? Tr.tr(w.nameKey) : a ? a.name : "";
        }
        legend.show(st, name);
    }
    Legend {
        id: legend
        layered: root.sessionMode === "gamescope"
        onClosed: owneetd.post("/v1/legend", { action: "close" })
    }

    // ---- The cage session (5.2): the interface shows or hides its own window, as owneetd decides
    CageWindow {
        active: root.sessionMode === "cage"
    }

    // ---- Steam starting (4.2): until Steam's or the game's window appears, or Steam stops
    Preparing {                           // its texts are Steam's and the games' own (Preparing.qml)
        id: steamPrep
        onVisibleChanged: if (!visible) root.backToPage()
    }
    Connections {
        target: owneetd
        function onEvent(type, data) {
            if (!steamPrep.visible || !data) return;
            const id = data.id || "";
            // Steam closed to set a game's version for Windows comes back for it (4.5)
            if (type === "app.started" && id === "steam") steamPrep.steamRestart = false;
            // started for a game, Steam stays hidden: wait for the game's window (owneetd keeps
            // Steam behind until then), or Steam, if it needs the user (focus.changed)
            const steamWindow = id === "steam" && steamPrep.gameTitle === "";
            if ((type === "app.window" && (steamWindow || id.startsWith("steam:")))
                    || (type === "app.exited" && ((id === "steam" && !steamPrep.steamRestart) || id.startsWith("steam:") || steamPrep.windows || steamPrep.diskGame))
                    || (type === "focus.changed" && data.focus !== "home"))
                steamPrep.close(true);
        }
    }

    // ---- A web app's first opening (5.4): Brave first downloads Google Widevine, with no window;
    // until the web app starts, or its opening fails. Without Widevine it does not open: the
    // console says so and offers to try again (also when B hid this screen meanwhile).
    Preparing {
        id: webPrep
        property var app: null              // the catalogue entry being prepared
        readonly property string appId: app ? "web:" + app.id : ""
        readonly property string appName: app ? Tr.tr(app.nameKey) : ""
        title: Tr.tr("webapp.prep.title", { app: appName })
        text: Tr.tr("webapp.prep.first", { app: appName })
        onVisibleChanged: if (!visible) root.backToPage()
    }
    Connections {
        target: owneetd
        function onEvent(type, data) {
            if (!webPrep.app || !data) return;
            if (type === "apps.open_failed" && data.id === webPrep.appId) {
                const app = webPrep.app;
                webPrep.app = null;
                webPrep.close(true);
                if (data.code === "apps.widevine_failed")
                    root.appMessage(Tr.tr("widevine.fail.title"), Tr.tr("widevine.fail.text", { app: Tr.tr(app.nameKey) }),
                                    () => root.openAfterConsent(app));
                else
                    toast.show(Tr.tr("error.apps.open"));
            } else if ((type === "app.started" && data.id === webPrep.appId)
                       || (type === "focus.changed" && data.focus === webPrep.appId)) {
                webPrep.app = null;
                webPrep.close(true);
            }
        }
    }

    // ---- Quick menu (3.13): B where there is nothing to go back to
    QuickMenu {
        id: quick
        covered: dialog.visible || controls.visible
        onOpenPower: root.showPowerOptions()
        onOpenControls: controls.openControls()
        onVisibleChanged: if (!visible) root.backToPage()
    }
    ControlsSheet {
        id: controls
        z: 103
        onVisibleChanged: if (!visible && quick.visible) quick.refocus()
    }

    // ---- The first start (6.1): over the pages, under the windows (the Wi-Fi password, the
    // keyboard) and the start-up animation
    MoveSheet {
        id: moveSheet
        theme: root
        toast: toast
        onVisibleChanged: if (!visible) root.backToPage()
    }
    VersionsSheet {
        id: versionsSheet
        theme: root
        onVisibleChanged: if (!visible) root.backToPage()
    }
    RemoveSheet {
        id: removeSheet
        theme: root
        toast: toast
        onVisibleChanged: if (!visible) root.backToPage()
    }
    Installer {
        id: installer
        theme: root
        onClosed: root.backToPage()
    }
    FirstStart {
        id: firstStart
        pads: root.pads
        network: root.network
        online: root.online
        theme: root
        onFinished: root.page.focusStart()
    }

    // ---- Start-up animation (3.13): with the start-up sound; without it (sounds off, or the
    // output not ready), on its own after a while
    Intro {
        id: intro
        pages: pages
    }
    PoweringOff {
        id: poweringOff
    }
    Connections {
        target: sounds
        function onStartupStarted() { intro.go(); }
    }
    // The black waits before the animation starts: a real screen may take seconds to show the session's
    // first frames, and it would miss the fade (owner's tests on FrankenPC, 2026-11-05). A duration
    // chosen with the owner, not an event's stand-in: nothing tells a program when the monitor shows
    // the picture ([[waiting-for-events]]).
    Timer {
        id: introHold
        interval: 2500
        onTriggered: {
            sounds.playStartup();
            introFallback.start();
        }
    }
    Timer {
        id: introFallback
        interval: Theme.uiSounds && systemInfo.soundsDir !== "" ? 4000 : 1200
        onTriggered: intro.go()
    }
}
