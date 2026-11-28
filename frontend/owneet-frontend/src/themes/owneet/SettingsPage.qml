// SPDX-License-Identifier: GPL-3.0-or-later
// Settings ([[step-3.9-settings]], approved demo design/demos/3.9-settings.html): the sections in a
// list on the left, the panel of the selected one on the right (it follows the selection). Right or
// A enters the panel, B or left at its edge goes back to the list; the right stick scrolls it.
// Built in parts: Sound, Appearance, Language, Storage and System first; Network, Controllers and
// Bluetooth second; Display third. Rows that come from owneetd (networks, controllers, devices)
// have a `key`, so the selection stays on the same one when the lists change.
import QtQuick 2.15
import "foundation"

NavArea {
    id: page
    property string section: "network"
    readonly property var sections: ["network", "controllers", "audio", "display", "appearance", "language", "storage", "system", "advanced"]
    property var network: null          // owneetd's network state (from the shell)
    property var controllers: []        // connected controllers (from the shell)
    property bool updatesFromStick: false   // a tester's PC: updates from the USB stick (4.2b)
    property string windowsText: ""     // Windows games: getting ready, ready… (4.5); "" without any
    // Started from the USB stick (6.2, approved demo 6.2-live-settings): System says so and offers
    // to install OwneetOS in place of the updates, which need an installed system
    property bool live: false
    signal install()
    signal checkUpdates()
    // An installed system's updates (7.1, approved demo 7.1-updates): owneetd's GET /v1/system-update
    property var systemUpdate: null
    readonly property bool updatesOnline: !live && !updatesFromStick && systemUpdate !== null && systemUpdate.installed === true
    signal openSystemUpdate()
    signal goBackVersion()
    signal otherVersions()              // any older version (7.1b)
    function updateRow() {
        const st = systemUpdate;
        const v = { v: st.version, size: GameInfo.sizeAuto(st.size) };
        if (!online)
            return { text: Tr.tr("upd.check"), detail: Tr.tr("upd.offline"), value: "", badge: "" };
        if (st.state === "available")
            return { text: Tr.tr("upd.available", v), detail: Tr.tr("upd.size", v), value: "", badge: Tr.tr("upd.install") };
        if (st.state === "downloading" || st.state === "installing")
            return { text: Tr.tr("upd.available", v), value: "", badge: "",
                     detail: st.state === "downloading" && st.percent < 100 ? Tr.tr("upd.downloading", { p: st.percent }) : Tr.tr("upd.installing") };
        if (st.state === "ready")
            return { text: Tr.tr("upd.ready", v), detail: Tr.tr("upd.ready.sub"), value: "", badge: Tr.tr("upd.restartnow") };
        if (!st.checked)
            return { text: Tr.tr("upd.check"), detail: "", value: "", badge: "" };
        const d = new Date(st.checked);
        const today = d.toDateString() === new Date().toDateString();
        return { text: Tr.tr("upd.uptodate"), value: Tr.tr("upd.check"), badge: "",
                 detail: today ? Tr.tr("upd.checked", { time: Qt.formatTime(d, "hh:mm") })
                               : Tr.tr("upd.checked.on", { date: shortDate(d) }) };
    }
    function shortDate(d) {             // the language's short date, with the whole year (12/10/2026)
        return Qt.formatDate(d, Qt.locale(Tr.language).dateFormat(Locale.ShortFormat).replace(/y+/, "yyyy"));
    }
    function previousDetail() {
        const p = systemUpdate.previous;
        if (!p)
            return Tr.tr("upd.prev.none");
        return Tr.tr("upd.prev.sub", { v: p.version || "—",
                                       date: shortDate(new Date(p.since)) });
    }

    signal openPalettes()
    signal adjustDisplayArea()           // Display → "Display area" (3y)
    signal openFiles()                   // Advanced → "File manager" (6.11)
    signal removeDisk()                  // Advanced → "Remove a disk safely" (6.12)
    signal openLanguages()
    signal openTimeZones()              // Language → Time zone (6.1)
    signal openClock()                  // Language → Date and time: by hand without the internet
    property var time: null             // owneetd's GET /v1/time: zone, date, time, synchronized
    property bool online: true
    signal chooseOutput(var outputs, string current)
    signal chooseKeyboard(var layouts, string current)
    signal confirmPower(string action)
    signal openCredits()
    signal notYet()
    signal connectNetwork(var net)
    signal networkOptions(var net)
    signal controllerOptions(var pad)
    signal deviceOptions(var device)
    signal pairController()
    signal failed(string message)       // a message key, shown as a toast
    signal quickMenu()                  // B on the list of sections: nothing to go back to (3.13)
    signal chooseDisplay(string what, var state)   // what: screen, resolution, rate
    // Disks (6.7, approved demo 6.7-settings-disks): A on a disk prepares it for games; `shown` is
    // the disk as its row names it
    signal prepareDisk(var disk, var disks, string shown)

    scrollTarget: panel

    readonly property var prompts: {
        const P = (b, l) => ({ buttons: [b], label: Tr.tr(l) });
        if (!current || current.section !== undefined)
            return [P("a", "prompt.open"), P("b", "prompt.menu")];
        if (current.kind === "slider")
            return [P("lr", "prompt.adjust"), P("b", "prompt.back")];
        if (current.kind === "switch")
            return [P("a", "prompt.toggle"), P("b", "prompt.back")];
        if (current.kind === "network") {
            const n = current.net;
            return [P("a", n.connected ? "prompt.options" : "prompt.connect")]
                .concat(n.known && !n.connected ? [P("menu", "prompt.options")] : [], [P("b", "prompt.back")]);
        }
        if (current.kind === "pad" || current.device === true)
            return [P("a", "prompt.options"), P("b", "prompt.back")];
        if (current.kind === "disk")
            return [P("a", "disk.prep.prompt"), P("b", "prompt.back")];
        return [P("a", "prompt.select"), P("b", "prompt.back")];
    }

    // 96%, 99,5 %: the part of the screen the display area uses, in the language's numbers
    function displayAreaPercent(side) {
        const v = Math.round((1 - 2 * side) * 1000) / 10;
        return Tr.tr("area.percent", { n: Number(v).toLocaleString(Qt.locale(), "f", v % 1 === 0 ? 0 : 1) });
    }
    function navItem(name) {
        for (let i = 0; i < navColumn.children.length; i++)
            if (navColumn.children[i].section === name)
                return navColumn.children[i];
        return null;
    }
    function focusStart() { focusItem(navItem(section)); }
    onActiveFocusChanged: if (activeFocus && !current) focusStart()
    function inPanel(item) { return item && Nav.groupOf(page, item) === panelGroup; }

    // The selected row's key; when its list changes and the row is made again, the selection goes
    // to the new one (or to the first row of the panel when it is gone)
    property string currentKey: ""
    function restoreFocus() {
        const items = Nav.navigables(panelColumn);
        if (currentKey === "" || (current && (items.indexOf(current) >= 0 || current.section !== undefined)))
            return;
        const item = items.find(i => i.key === currentKey) || items[0] || navItem(section);
        if (activeFocus) {
            focusItem(item);
        } else {                        // a window is open, or another section: no focus taken
            current = item;
            const group = Nav.groupOf(page, item);
            if (group) group.remembered = item;
            item.focus = true;
        }
    }
    onCurrentChanged: if (!current) Qt.callLater(restoreFocus)
    onWifiNetworksChanged: Qt.callLater(restoreFocus)
    onKnownDevicesChanged: Qt.callLater(restoreFocus)
    onControllersChanged: Qt.callLater(restoreFocus)

    onMoved: {
        currentKey = item.key || "";
        if (item.section !== undefined) {
            if (section !== item.section) {
                section = item.section;
                panel.contentY = 0;
                if (section === "network") refreshNetworks(true);
                else if (section === "controllers") refreshBluetooth();
                else if (section === "display") refreshDisplay();
            }
        } else {
            ensureVisible(item);
        }
    }
    // Menu on a saved network, a controller or a device: its options
    onOtherAction: {
        if (action !== "options" || !current || !inPanel(current))
            return;
        if (current.kind === "network" && current.net.known) {
            Nav.feedback("confirm");
            networkOptions(current.net);
        } else if (current.kind === "pad" || current.device === true) {
            Nav.feedback("confirm");
            current.activated();
        } else {
            Nav.feedback("edge");
        }
        event.accepted = true;
    }
    onAccepted: {
        if (item.section !== undefined) {           // A on a section: into its panel
            const first = Nav.navigables(panelColumn)[0];
            if (first) focusItem(first);
        }
        // other items: NavArea has already called their activated()
    }
    onCancelled: if (inPanel(current)) focusItem(navItem(section)); else quickMenu()
    backFeedback: inPanel(current) ? "back" : ""      // the quick menu plays its own sound

    function ensureVisible(item) {
        const p = item.mapToItem(panelColumn, 0, 0);
        const pad = Theme.px(16);
        if (p.y - pad < panel.contentY)
            panel.contentY = Math.max(0, p.y - pad);
        else if (p.y + item.height + pad > panel.contentY + panel.height)
            panel.contentY = Math.min(panelColumn.height - panel.height, p.y + item.height + pad - panel.height);
    }

    // ---- owneetd state used by the panels
    property var audio: null
    property var keyboardLayouts: []
    property string keyboardLayout: ""
    property var volumes: []
    property var disks: []              // every disk (owneetd: GET /v1/disks), for preparing one (6.7)
    // The disk a mounted volume is on, when it may be prepared (not the console's own, not OWNEETLOG)
    function diskOf(volume) {
        for (let i = 0; i < disks.length; i++) {
            const d = disks[i];
            if (d.console || d.owneetlog)
                continue;
            if ((d.partitions || []).some(p => p.mountpoint !== "" && p.mountpoint === volume.key))
                return d;
        }
        return null;
    }
    // Disks with nothing the console can read on them: "Not ready for games"
    readonly property var unreadyDisks: disks.filter(d => !d.console && !d.owneetlog
                                                     && !(d.partitions || []).some(p => p.mountpoint !== ""))
    property var wifiNetworks: []
    property bool scanning: false
    property var bluetooth: null
    function refresh() {
        if (section === "network") refreshNetworks(true);
        refreshBluetooth();
        refreshDisplay();
        owneetd.get("/v1/audio", (status, data) => { if (status === 200) page.audio = data; });
        owneetd.get("/v1/input/layout", (status, data) => {
            if (status === 200) { page.keyboardLayouts = data.supported || []; page.keyboardLayout = data.layout || ""; }
        });
        refreshDisks();
    }
    function refreshDisks() {
        volumes = storage.volumes();
        owneetd.get("/v1/disks", (status, data) => { if (status === 200) page.disks = data.disks || []; });
    }
    // a disk plugged in, out, mounted or prepared: the list follows (6.7)
    Connections {
        target: storage
        function onVolumesChanged() { page.refreshDisks(); }
    }
    // Networks nearby: the connected one first, then by signal; `scan` also asks for a new search
    function refreshNetworks(scan) {
        owneetd.get("/v1/network/wifi", (status, data) => {
            if (status !== 200) { page.wifiNetworks = []; return; }
            const list = (data.networks || []).filter(n => n.ssid !== "");
            list.sort((a, b) => (b.connected - a.connected) || (b.strength - a.strength));
            page.wifiNetworks = list;
        });
        if (scan && wifiOn) {
            owneetd.post("/v1/network/wifi/scan", {}, status => {
                page.scanning = status === 202;
                if (page.scanning) scanTimer.restart();
            });
        }
    }
    // the search ends with owneetd's "wifi.scan_done" (below); this is only its safety limit, should
    // that never come ([[waiting-for-events]])
    Timer { id: scanTimer; interval: 20000; onTriggered: page.scanning = false }
    property var display: null
    function refreshDisplay() {
        owneetd.get("/v1/display", (status, data) => { page.display = status === 200 ? data : null; });
    }
    function refreshBluetooth() {
        owneetd.get("/v1/bluetooth", (status, data) => { page.bluetooth = status === 200 ? data : null; });
    }
    onVisibleChanged: if (visible) refresh()
    Connections {
        target: owneetd
        function onEvent(type, data) {
            if (type === "audio.changed" && page.visible) owneetd.get("/v1/audio", (s, d) => { if (s === 200) page.audio = d; });
            else if (type === "input.layout_changed") page.keyboardLayout = data.layout;
            else if (type === "wifi.scan_done") { page.scanning = false; if (page.visible) page.refreshNetworks(false); }
            else if ((type === "network.changed" || type === "network.forgotten") && page.visible) page.refreshNetworks(false);
            else if ((type.startsWith("bluetooth.") || type.startsWith("controller.")) && page.visible) page.refreshBluetooth();
            else if (type === "display.changed") page.display = data;
        }
        function onConnectedChanged() { if (owneetd.connected) page.refresh(); }
    }
    // ---- Network and controllers, as the panels show them
    readonly property bool netAvailable: network !== null && network.available !== false
    readonly property bool wifiPresent: netAvailable && network.wifi && network.wifi.present === true
    readonly property bool wifiOn: wifiPresent && network.wifi.enabled && network.wifi.hardware_enabled !== false
    readonly property bool wired: netAvailable && network.ethernet && network.ethernet.connected === true
    readonly property bool offline: netAvailable && !wired && !(network.wifi && network.wifi.state === "connected")
    // connected to a network that does not reach the internet (or asks for a sign-in page)
    readonly property bool limited: netAvailable && !offline
                                    && ["none", "limited", "portal"].indexOf(network.connectivity) >= 0
    function isController(address) {
        const a = address.toLowerCase();
        return controllers.some(c => c.connection === "bluetooth" && c.id.toLowerCase() === a);
    }
    // Paired Bluetooth devices that are not a connected controller: controllers turned off,
    // headphones…
    readonly property var knownDevices: {
        if (!bluetooth || !bluetooth.devices) return [];
        return bluetooth.devices.filter(d => d.paired && !(d.connected && isController(d.address)))
                                .sort((a, b) => a.name.localeCompare(b.name));
    }
    function bluetoothDevice(pad) {
        if (!bluetooth || !bluetooth.devices || pad.connection !== "bluetooth") return null;
        return bluetooth.devices.find(d => d.address.toLowerCase() === pad.id.toLowerCase()) || null;
    }
    // ---- Display, as the panel shows it
    readonly property var screens: display && display.screens ? display.screens : []
    readonly property var activeScreen: screens.find(s => s.active) || null
    readonly property var modes: display && display.modes ? display.modes : []
    function screenName(s) {
        if (!s) return "";
        if (s.internal) return Tr.tr("display.internal");
        return (s.name || Tr.tr("display.screen.unnamed")) + " (" + s.connector + ")";
    }
    // "1920x1080@60" → "1920 × 1080", "60 Hz"
    function resolutionOf(mode) { return mode.split("@")[0].replace("x", " \u00d7 "); }
    function rateOf(mode) { return mode.split("@")[1] + " Hz"; }
    readonly property bool muted: audio !== null && audio.muted === true
    readonly property var output: {
        if (!audio || !audio.outputs) return null;
        for (let i = 0; i < audio.outputs.length; i++)
            if (audio.outputs[i].id === audio.output) return audio.outputs[i];
        return null;
    }

    // ---- Sections
    NavGroup {
        id: navGroup
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: Theme.px(290)
        Column {
            id: navColumn
            width: parent.width
            spacing: Theme.px(6)
            Repeater {
                id: navRepeater
                model: page.sections
                Rectangle {
                    readonly property string section: modelData
                    readonly property bool navigable: true
                    // the list goes round: up on the first section to the last, down on the last
                    // to the first (owner, 2026-10-16)
                    Keys.onPressed: {
                        const a = Nav.action(event);
                        const last = page.sections.length - 1;
                        if ((a === "up" && index === 0) || (a === "down" && index === last)) {
                            Nav.feedback("move");
                            page.focusItem(navRepeater.itemAt(a === "up" ? last : 0));
                            event.accepted = true;
                        } else {
                            event.accepted = false;
                        }
                    }
                    readonly property bool shown: page.section === modelData
                    width: navColumn.width
                    height: navText.implicitHeight + Theme.px(22)
                    radius: Theme.radiusM
                    color: shown ? Theme.surface : "transparent"
                    Icon {
                        id: navIcon
                        x: Theme.px(16)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.fs(22); height: width
                        name: ({ network: "wifi", controllers: "controller", audio: "sound", display: "display", appearance: "palette",
                                 language: "globe", storage: "disks", system: "gear", advanced: "sliders" })[modelData]
                        color: parent.shown ? Theme.fg : Theme.muted
                    }
                    FitText {           // too long for the list: "…", or scrolling while selected (3s)
                        id: navText
                        anchors { left: navIcon.right; leftMargin: Theme.px(14); verticalCenter: parent.verticalCenter }
                        width: parent.width - x - Theme.px(16) - (updateDot.visible ? updateDot.width + Theme.px(10) : 0)
                        text: Tr.tr("settings." + modelData)
                        color: parent.shown ? Theme.fg : Theme.muted
                        font.family: Theme.textFont
                        font.weight: parent.shown ? Font.Medium : Font.Normal
                        font.pixelSize: Theme.fs(17)
                    }
                    Rectangle {             // System: an update is available (7.1)
                        id: updateDot
                        visible: modelData === "system" && page.updatesOnline && page.online && page.systemUpdate.state === "available"
                        anchors { right: parent.right; rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                        width: Theme.px(9); height: width
                        radius: width / 2
                        color: Theme.accent
                    }
                    FocusFrame {}
                }
            }
        }
    }

    // ---- The panel of the selected section
    NavGroup {
        id: panelGroup
        anchors { left: navGroup.right; leftMargin: Theme.px(28); right: parent.right; top: parent.top; bottom: parent.bottom }
        Flickable {
            id: panel
            // room for the focus ring and the lift of wide rows on both sides
            anchors { fill: parent; leftMargin: -Theme.px(22); rightMargin: -Theme.px(22) }
            clip: true
            interactive: false
            contentWidth: width
            contentHeight: panelColumn.height + Theme.px(20)
            Behavior on contentY { enabled: !Theme.reduceMotion; NumberAnimation { duration: Theme.motionMs; easing.type: Easing.OutCubic } }
            Column {
                id: panelColumn
                x: Theme.px(22); y: Theme.px(10)
                width: panel.width - Theme.px(44)
                spacing: Theme.px(12)

                Text {
                    text: Tr.tr("settings." + page.section)
                    color: Theme.fg
                    font.family: Theme.displayFont
                    font.weight: Font.Bold
                    font.pixelSize: Theme.fs(24)
                }

                // ---- Network
                Column {
                    visible: page.section === "network"
                    width: parent.width
                    spacing: Theme.px(12)
                    InfoRow {
                        visible: !page.netAvailable
                        width: parent.width
                        text: Tr.tr("network.unavailable")
                    }
                    InfoRow {
                        visible: page.offline
                        width: parent.width
                        icon: page.wifiPresent ? "wifi" : "ethernet"
                        crossed: true
                        text: Tr.tr("network.offline")
                        detail: Tr.tr(!page.wifiPresent ? "network.offline.cable" : page.wifiOn ? "network.offline.detail" : "network.offline.wifi_off")
                    }
                    InfoRow {
                        visible: page.limited
                        width: parent.width
                        icon: page.wired ? "ethernet" : "wifi"
                        text: Tr.tr("network.limited")
                        detail: Tr.tr("network.limited.detail")
                    }
                    SettingRow {
                        visible: page.wifiPresent
                        width: parent.width
                        text: Tr.tr("network.wifi")
                        detail: page.wifiPresent && page.network.wifi.hardware_enabled === false ? Tr.tr("network.wifi.hardware") : ""
                        checked: page.wifiOn
                        onActivated: owneetd.put("/v1/network/wifi/enabled", { enabled: !checked }, status => {
                            if (status >= 300 || status === 0) page.failed("error.network");
                        })
                    }
                    InfoRow {
                        visible: page.netAvailable && page.network.ethernet && page.network.ethernet.present === true
                        width: parent.width
                        text: Tr.tr("network.cable")
                        value: Tr.tr(page.wired ? "network.cable.on" : "network.cable.off")
                    }
                    Label {
                        visible: page.wifiOn
                        topPadding: Theme.px(8)
                        text: Tr.tr("network.nearby")
                    }
                    Repeater {
                        model: page.wifiOn ? page.wifiNetworks : []
                        Rectangle {
                            id: netRow
                            readonly property bool navigable: true
                            readonly property string kind: "network"
                            readonly property string key: "net:" + modelData.ssid
                            readonly property var net: modelData
                            signal activated()
                            onActivated: modelData.connected ? page.networkOptions(modelData) : page.connectNetwork(modelData)
                            width: parent.width
                            height: Math.max(ssid.implicitHeight, Theme.fs(24)) + Theme.px(22)
                            radius: Theme.radiusS + Theme.px(2)
                            color: Theme.surface
                            border.color: Theme.line
                            border.width: Math.max(1, Theme.px(1))
                            Row {
                                anchors { left: parent.left; leftMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                                spacing: Theme.px(10)
                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Theme.fs(20); height: width
                                    name: "wifi"
                                    level: modelData.strength >= 67 ? 3 : modelData.strength >= 34 ? 2 : 1
                                    color: Theme.fg
                                }
                                FitText {
                                    id: ssid
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(implicitWidth, netRow.width * 0.55)
                                    text: modelData.ssid
                                    color: Theme.fg
                                    font.family: Theme.textFont
                                    font.pixelSize: Theme.fs(14.5)
                                }
                            }
                            Row {
                                anchors { right: parent.right; rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                                spacing: Theme.px(12)
                                Rectangle {          // Connected / Saved
                                    visible: modelData.connected || modelData.known
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: badge.implicitWidth + Theme.px(20)
                                    height: badge.implicitHeight + Theme.px(4)
                                    radius: height / 2
                                    color: modelData.connected ? Theme.accent : Theme.raised
                                    Text {
                                        id: badge
                                        anchors.centerIn: parent
                                        text: Tr.tr(modelData.connected ? "network.connected" : "network.saved")
                                        color: modelData.connected ? Theme.onAccent : Theme.fg
                                        font.family: Theme.textFont
                                        font.pixelSize: Theme.fs(12.5)
                                    }
                                }
                                Text {
                                    visible: modelData.security === "open"
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Tr.tr("network.open")
                                    color: Theme.muted
                                    font.family: Theme.textFont
                                    font.pixelSize: Theme.fs(14.5)
                                }
                                Icon {
                                    visible: modelData.security !== "open"
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Theme.fs(20); height: width
                                    name: "lock"
                                    color: Theme.muted
                                }
                            }
                            FocusFrame {}
                        }
                    }
                    InfoRow {
                        visible: page.wifiOn && page.wifiNetworks.length === 0
                        width: parent.width
                        text: Tr.tr(page.scanning ? "network.searching" : "network.none")
                    }
                    SettingRow {
                        visible: page.wifiOn
                        width: parent.width
                        kind: "action"
                        text: Tr.tr("network.scan")
                        value: page.scanning ? Tr.tr("network.searching") : ""
                        onActivated: page.refreshNetworks(true)
                    }
                }

                // ---- Controllers and Bluetooth
                Column {
                    visible: page.section === "controllers"
                    width: parent.width
                    spacing: Theme.px(12)
                    Label { text: Tr.tr("pad.connected") }
                    Repeater {
                        model: page.controllers
                        Rectangle {
                            id: padRow
                            readonly property bool navigable: true
                            readonly property string kind: "pad"
                            readonly property string key: "pad:" + modelData.id
                            // A percentage when the driver gives one, otherwise a level
                            readonly property var battery: {
                                const levels = { full: 1, high: 0.75, normal: 0.5, low: 0.2, critical: 0.08 };
                                if (modelData.battery !== undefined)
                                    return { fill: modelData.battery / 100, text: modelData.battery + "%" };
                                if (levels[modelData.battery_level] !== undefined)
                                    return { fill: levels[modelData.battery_level], text: "" };
                                return null;
                            }
                            signal activated()
                            onActivated: page.controllerOptions(Object.assign({ device: page.bluetoothDevice(modelData) }, modelData))
                            width: parent.width
                            height: padLabels.implicitHeight + Theme.px(22)
                            radius: Theme.radiusS + Theme.px(2)
                            color: Theme.surface
                            border.color: Theme.line
                            border.width: Math.max(1, Theme.px(1))
                            Icon {
                                id: padIcon
                                anchors { left: parent.left; leftMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                                width: Theme.fs(20); height: width
                                name: "controller"
                                color: Theme.fg
                            }
                            Column {
                                id: padLabels
                                anchors { left: padIcon.right; leftMargin: Theme.px(10); verticalCenter: parent.verticalCenter }
                                width: parent.width * 0.6
                                spacing: Theme.px(2)
                                FitText {
                                    width: parent.width
                                    text: modelData.name
                                    color: Theme.fg
                                    font.family: Theme.textFont
                                    font.pixelSize: Theme.fs(14.5)
                                }
                                Text {
                                    text: Tr.tr("pad.connection." + (["usb", "bluetooth", "dongle"].indexOf(modelData.connection) >= 0 ? modelData.connection : "other"))
                                    color: Theme.muted
                                    font.family: Theme.textFont
                                    font.pixelSize: Theme.fs(12.5)
                                }
                            }
                            Row {
                                visible: padRow.battery !== null
                                anchors { right: parent.right; rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                                spacing: Theme.px(6)
                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Theme.fs(20); height: width
                                    name: "battery"
                                    fill: padRow.battery ? padRow.battery.fill : 1
                                    color: Theme.muted
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: padRow.battery ? padRow.battery.text : ""
                                    color: Theme.muted
                                    font.family: Theme.textFont
                                    font.pixelSize: Theme.fs(14.5)
                                }
                            }
                            FocusFrame {}
                        }
                    }
                    InfoRow {
                        visible: page.controllers.length === 0
                        width: parent.width
                        text: Tr.tr("pad.none")
                    }
                    SettingRow {
                        visible: page.bluetooth !== null && page.bluetooth.adapter
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("pad.pair")
                        detail: Tr.tr("pad.pair.detail")
                        onActivated: page.pairController()
                    }
                    InfoRow {
                        visible: page.bluetooth === null || !page.bluetooth.adapter
                        width: parent.width
                        text: Tr.tr("pad.no_bluetooth")
                        detail: Tr.tr("pad.no_bluetooth.detail")
                    }
                    Label {
                        visible: page.knownDevices.length > 0
                        topPadding: Theme.px(8)
                        text: Tr.tr("pad.known")
                    }
                    Repeater {
                        model: page.knownDevices
                        SettingRow {
                            readonly property string key: "dev:" + modelData.address
                            width: parent.width
                            kind: "action"
                            text: modelData.name
                            value: modelData.connected ? Tr.tr("pad.device.connected") : ""
                            readonly property bool device: true
                            onActivated: page.deviceOptions(modelData)
                        }
                    }
                }

                // ---- Sound
                Column {
                    visible: page.section === "audio"
                    width: parent.width
                    spacing: Theme.px(12)
                    InfoRow {
                        visible: page.audio !== null && !page.audio.available
                        width: parent.width
                        text: Tr.tr("sound.unavailable")
                    }
                    // Mute first: while it is on, nothing else here would be heard (owner, 2026-10-10)
                    SettingRow {
                        visible: page.output !== null
                        width: parent.width
                        text: Tr.tr("sound.mute")
                        checked: page.muted
                        onActivated: owneetd.put("/v1/audio/mute", { muted: !checked })
                    }
                    SettingRow {
                        visible: page.output !== null && !page.muted
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("sound.output")
                        value: page.output ? page.output.name : ""
                        onActivated: page.chooseOutput(page.audio.outputs, page.audio.output)
                    }
                    SettingSlider {
                        visible: page.output !== null && !page.muted
                        width: parent.width
                        text: Tr.tr("sound.volume")
                        value: page.audio ? page.audio.volume : 0
                        onMoved: owneetd.put("/v1/audio/volume", { volume: value })
                    }
                    SettingRow {
                        visible: !page.muted
                        width: parent.width
                        text: Tr.tr("sound.interface")
                        checked: Theme.uiSounds
                        onActivated: Theme.uiSounds = !Theme.uiSounds
                    }
                    SettingSlider {
                        visible: Theme.uiSounds && !page.muted
                        width: parent.width
                        text: Tr.tr("sound.interface.volume")
                        value: Theme.uiSoundsVolume
                        onMoved: Theme.uiSoundsVolume = value
                    }
                }

                // ---- Display
                Column {
                    visible: page.section === "display"
                    width: parent.width
                    spacing: Theme.px(12)
                    InfoRow {
                        visible: page.display === null
                        width: parent.width
                        text: Tr.tr("display.unavailable")
                    }
                    InfoRow {                    // the reduced (cage) session drives the screens itself
                        visible: page.display !== null && !page.display.available
                        width: parent.width
                        text: Tr.tr("display.reduced")
                        detail: Tr.tr("display.reduced.detail")
                    }
                    SettingRow {
                        visible: page.display !== null && page.display.available && page.screens.length > 1
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("display.screen")
                        detail: Tr.tr("display.screen.detail")
                        value: page.screenName(page.activeScreen)
                        onActivated: page.chooseDisplay("screen", page.display)
                    }
                    InfoRow {
                        visible: page.screens.length === 1
                        width: parent.width
                        text: Tr.tr("display.one")
                        value: page.screenName(page.screens[0])
                    }
                    // No brightness here in Wave 1 (owner, 2026-11-12: it did nothing on the FrankenPC);
                    // brightness comes back in Wave 2 (owneetd keeps /v1/display/brightness)
                    SettingRow {
                        visible: page.modes.length > 0
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("display.resolution")
                        value: page.display && page.display.mode !== "auto" ? page.resolutionOf(page.display.mode) : Tr.tr("display.auto")
                        onActivated: page.chooseDisplay("resolution", page.display)
                    }
                    SettingRow {
                        visible: page.modes.length > 0
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("display.rate")
                        value: page.display && page.display.mode !== "auto" ? page.rateOf(page.display.mode) : Tr.tr("display.auto")
                        onActivated: page.chooseDisplay("rate", page.display)
                    }
                    InfoRow {                    // a laptop's own screen keeps its native mode
                        visible: page.activeScreen !== null && page.activeScreen.internal && page.display.available
                        width: parent.width
                        text: Tr.tr("display.native")
                    }
                    // For a TV that cuts the edges of the picture (3y, approved demo 3.9c-display-area);
                    // it replaces "Show TV safe area" in Appearance
                    SettingRow {
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("area.title")
                        detail: Tr.tr("area.detail")
                        value: Theme.areaX === 0 && Theme.areaY === 0 ? Tr.tr("area.full")
                               : Tr.tr("area.size", { w: page.displayAreaPercent(Theme.areaX), h: page.displayAreaPercent(Theme.areaY) })
                        onActivated: page.adjustDisplayArea()
                    }
                }

                // ---- Appearance
                Column {
                    visible: page.section === "appearance"
                    width: parent.width
                    spacing: Theme.px(12)
                    SettingRow {
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("appearance.palette")
                        value: Tr.tr("palette." + Theme.paletteKey)
                        swatches: { const c = Theme.palette(Theme.paletteKey).c; return [c[0], c[2], c[6], c[4]]; }
                        onActivated: page.openPalettes()
                    }
                    Label { text: Tr.tr("appearance.text_size") }
                    Row {
                        id: sizes
                        width: parent.width
                        spacing: Theme.px(6)
                        readonly property real cell: (width - spacing * 3) / 4
                        Repeater {
                            model: [[0.9, "S"], [1.0, "M"], [1.2, "L"], [1.4, "XL"]]
                            Choice {
                                width: sizes.cell
                                text: modelData[1]
                                chosen: Theme.textScale === modelData[0]
                                onActivated: Theme.textScale = modelData[0]
                            }
                        }
                    }
                    Label { text: Tr.tr("appearance.button_prompts") }
                    Row {
                        id: glyphSets
                        width: parent.width
                        spacing: Theme.px(6)
                        readonly property real cell: (width - spacing * 3) / 4
                        Repeater {
                            model: [["auto", Tr.tr("appearance.auto")], ["xbox", "Xbox"], ["ps", "PlayStation"], ["nintendo", "Nintendo"]]
                            Choice {
                                width: glyphSets.cell
                                text: modelData[1]
                                chosen: Theme.glyphSetting === modelData[0]
                                onActivated: Theme.glyphSetting = modelData[0]
                            }
                        }
                    }
                    SettingRow {
                        width: parent.width
                        text: Tr.tr("appearance.reduce_motion")
                        detail: Tr.tr("appearance.reduce_motion.detail")
                        checked: Theme.reduceMotion
                        onActivated: Theme.reduceMotion = !Theme.reduceMotion
                    }
                }

                // ---- Language
                Column {
                    visible: page.section === "language"
                    width: parent.width
                    spacing: Theme.px(12)
                    SettingRow {
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("appearance.language")
                        value: Tr.languageName(Tr.language)
                        onActivated: page.openLanguages()
                    }
                    SettingRow {
                        visible: page.keyboardLayouts.length > 0
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("language.keyboard")
                        detail: Tr.tr("language.keyboard.detail")
                        value: Theme.keyboardSetting === "same"
                            ? Tr.tr("language.keyboard.same", { layout: Tr.tr("keyboard." + page.keyboardLayout) })
                            : Tr.tr("keyboard." + Theme.keyboardSetting)
                        onActivated: page.chooseKeyboard(page.keyboardLayouts, Theme.keyboardSetting)
                    }
                    // the time zone: a city (the one chosen, for zones with several), never guessed
                    SettingRow {
                        readonly property string zone: page.time ? page.time.zone : ""
                        readonly property string city: TimeZones.cityOf(zone, api.memory.has("city") ? api.memory.get("city") : "")
                        visible: page.time !== null
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("language.time_zone")
                        detail: Tr.tr("language.time_zone.detail")
                        value: (city !== "" ? Tr.tr("city." + city) : zone) + " · " + TimeZones.utcLabel(zone)
                        onActivated: page.openTimeZones()
                    }
                    // the date and time: from the internet, or by hand without it
                    SettingRow {
                        visible: page.time !== null
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("language.time")
                        detail: page.online ? Tr.tr("language.time.net") : Tr.tr("language.time.pc")
                        value: {
                            if (!page.time) return "";
                            const d = String(page.time.date).split("-");    // 29/10/2026 21:14
                            return (d.length === 3 ? d[2] + "/" + d[1] + "/" + d[0] + " " : "") + page.time.time;
                        }
                        onActivated: page.openClock()
                    }
                }

                // ---- Storage
                Column {
                    visible: page.section === "storage"
                    width: parent.width
                    spacing: Theme.px(12)
                    Repeater {
                        model: page.volumes
                        InfoRow {
                            // 6.7: every disk but the console's own can be prepared for games
                            readonly property var disk: page.diskOf(modelData)
                            readonly property string kind: "disk"
                            readonly property string key: "volume:" + modelData.key
                            selectable: disk !== null && !page.live
                            onActivated: page.prepareDisk(disk, page.disks, modelData.name || disk.model)
                            width: parent.width
                            text: modelData.name || Tr.tr("disk.internal")
                            value: Tr.tr("disk.of", { free: GameInfo.size(modelData.free), total: GameInfo.size(modelData.total) })
                            detail: modelData.key === "internal" ? Tr.tr("disk.console")
                                    : modelData.readOnly ? Tr.tr(modelData.why === "windows" ? "disk.note.windows" : "disk.note.readonly") : ""
                            Rectangle {
                                width: parent.width; height: Theme.px(6); radius: height / 2
                                color: Theme.raised
                                Rectangle {
                                    width: parent.width * Math.min(1, 1 - modelData.free / modelData.total)
                                    height: parent.height; radius: height / 2
                                    color: Theme.accent
                                }
                            }
                        }
                    }
                    Repeater {
                        model: page.unreadyDisks
                        InfoRow {
                            readonly property string kind: "disk"
                            readonly property string key: "disk:" + modelData.path
                            selectable: !page.live
                            onActivated: page.prepareDisk(modelData, page.disks, modelData.model || modelData.path)
                            width: parent.width
                            text: modelData.model || modelData.path
                            value: GameInfo.size(modelData.size)
                            detail: Tr.tr("disk.notready")
                        }
                    }
                    Text {
                        visible: page.live
                        width: parent.width
                        topPadding: Theme.px(4)
                        text: Tr.tr("disk.prep.live")
                        color: Theme.muted
                        font.family: Theme.textFont
                        font.pixelSize: Theme.fs(14.5)
                        wrapMode: Text.Wrap
                    }
                }

                // ---- System
                Column {
                    visible: page.section === "system"
                    width: parent.width
                    spacing: Theme.px(12)
                    InfoRow {
                        width: parent.width
                        text: Tr.tr("system.version")
                        value: page.live ? Tr.tr("live.version", { v: systemInfo.version || "—" }) : (systemInfo.version || "—")
                    }
                    SettingRow {
                        visible: page.live
                        width: parent.width
                        kind: "action"
                        text: Tr.tr("live.install.pc")
                        detail: Tr.tr("live.install.pc.detail")
                        badge: Tr.tr("prompt.install")
                        onActivated: page.install()
                    }
                    InfoRow {
                        visible: page.live
                        width: parent.width
                        text: Tr.tr("live.updates")
                        value: Tr.tr("live.updates.later")
                    }
                    InfoRow {                   // what Windows games need, downloaded once (4.5)
                        visible: page.windowsText !== ""
                        width: parent.width
                        text: Tr.tr("system.windows")
                        detail: Tr.tr("system.windows.detail")
                        value: page.windowsText
                    }
                    SettingRow {                // the update: check, install, restart (7.1)
                        readonly property var row: page.updatesOnline ? page.updateRow() : ({})
                        visible: page.updatesOnline
                        width: parent.width
                        kind: "action"
                        text: row.text || ""
                        detail: row.detail || ""
                        value: row.value || ""
                        badge: row.badge || ""
                        onActivated: page.openSystemUpdate()
                    }
                    SettingRow {
                        visible: page.updatesOnline
                        width: parent.width
                        kind: "action"
                        text: Tr.tr("upd.prev")
                        detail: page.updatesOnline ? page.previousDetail() : ""
                        onActivated: page.goBackVersion()
                    }
                    SettingRow {                // any older version (7.1b)
                        visible: page.updatesOnline
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("upd.other")
                        detail: Tr.tr("upd.other.sub")
                        onActivated: page.otherVersions()
                    }
                    SettingRow {
                        visible: !page.live && !page.updatesOnline
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("system.updates")
                        detail: Tr.tr(page.updatesFromStick ? "system.updates.stick" : "system.updates.later")
                        onActivated: page.updatesFromStick ? page.checkUpdates() : page.notYet()
                    }
                    Label { text: Tr.tr("system.power") }
                    Row {
                        id: power
                        width: parent.width
                        spacing: Theme.px(12)
                        readonly property real cell: (width - spacing * 2) / 3
                        Repeater {
                            model: ["suspend", "restart", "shutdown"]
                            Rectangle {
                                readonly property bool navigable: true
                                signal activated()
                                width: power.cell
                                height: powerText.implicitHeight + Theme.px(24)
                                radius: Theme.radiusS + Theme.px(2)
                                color: Theme.surface
                                border.color: Theme.line
                                border.width: Math.max(1, Theme.px(1))
                                onActivated: page.confirmPower(modelData)
                                Text {
                                    id: powerText
                                    anchors.centerIn: parent
                                    text: Tr.tr("system.power." + modelData)
                                    color: Theme.fg
                                    font.family: Theme.textFont
                                    font.pixelSize: Theme.fs(14.5)
                                }
                                FocusFrame {}
                            }
                        }
                    }
                    Label { text: Tr.tr("system.about") }
                    SettingRow {
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("system.credits")
                        detail: Tr.tr("system.credits.detail")
                        onActivated: page.openCredits()
                    }
                }

                // ---- Advanced (6.11, approved demo design/demos/6.11-file-manager.html)
                Column {
                    visible: page.section === "advanced"
                    width: parent.width
                    spacing: Theme.px(12)
                    SettingRow {
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("advanced.files")
                        detail: Tr.tr("advanced.files.detail")
                        onActivated: page.openFiles()
                    }
                    // 6.12 (open item 44): the USB disks to unplug; with none, the row says so
                    SettingRow {
                        readonly property bool any: page.volumes.some(v => v.key !== "internal" && v.usb === true)
                        width: parent.width
                        kind: "picker"
                        text: Tr.tr("advanced.remove")
                        detail: Tr.tr(any ? "advanced.remove.detail" : "advanced.remove.none")
                        onActivated: if (any) page.removeDisk()
                    }
                }
            }
        }
    }
}
