// SPDX-License-Identifier: GPL-3.0-or-later
// The Apps section ([[step-5.7-apps-page]], approved demos design/demos/5.7-apps-page.html and
// 5.7b-apps-section.html, open item 39): every app, a section between Library and Settings, also
// opened by "All apps" (the home's sixth place with more than six apps). The tiles of the home,
// larger, five to a row: the built-in apps first (Videos, Music, the store), then the catalogue's
// apps, the installed ones before the missing ones (foundation/apps.js). The Library's row of
// filters: All, Games, Media, Local, Online, each with its count (LT / RT); the Library's disks at the right of the
// title (up from the first row, A their window) and a sort on Y: default order, name, most used (approved demo
// 5.7c, open item 42). The home grid's buttons
// ([[controller-input-map]], "The Apps section"): A opens the app or installs a missing one, Menu
// its options (Remove; on Steam's tile, close Steam while it runs), B the quick menu as on the
// Library, the right stick scrolls; the grid goes round like the library's.
import QtQuick 2.15
import "foundation"
import "foundation/apps.js" as Apps

FocusScope {
    id: page
    // The web apps of the catalogue (owneetd): { id, nameKey, icon, installed, busy, sizeMiB }
    property var webApps: []
    property var steamApp: null                // 5.0.1: Steam's catalogue entry (its tile: missing, installing, installed)
    property var running: null                 // the running game, web app or player: { id, name, kind, started }
    property string playerKind: ""             // the player's page: "videos", "music"
    property bool steamRunning: false          // Steam runs (hidden or not): Menu on its tile closes it
    signal openWebApp(var app)                 // A on a web app: install it, or open it
    signal webAppOptions(var app)              // Menu on a web app
    signal openAppOptions(var app)             // 5.7d: Menu on the open app's tile: Resume, Close (Remove)
    signal openMedia(string kind)              // the Videos or Music tile
    signal openStore()
    signal steamOptions()
    signal leave()                             // B: the quick menu, as on the Library
    signal chooseSort()                        // Y: the sort's window (5.7c)
    signal openDisks(var volumes)              // A on the disks: their window, as the Library's
    property string sort: "fixed"              // saved by the shell
    property var uses: ({})                    // each app's openings (the shell's), for "most used"
    // the disks, as the Library's: refreshed whenever the section is shown
    property var volumes: []
    function refreshVolumes() { volumes = storage.volumes(); }
    onVisibleChanged: if (visible) refreshVolumes()
    function appName(key) {
        if (key === "videos" || key === "music" || key === "store") return Tr.tr("app." + key);
        const w = webApp(key.slice(4));
        return w ? Tr.tr(w.nameKey) : key;
    }

    readonly property int columns: 5
    function webApp(id) { return webApps.find(a => a.id === id) || null; }
    readonly property bool mediaOpen: running !== null && running.kind === "media"
    // 5.7b: the filters, and an app's kinds for them (a catalogue app's from its kind)
    readonly property var filters: Apps.FILTERS
    property string filter: "all"
    function kindsOf(key) { const w = key.startsWith("web:") ? webApp(key.slice(4)) : null; return Apps.kindsOf(key, w ? w.kind : ""); }
    readonly property var allKeys: Apps.pageOrder(Apps.fixedOrder(webApps))
    function count(f) { return allKeys.filter(k => Apps.matches(kindsOf(k), f)).length; }
    function setFilter(step) {
        remember();
        filter = filters[(filters.indexOf(filter) + step + filters.length) % filters.length];
        Nav.feedback("tab");
    }
    function isOpen(app) { return app !== null && running !== null && running.id === (app.kind === "store" ? "steam" : "web:" + app.id); }
    // 5.7d (open item 45): the open app's tile (a web app, or Videos / Music while the player plays)
    function openTile(t) {
        return t !== null && ((t.webApp !== null && isOpen(t.webApp)) || (t.mediaKind !== "" && mediaOpen && playerKind === t.mediaKind));
    }

    // The page's order, changed only when it changes: the tiles stay while an app is installed or
    // removed; when one moves, the selection follows it
    readonly property var keysNow: Apps.sortKeys(allKeys.filter(k => Apps.matches(kindsOf(k), filter)), sort, appName, uses)
    property var keys: []
    onKeysNowChanged: {
        if (keysNow.join() === keys.join()) return;
        keys = keysNow;
        Qt.callLater(keepSelected);
    }
    Component.onCompleted: { keys = keysNow; refreshVolumes(); }
    // a new sort selects the first app, as in demo 5.7c
    onSortChanged: selectedKey = keysNow.length ? keysNow[0] : ""
    property string selectedKey: ""
    function remember() { selectedKey = grid.currentItem ? grid.currentItem.key : ""; }
    function select(i) {
        grid.currentIndex = Math.max(0, Math.min(i, keys.length - 1));
        grid.positionViewAtIndex(grid.currentIndex, GridView.Contain);
        remember();
    }
    function keepSelected() { const i = keys.indexOf(selectedKey); select(i >= 0 ? i : 0); }
    function focusStart() { select(0); grid.forceActiveFocus(); }
    // Back from the Videos or Music page opened here: the selection on its tile
    function focusApp(key) { select(Math.max(0, keys.indexOf(key))); grid.forceActiveFocus(); }

    // The prompt bar follows the selected tile, as on the home screen
    readonly property var prompts: {
        const P = (b, l) => ({ buttons: b, label: Tr.tr(l) });
        const t = grid.currentItem;
        let out = [];
        if (disks.activeFocus)
            out = [P(["a"], "prompt.disks")];
        else if (t && t.webApp)
            out = t.webApp.busy ? [] : [P(["a"], isOpen(t.webApp) && t.webApp.kind !== "store" ? "prompt.resume" : t.webApp.installed ? "prompt.open" : "prompt.install"),
                                        P(["menu"], "prompt.options")];
        else if (t && t.steamStore && steamRunning)
            out = [P(["a"], "prompt.open"), P(["menu"], "prompt.options")];
        else if (t && openTile(t))               // Videos or Music while the player plays (5.7d)
            out = [P(["a"], "prompt.open"), P(["menu"], "prompt.options")];
        else if (t)
            out = [P(["a"], "prompt.open")];
        return out.concat([P(["y"], "prompt.sort"), P(["lt", "rt"], "prompt.filter"), P(["b"], "prompt.menu")]);
    }

    // ---- Header: the page's name, how many apps there are, and the disks (5.7c, as the Library's)
    Item {
        id: header
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: Math.max(title.height, disks.height)
        Text {
            id: title
            anchors.bottom: parent.bottom
            text: Tr.tr("apps.title")
            color: Theme.fg
            font.family: Theme.displayFont
            font.weight: Font.Bold
            font.pixelSize: Theme.fs(40)
        }
        Text {
            anchors { left: title.right; leftMargin: Theme.px(14); right: disks.left; rightMargin: Theme.px(14); baseline: title.baseline }
            text: Tr.trn("apps.count", page.allKeys.length)
            color: Theme.muted
            elide: Text.ElideRight
            font.family: Theme.textFont
            font.pixelSize: Theme.fs(17)
        }
        Rectangle {
            // Up to two disks; with more, one summary (overflow rule, [[home-and-library]]), as the Library's
            id: disks
            readonly property bool navigable: true
            visible: page.volumes.length > 0
            anchors { right: parent.right; bottom: parent.bottom }
            width: diskRow.width + Theme.px(24)
            height: diskRow.height + Theme.px(16)
            radius: Theme.radiusM
            color: "transparent"
            Row {
                id: diskRow
                anchors.centerIn: parent
                spacing: Theme.px(22)
                Repeater {
                    model: {
                        const v = page.volumes;
                        if (v.length <= 2) return v;
                        const free = v.reduce((s, d) => s + d.free, 0), total = v.reduce((s, d) => s + d.total, 0);
                        return [{ summary: true, count: v.length, free: free, total: total }];
                    }
                    Column {
                        spacing: Theme.px(5)
                        width: Math.max(Theme.px(150), label.implicitWidth)
                        Text {
                            id: label
                            text: modelData.summary
                                ? Tr.tr("disks.summary", { n: modelData.count, free: GameInfo.size(modelData.free) })
                                : Tr.tr("disk.free", { name: modelData.name || Tr.tr("disk.internal"), free: GameInfo.size(modelData.free) })
                            color: Theme.muted
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(12.5)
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
                    }
                }
            }
            FocusFrame {}
            Keys.onPressed: {
                const a = Nav.action(event);
                if (a === "down" && grid.count > 0) { Nav.feedback("move"); grid.forceActiveFocus(); }
                else if (a === "up" || a === "left" || a === "right" || a === "down") Nav.feedback("edge");
                else if (a === "accept") { Nav.feedback("confirm"); page.openDisks(page.volumes); }
                else if (a === "filter-prev" || a === "filter-next") page.setFilter(a === "filter-next" ? 1 : -1);
                else if (a === "page") page.chooseSort();
                else if (a === "back") page.leave();
                else return;
                event.accepted = true;
            }
        }
    }

    // ---- Filters (LT / RT), as the Library's
    Item {
        id: filterBar
        anchors { left: parent.left; right: parent.right; top: header.bottom; topMargin: Theme.px(14) }
        height: chips.height
        Row {
            id: chips
            spacing: Theme.px(8)
            Glyph { button: "lt"; color: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
            Repeater {
                model: page.filters
                Rectangle {
                    readonly property bool on: modelData === page.filter
                    anchors.verticalCenter: parent.verticalCenter
                    width: chipText.implicitWidth + Theme.px(30)
                    height: chipText.implicitHeight + Theme.px(12)
                    radius: height / 2
                    color: on ? Theme.accent : Theme.surface
                    border.color: on ? Theme.accent : Theme.line
                    border.width: Math.max(1, Theme.px(1))
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: Tr.tr("apps.filter." + modelData) + "  " + page.count(modelData)
                        color: parent.on ? Theme.onAccent : Theme.muted
                        font.family: Theme.textFont
                        font.weight: parent.on ? Font.Medium : Font.Normal
                        font.pixelSize: Theme.fs(14.5)
                    }
                }
            }
            Glyph { button: "rt"; color: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
        }
        Row {                                   // the current sort (Y), as the Library's
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: Theme.px(8)
            Glyph { button: "y"; color: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Tr.tr("apps.sort." + page.sort)
                color: Theme.muted
                font.family: Theme.textFont
                font.pixelSize: Theme.fs(14.5)
            }
        }
    }

    // ---- The grid: it scrolls with the selection and keeps room for the focus ring at both ends
    GridView {
        id: grid
        readonly property real ring: Theme.px(18)
        readonly property real gap: Theme.px(16)
        anchors {
            left: parent.left; right: parent.right; top: filterBar.bottom; bottom: parent.bottom
            leftMargin: -ring; rightMargin: -ring; topMargin: Theme.px(18) - ring
        }
        // the cells are laid out in the width without the margins: the right margin is one gap
        // smaller, so that five tiles and four gaps fill the page exactly
        leftMargin: ring; rightMargin: ring - gap; topMargin: ring; bottomMargin: ring
        clip: true
        focus: true
        model: page.keys
        cellWidth: Math.floor((width - 2 * ring + gap) / page.columns)
        cellHeight: Theme.fs(128) + gap
        keyNavigationEnabled: false             // the keys below move the selection
        highlightRangeMode: GridView.ApplyRange
        preferredHighlightBegin: ring
        preferredHighlightEnd: height - ring
        highlightMoveDuration: Theme.motionMs
        delegate: AppTile {
            big: true
            focus: true
            width: grid.cellWidth - grid.gap
            key: modelData
            webApp: key.startsWith("web:") ? page.webApp(key.slice(4)) : key === "store" ? page.steamApp : null
            open: (webApp !== null && page.isOpen(webApp)) || (mediaKind !== "" && page.mediaOpen && page.playerKind === mediaKind)
        }
        Keys.onPressed: {
            const a = Nav.action(event);
            const t = currentItem;
            const n = count, cols = page.columns;
            const i = currentIndex, row = Math.floor(i / cols), col = i % cols, rows = Math.ceil(n / cols);
            const rowLength = r => Math.min(cols, n - r * cols);
            // round, like the library's grid: left / right at a row's edge to its other end, down /
            // up from the last / first row to the first / last, the same column or the row's last
            let target = -1;
            if (n === 0) target = -1;
            else if (a === "up" && row === 0 && disks.visible) {
                Nav.feedback("move");                  // from the first row up to the disks (5.7c)
                page.remember();
                disks.forceActiveFocus();
                event.accepted = true;
                return;
            }
            else if (a === "left") target = col > 0 ? i - 1 : row * cols + rowLength(row) - 1;
            else if (a === "right") target = col < rowLength(row) - 1 ? i + 1 : row * cols;
            else if (a === "up" || a === "down") {
                const r = ((a === "down" ? row + 1 : row - 1) + rows) % rows;
                target = r * cols + Math.min(col, rowLength(r) - 1);
            }
            if (target >= 0) {
                if (target === i) {
                    Nav.feedback("edge");
                } else {
                    Nav.feedback("move");
                    page.select(target);
                }
            } else if (Nav.listKeys(grid, a)) {         // the right stick: a page at a time
                page.remember();
            } else if (a === "accept" && t) {
                Nav.feedback("confirm");
                if (t.webApp) page.openWebApp(t.webApp);
                else if (t.mediaKind !== "") page.openMedia(t.mediaKind);
                else if (t.steamStore) page.openStore();
            } else if (a === "options" && t && page.openTile(t)) {
                page.openAppOptions(page.running);
            } else if (a === "options" && t && t.webApp && !t.webApp.busy) {
                page.webAppOptions(t.webApp);
            } else if (a === "options" && t && t.steamStore && page.steamRunning) {
                page.steamOptions();
            } else if (a === "page") {
                page.chooseSort();
            } else if (a === "filter-prev" || a === "filter-next") {
                page.setFilter(a === "filter-next" ? 1 : -1);
            } else if (a === "back") {
                page.leave();
            } else {
                return;
            }
            event.accepted = true;
        }
    }
    Text {                                      // nothing to show for this filter
        visible: grid.count === 0
        anchors { horizontalCenter: grid.horizontalCenter; top: grid.top; topMargin: Theme.px(118) }
        text: Tr.tr("apps.empty.filter")
        color: Theme.fg
        font.family: Theme.displayFont
        font.weight: Font.Bold
        font.pixelSize: Theme.fs(24)
    }
}
