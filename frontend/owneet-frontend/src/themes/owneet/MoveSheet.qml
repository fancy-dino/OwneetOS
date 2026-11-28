// SPDX-License-Identifier: GPL-3.0-or-later
// Moving and copying games between disks ([[step-6.6-moving-games-and-media-between-disks]],
// approved demo design/demos/6.6-moving-games.html): Menu → "Move to another disk" lists the other
// disks with their free space (one without room, or read only, is off and says why; the one with
// the most room first); the confirmation with the switch "Remove the original after the copy is
// checked" (off: a copy); then the steps, each ticked when done: the copy (Cancel, or B, asks
// "Stop?" first and the copy waits), the check of the copy, and only then the original removed
// (owneetd: /v1/moves, "moves.changed"). A copy that fails its check is removed and the original
// stays untouched: "The copy did not work" with Close (selected) and Try again; with several games
// a summary. A Steam game: Steam moves it (its storage settings). A USB disk with games plugged
// in: "Play from here / Copy to the console", then which games (approved demo 6.6b: a switch per
// game and "All games", all on at first; the button below copies the ones that are on, selected at
// first so that one A copies them all; a disk with one game skips it), then which disk (the
// originals stay); B goes back one window. Approved demo 6.6c: next to "Copy", each game has a
// "Remove the original" switch (off at first, only for a copied game, never on a read-only disk):
// its original is removed from the USB disk once its copy has passed the check. Approved demo
// 6.6d: the check and the removal of the original show their own percentage and bar, as the copy;
// a copy that keeps the original shows no step for it; copying several games, "Stop?" offers
// "Stop this game" (the next games go on) and "Stop all" while games are left after this one.
// Approved demo 6.6e: Home (owneetd's "home.requested") on the copy's window closes it and the copy
// goes on behind it; the top bar shows it (jobText), the covers of its games their state (badge),
// and A on one of them shows the window again (reopen); one copy at a time; its end, or a copy
// that did not work, with the window closed: a notice.
// Approved demo 4.9b ([[step-4.9-the-users-own-emulators]]): a console of the user's (its emulators and
// its games) moves as a game does, always whole; a disk with a console of that name is off; a USB
// disk's consoles are counted and listed with its games.
// Approved demo 5.0.1a ([[disks]], open item 37): a USB disk's folder "Other" (every kind of file) is
// counted and listed as one more row, copied as a game (its disk chosen, its original removed or
// not) into the destination's own "Other"; files with the same names there: one question first,
// "Keep both" (selected) or "Replace them". A disk with only an "Other": "Copy to the console" or
// "Not now", then the disk. OwneetOS does not handle its files by itself.
import QtQuick 2.15
import "foundation"

Dialog {
    id: root
    property Item theme: null            // diskName(), notify(), openSteam(), readGamesQuietly()
    property var toast: null
    property string mode: ""             // disks, confirm, run, ask, failed, steam, plug, choose
    property var games: []               // [{ dir, title, size }]; a console also { console: true, games }
    property string from: ""             // the disk they are on ("internal" or its folder)
    property string to: ""
    property bool remove: true
    property bool plugged: false         // the USB disk's games, copied to the console
    property var plugGames: []           // all the plugged-in disk's games (games: the ones chosen)
    property bool replace: false         // 5.0.1a: files of "Other" with the same names are replaced
    property var chosen: ({})            // dir → true: the games switched on in "Which games to copy?"
    property var removing: ({})          // dir → true: their originals removed after the check (6.6c)
    property bool fromReadOnly: false    // the plugged-in disk cannot lose its originals
    property string fromWhy: ""          // why it is read only ("windows": not shut down completely)
    property var volumes: []
    property var st: ({ state: "" })     // owneetd's GET /v1/moves
    property bool running: false         // a copy started and not ended, its window shown or not (6.6e)
    readonly property bool consoles: games.some(g => g.console === true)    // 4.9b: other words
    // a plugged-in disk with consoles or a folder "Other": the words for several kinds of items (4.9b, 5.0.1a)
    readonly property bool mixed: plugGames.some(g => g.console === true || g.other === true)
    readonly property var otherItem: plugGames.find(g => g.kind === "other") || null
    // 6.6f: the kept folders (Other, videos, music), and whether a videos or music folder is among them
    readonly property var keptItems: plugGames.filter(g => g.other === true)
    readonly property bool keptMedia: keptItems.some(g => g.kind !== "other")
    readonly property real need: games.reduce((a, g) => a + g.size, 0)
    readonly property string fromName: theme ? theme.diskName(from) : ""
    readonly property string toName: theme ? theme.diskName(to) : ""
    readonly property var current: games[Math.min(st.index || 0, Math.max(0, games.length - 1))] || { title: "" }
    // whether the original of the game being copied is removed after its check
    readonly property bool currentRemove: plugged ? removing[current.dir] === true : remove

    contentWidth: Theme.px(mode === "choose" ? 720 : 620)   // 6.6c: room for the two headings
    scrollTarget: mode === "choose" ? chooseFlick : null
    // the selected switch stays in sight when the games scroll (as VersionsSheet)
    onMoved: if (mode === "choose" && Nav.navigables(chooseList).indexOf(item) >= 0) {
        const y = item.mapToItem(chooseList, 0, 0).y, pad = chooseFlick.pad;
        if (y < chooseFlick.contentY)
            chooseFlick.contentY = Math.max(0, y);
        else if (y + item.height + 2 * pad > chooseFlick.contentY + chooseFlick.height)
            chooseFlick.contentY = Math.min(chooseFlick.contentHeight - chooseFlick.height, y + item.height + 2 * pad - chooseFlick.height);
    }

    // why a disk cannot take the games ("" when it can)
    function why(v) {
        if (v.readOnly)
            return Tr.tr(v.why === "windows" ? "move.readonly" : "disk.note.readonly");
        if (v.free < need)
            return Tr.tr("move.nospace", { size: GameInfo.sizeAuto(need) });
        const taken = games.filter(g => g.console === true && emulators.nameTaken(g.title, v.key));
        if (taken.length > 0)
            return games.length === 1 ? Tr.tr("emu.move.taken") : Tr.tr("emu.move.taken.one", { title: taken[0].title });
        return "";
    }
    function targets() { return volumes.filter(v => v.key !== from); }

    // ---- Menu → Move to another disk
    function openMove(game) {
        const dir = String(game.extra["disk.dir"]);
        games = [{ dir: dir, title: game.title, size: diskGames.folderSize(dir) }];
        from = GameInfo.diskRoot(game);
        plugged = false;
        remove = true;
        showDisks();
    }
    // 4.9b: Menu → Move {console} to another disk
    function consoleOf(game) {
        const dir = String(game.extra["emu.console"]);
        const list = theme ? theme.games.filter(g => GameInfo.emulated(g) && g.extra["emu.console"] === dir) : [];
        return { dir: dir, title: GameInfo.source(game), size: diskGames.folderSize(dir), console: true, games: list.length,
                 emulators: emulators.list(game).length };
    }
    function openConsole(game) {
        games = [consoleOf(game)];
        from = GameInfo.placeRoot(game);
        plugged = false;
        remove = true;
        showDisks();
    }
    // a USB disk with games plugged in (key: its folder)
    function openPlug(key, list) {
        from = key;
        plugged = true;
        remove = false;
        const seen = {};
        plugGames = list.filter(g => GameInfo.emulated(g) && !seen[g.extra["emu.console"]] && (seen[g.extra["emu.console"]] = true)).map(g => consoleOf(g))
            .concat(list.filter(g => !GameInfo.emulated(g))
                    .map(g => ({ dir: String(g.extra["disk.dir"]), title: g.title, size: diskGames.folderSize(String(g.extra["disk.dir"])) })));
        // 5.0.1a / 6.6f: its kept folders (videos, music, then "Other"), one more item each; two of
        // the same kind are told apart by their own names
        const kept = diskGames.keptFolders(key), kinds = {};
        kept.forEach(f => kinds[f.kind] = (kinds[f.kind] || 0) + 1);
        plugGames = plugGames.concat(kept.map(f => ({
            dir: String(f.dir), size: f.size, files: f.files, other: true, kind: String(f.kind),
            title: kinds[f.kind] > 1 ? String(f.dir).split("/").pop() : Tr.tr(f.kind === "other" ? "other.name" : "kept." + f.kind) })));
        replace = false;
        games = plugGames;
        const all = {};
        plugGames.forEach(g => all[g.dir] = true);
        chosen = all;
        removing = ({});
        const v = storage.volumes().find(v => v.key === key);
        fromReadOnly = !!(v && v.readOnly);
        fromWhy = v && v.why ? String(v.why) : "";
        showPlug();
    }
    function showPlug() {
        mode = "plug";
        const cons = plugGames.filter(g => g.console === true).length, kept = keptItems;
        const n = plugGames.length - cons - kept.length;
        const words = [];
        if (n > 0) words.push(Tr.trn("games.count", n));
        if (cons > 0) words.push(Tr.trn("emu.consoles", cons));
        // 6.6f: with videos or music, each folder by its name ("3 games, Videos, Music and Other");
        // only "Other": "the folder Other" (5.0.1a)
        if (keptMedia) kept.forEach(g => words.push(g.title));
        else if (otherItem) words.push(Tr.tr("other.plug.folder", { folder: Tr.tr("other.name") }));
        title = !mixed ? Tr.tr("move.plug.title", { n: n })
              : Tr.tr("emu.plug.title", { what: words.length > 3 ? Tr.tr("emu.plug.and", { a: words.slice(0, -1).join(", "), b: words[words.length - 1] })
                                              : words.length > 2 ? Tr.tr("emu.plug.and3", { a: words[0], b: words[1], c: words[2] })
                                              : words.length > 1 ? Tr.tr("emu.plug.and", { a: words[0], b: words[1] }) : words[0] });
        if (kept.length > 0 && kept.length === plugGames.length) {
            // 5.0.1a: only a folder "Other": its copy, or not now; no word on what it is for. 6.6f: only
            // kept folders with videos or music: watch them from the disk, or copy them (the list first
            // when there are several)
            text = keptMedia ? Tr.tr("kept.plug.only.text")
                 : Tr.tr("other.plug.only.text", { files: Tr.trn("other.plug.files", otherItem.files), size: GameInfo.sizeAuto(otherItem.size) });
            buttons = [{ text: Tr.tr("move.plug.copy"), style: "primary", action: () => kept.length > 1 ? root.showChoose() : root.showDisks() },
                       { text: Tr.tr("other.plug.later"), action: () => root.close() }];
        } else {
            text = Tr.tr("move.plug.text");
            buttons = [{ text: Tr.tr("move.plug.here"), style: "primary", action: () => root.close() },
                       { text: Tr.tr("move.plug.copy"), action: () => plugGames.length > 1 ? root.showChoose() : root.showDisks() }];
        }
        prompts = defaultPrompts;
        backAction = null;
        initialItem = null;
        defaultIndex = 0;
        open(visible);
        if (visible) Qt.callLater(focusDefault);
    }
    // ---- 6.6b / 6.6c: which games to copy, and whose originals go
    readonly property var chosenGames: plugGames.filter(g => chosen[g.dir])
    readonly property bool allRemoved: chosenGames.length > 0 && chosenGames.every(g => removing[g.dir])
    // what happens to the originals (under the list, and in the disk window)
    function originalsNote(list) {
        if (fromReadOnly)
            return Tr.tr(fromWhy === "windows" ? "move.plug.readonly" : "move.plug.readonly.other");
        const r = list.filter(g => removing[g.dir]);
        return r.length === 0 ? Tr.tr("move.plug.where.text")
             : r.length === 1 ? Tr.tr("move.plug.remove.one", { title: r[0].title })
             : Tr.tr(list.some(g => g.console || g.other) ? "emu.plug.remove.many" : "move.plug.remove.many", { n: r.length });
    }
    function goButton() {
        const c = chosenGames;
        const any = mixed;
        const text = c.length === 0 ? Tr.tr(any ? "emu.plug.go.none" : "move.plug.go.none")
                   : c.length === 1 ? Tr.tr("move.plug.go.one", { title: c[0].title, size: GameInfo.sizeAuto(c[0].size) })
                   : Tr.tr(c.some(g => g.console || g.other) ? "emu.plug.go" : "move.plug.go", { n: c.length, size: GameInfo.sizeAuto(c.reduce((a, g) => a + g.size, 0)) });
        return [{ text: text, style: "primary", dim: c.length === 0, action: () => root.chooseDone() }];
    }
    function showChoose() {
        chooseFlick.contentY = 0;
        mode = "choose";
        title = Tr.tr(mixed ? "emu.plug.choose" : "move.plug.choose");
        text = !mixed ? Tr.tr("move.plug.choose.text")
             : Tr.tr("emu.plug.choose.text") + (plugGames.some(g => g.console === true) ? " " + Tr.tr("emu.plug.choose.console") : "");
        if (fromReadOnly) removing = ({});
        buttons = goButton();
        prompts = defaultPrompts;
        backAction = () => root.showPlug();
        initialItem = null;
        defaultIndex = 0;
        Qt.callLater(focusDefault);   // the button: one A copies them all
    }
    // A on a switch: it changes in place, the selection stays on it. A game no longer copied keeps
    // no "Remove the original".
    function toggle(dir) {
        const c = Object.assign({}, chosen), r = Object.assign({}, removing);
        if (dir === "") {             // All games
            const all = chosenGames.length === plugGames.length;
            plugGames.forEach(g => { c[g.dir] = !all; if (all) r[g.dir] = false; });
        } else {
            c[dir] = !c[dir];
            if (!c[dir]) r[dir] = false;
        }
        chosen = c;
        removing = r;
        buttons = goButton();
    }
    function toggleRemove(dir) {
        if (fromReadOnly)
            return;
        const r = Object.assign({}, removing);
        if (dir === "") {             // All games: the copied ones
            const all = allRemoved;
            chosenGames.forEach(g => r[g.dir] = !all);
        } else if (chosen[dir]) {
            r[dir] = !r[dir];
        }
        removing = r;
    }
    function chooseDone() {
        if (chosenGames.length === 0) {
            Nav.feedback("edge");
            return;
        }
        games = chosenGames;
        showDisks();
    }
    function openSteam(game) {
        mode = "steam";
        title = Tr.tr("move.steam.title");
        text = Tr.tr("move.steam.text", { title: game.title });
        buttons = [{ text: Tr.tr("move.steam.open"), style: "primary", action: () => { root.close(true); if (root.theme) root.theme.openSteam("storage"); } },
                   { text: Tr.tr("prompt.cancel"), action: () => root.close() }];
        prompts = defaultPrompts;
        backAction = null;
        initialItem = null;
        defaultIndex = 0;
        open();
    }
    function showDisks() {
        volumes = storage.volumes();
        mode = "disks";
        title = plugged ? (games.length === 1 ? Tr.tr("move.plug.where.one", { title: games[0].title, size: GameInfo.sizeAuto(need) })
                                              : Tr.tr(games.some(g => g.console || g.other) ? "emu.plug.where" : "move.plug.where", { n: games.length, size: GameInfo.sizeAuto(need) }))
                        : Tr.tr("move.title", { title: games[0].title });
        text = plugged ? originalsNote(games)
                       : consoles ? Tr.tr("emu.move.where", { size: GameInfo.sizeAuto(need), emulators: Tr.trn("emu.emulators", games[0].emulators),
                                                             games: Tr.trn("games.count", games[0].games), disk: fromName })
                       : Tr.tr("move.where", { size: GameInfo.sizeAuto(need), disk: fromName });
        buttons = [];
        prompts = defaultPrompts;
        // a plugged-in disk: B goes back one window (demo 6.6b)
        backAction = !plugged ? null : plugGames.length > 1 ? () => root.showChoose() : () => root.showPlug();
        // the usable disk with the most room first
        const best = targets().filter(v => why(v) === "").sort((a, b) => b.free - a.free)[0];
        initialItem = null;
        open(visible);
        Qt.callLater(() => {
            const rows = Nav.navigables(diskList);
            const row = rows.find(r => best && r.key === best.key) || rows[0];
            if (row) focusItem(row);
        });
    }
    function confirm(key) {
        to = key;
        mode = "confirm";
        title = Tr.tr("move.confirm", { title: games[0].title, disk: toName });
        text = Tr.tr(consoles ? "emu.move.confirm.text" : "move.confirm.text", { size: GameInfo.sizeAuto(need) });
        buttons = [{ text: Tr.tr("move.start"), style: "primary", action: () => root.start() },
                   { text: Tr.tr("move.back"), action: () => root.showDisks() }];
        backAction = () => root.showDisks();
        initialItem = null;
        defaultIndex = 0;
        Qt.callLater(focusDefault);
    }
    // a plugged-in disk's items go to this disk at once; its kept folders first ask about the files
    // with the same names that the disk's folders of the same kinds have, one question for all
    // (5.0.1a, 6.6f)
    function pickDisk(key) {
        to = key;
        const kept = games.filter(g => g.other === true);
        if (kept.length === 0) {
            start();
            return;
        }
        let names = [], left = kept.length;
        kept.forEach(g => owneetd.post("/v1/moves/same", { dir: g.dir, to: key }, (status, data) => {
            if (status === 200 && data && data.names)
                names = names.concat(data.names);
            if (--left > 0)
                return;
            if (names.length > 0) root.showSame(names); else root.start();
        }));
    }
    function showSame(names) {
        mode = "same";
        // only "Other": "N files of Other are already on ..." (5.0.1a); with videos or music, "N files
        // with the same names are already on ..." (6.6f)
        title = games.some(g => g.other === true && g.kind !== "other")
            ? Tr.trn("kept.same.title", names.length, { disk: toName })
            : Tr.trn("other.same.title", names.length, { folder: Tr.tr("other.name"), disk: toName });
        const shown = names.slice(0, 3).join(", ");
        const list = names.length > 3 ? Tr.tr("other.same.more", { names: shown, n: names.length - 3 }) : shown;
        // the example: the first one's new name, " (2)" before its extension (owneetd's freeFile)
        const base = names[0].split("/").pop(), dot = base.lastIndexOf(".");
        const example = dot > 0 ? base.slice(0, dot) + " (2)" + base.slice(dot) : base + " (2)";
        text = Tr.tr("other.same.text", { names: list }) + " " + Tr.tr("other.same.keep.text", { example: example });
        buttons = [{ text: Tr.tr("other.same.keep"), style: "primary", action: () => { root.replace = false; root.start(); } },
                   { text: Tr.tr("other.same.replace"), action: () => { root.replace = true; root.start(); } }];
        prompts = defaultPrompts;
        backAction = () => root.showDisks();
        initialItem = null;
        defaultIndex = 0;
        Qt.callLater(focusDefault);
    }
    function start() {
        st = { state: "copy", index: 0, percent: 0, failed: [], moved: [] };
        running = true;
        showRun();
        // a plugged-in disk: each game's own choice (6.6c); otherwise one for all
        owneetd.post("/v1/moves", { games: games.map(g => ({ dir: g.dir, title: g.title, remove: plugged && removing[g.dir] === true })),
                                    to: to, remove: remove,
                                    // 5.0.1a / 6.6f: a new kept folder in the console's language; the same names' choice
                                    otherName: diskGames.otherFolderName(Tr.language),
                                    folderNames: { other: diskGames.keptFolderName("other", Tr.language),
                                                   videos: diskGames.keptFolderName("videos", Tr.language),
                                                   music: diskGames.keptFolderName("music", Tr.language) },
                                    replace: replace }, (status, data) => {
            if (status === 202)
                return;
            Nav.feedback("error");
            root.close(true);
            const code = data && data.error ? data.error.code : "";
            if (root.toast) root.toast.show(Tr.tr(code === "moves.no_space" ? "move.error.space" : code === "moves.name_taken" ? "emu.move.taken" : root.consoles ? "emu.move.error" : "move.error"));
        });
    }

    // ---- The steps
    function showRun() {
        mode = "run";
        text = "";
        title = plugged && games.length > 1 ? Tr.tr("move.plug.copying", { title: current.title, i: (st.index || 0) + 1, n: games.length })
              : Tr.tr(currentRemove ? "move.title" : "copy.title", { title: current.title });
        const copying = st.state === "copy";
        buttons = copying ? [{ text: Tr.tr("prompt.cancel"), action: () => root.ask() }] : [];
        prompts = copying ? [{ buttons: ["a"], label: Tr.tr("prompt.cancel") }] : [];
        // B: during the copy it asks; the check and the removal are never stopped half way
        backAction = () => { if (root.st.state === "copy") root.ask(); else Nav.feedback("edge"); };
        initialItem = null;
        defaultIndex = 0;
        if (copying) Qt.callLater(focusDefault);
    }
    function ask() {
        owneetd.post("/v1/moves/pause", {}, () => {});
        Nav.feedback("sheet-open");
        mode = "ask";
        title = Tr.tr("move.cancel.ask");
        // 6.6d: games left after this one: stop only this game, or all
        const more = (st.index || 0) + 1 < games.length;
        text = Tr.tr(more ? (consoles ? "emu.move.cancel.many" : "move.cancel.text.many") : "move.cancel.text", { title: current.title, disk: fromName });
        const stopAll = () => owneetd.post("/v1/moves/stop", {}, () => {});
        buttons = [{ text: Tr.tr("move.cancel.keep"), style: "primary", action: () => root.keepGoing() }].concat(more
            ? [{ text: Tr.tr(consoles ? "emu.move.cancel.one" : "move.cancel.one"), action: () => root.stopOne() },
               { text: Tr.tr("move.cancel.all"), action: stopAll }]
            : [{ text: Tr.tr("move.cancel.stop"), action: stopAll }]);
        prompts = [{ buttons: ["a"], label: Tr.tr("prompt.select") }, { buttons: ["b"], label: Tr.tr("move.cancel.keep") }];
        backAction = () => root.keepGoing();
        defaultIndex = 0;
        Qt.callLater(focusDefault);
    }
    // only this game's copy: its partial copy removed, the next game goes on (6.6d)
    function stopOne() {
        const game = current.title;
        owneetd.post("/v1/moves/skip", {}, () => {});
        Nav.feedback("sheet-close");
        if (root.toast) root.toast.show(Tr.tr("move.cancelled", { title: game, disk: fromName }));
        showRun();
    }
    function keepGoing() {
        owneetd.post("/v1/moves/resume", {}, () => {});
        Nav.feedback("sheet-close");
        showRun();
    }
    // ---- 6.6e: the copy behind its window
    readonly property string step: ["copy", "check", "remove"].indexOf(st.state) >= 0 ? st.state : "check"
    readonly property int stepPercent: step === st.state ? (st.percent || 0) : 100
    readonly property bool failedNow: running && mode === "failed"
    readonly property string jobText: !running ? "" : failedNow ? Tr.tr("move.job.failed")
        : Tr.tr("move.job." + step, { p: stepPercent })
          + (games.length > 1 ? " · " + Tr.tr("move.job.n", { i: Math.min((st.index || 0) + 1, games.length), n: games.length }) : "")
    // a game of this copy not ended yet (or whose copy did not work): what its cover says, else null
    function badge(dir) {
        if (!running)
            return null;
        const i = games.findIndex(g => g.dir === dir);
        if (i < 0 || skippedTitles.indexOf(games[i].title) >= 0)
            return null;
        if (failedTitles.indexOf(games[i].title) >= 0)
            return { text: Tr.tr("move.tile.failed"), percent: -1 };
        const at = st.index || 0;
        if (mode === "failed" || i < at)
            return null;
        if (i > at)
            return { text: Tr.tr("move.tile.waiting"), percent: -1 };
        return { text: Tr.tr("move.tile." + step, { p: stepPercent }), percent: stepPercent };
    }
    // Home: the window closes, the copy goes on (a "Stop?" left open: it keeps going)
    function hide() {
        if (mode === "ask") {
            owneetd.post("/v1/moves/resume", {}, () => {});
            mode = "run";
        }
        close(true);
    }
    // A on a cover of the copy: the window again, as it is now
    function reopen() {
        if (mode === "failed") showFailed(true); else showRun();
        open(true);
        Qt.callLater(focusDefault);
    }
    readonly property var failedTitles: st.failed || []
    readonly property var skippedTitles: st.skipped || []     // stopped alone by the player (6.6d)
    property string failText: ""
    function showFailed(quiet) {
        mode = "failed";
        if (!quiet) Nav.feedback("error");
        const several = games.length > 1;
        title = several ? Tr.tr(consoles ? "emu.move.fail.some" : "move.fail.some", { ok: games.length - failedTitles.length - skippedTitles.length, n: games.length, to: toName })
                        : Tr.tr("move.fail.title", { title: failedTitles[0] });
        text = "";                        // under the steps, as in the demo
        failText = (several ? Tr.tr("move.fail.some.text", { titles: failedTitles.join(", ") }) + " " : "")
                 + Tr.tr(failedTitles.length > 1 ? "move.fail.many.text" : "move.fail.text", { from: fromName, to: toName });
        buttons = [{ text: Tr.tr("move.fail.close"), style: "primary", action: () => root.finish() },
                   { text: Tr.tr("move.fail.retry"), action: () => root.retry() }];
        prompts = [{ buttons: ["a"], label: Tr.tr("prompt.select") }, { buttons: ["b"], label: Tr.tr("move.fail.close") }];
        backAction = () => root.finish();
        defaultIndex = 0;
        Qt.callLater(focusDefault);
    }
    function retry() {
        games = games.filter(g => failedTitles.indexOf(g.title) >= 0);
        start();
    }
    // the end: the games read again where they are now, and the notice
    function finish() {
        // the games copied: not the ones stopped alone (6.6d)
        const copied = games.filter(g => skippedTitles.indexOf(g.title) < 0 && failedTitles.indexOf(g.title) < 0);
        running = false;
        close(true);
        // 6.6f: videos or music copied (or their originals removed): the Videos and Music pages read again
        if (copied.some(g => g.other === true && g.kind !== "other"))
            media.disksChanged();
        if (root.theme) {
            root.theme.readGamesQuietly();
            if (copied.length > 0 && failedTitles.length === 0) {
                // what happened to the originals (6.6c)
                const gone = copied.filter(g => removing[g.dir]);
                const detail = !plugged ? "" : gone.length === 0 ? { key: "move.plug.where.text", args: {} }
                             : gone.length === 1 ? { key: "move.plug.removed.one", args: { title: gone[0].title } }
                             : { key: copied.some(g => g.console || g.other) ? "emu.plug.removed.many" : "move.plug.removed.many", args: { count: gone.length } };
                if (plugged && copied.length > 1)
                    root.theme.notify({ key: copied.some(g => g.console || g.other) ? "emu.plug.done" : "move.plug.done", args: Object.assign({ n: copied.length, disk: toName }, detail.args), detailKey: detail.key, icon: "check", kind: "info" });
                else if (plugged)
                    root.theme.notify({ key: "copy.done", args: Object.assign({ title: copied[0].title, disk: toName }, detail.args), detailKey: detail.key, icon: "check", kind: "info" });
                else
                    root.theme.notify({ key: remove ? "move.done" : "copy.done", args: { title: games[0].title, disk: toName },
                                        detailKey: remove ? "move.done.text" : "copy.done.text", icon: "check", kind: "info" });
            }
        }
    }
    Connections {
        target: owneetd
        function onEvent(type, data) {
            // 6.6e: followed while it runs, its window shown or not
            if (type !== "moves.changed" || !root.running || (root.mode !== "run" && root.mode !== "ask"))
                return;
            const before = root.st.state, index = root.st.index;
            root.st = data;
            if (data.state === "cancelled") {
                root.running = false;
                root.close();
                if (root.toast) root.toast.show(Tr.tr("move.cancelled", { title: root.current.title, disk: root.fromName }));
            } else if (data.state === "done") {
                if ((data.failed || []).length > 0 && root.visible) {
                    root.showFailed();
                } else if ((data.failed || []).length > 0) {
                    // its window closed: a notice; its covers and the top bar say it, A shows it
                    root.mode = "failed";
                    const f = data.failed;
                    if (root.theme)
                        root.theme.notify({ key: f.length > 1 ? (root.consoles ? "emu.move.fail.many" : "move.fail.banner.many") : "move.fail.banner", args: { title: f[0], n: f.length },
                                            detailKey: root.consoles ? "emu.move.fail.text" : f.length > 1 ? "move.fail.banner.text.many" : "move.fail.banner.text", icon: "alert", kind: "attention" });
                } else if (root.visible) {
                    root.mode = "run"; doneTimer.start();
                } else {
                    root.finish();
                }
            } else if (root.visible && root.mode === "run" && (data.state !== before || data.index !== index)) {
                root.showRun();
            }
        }
    }
    Timer { id: doneTimer; interval: 700; onTriggered: root.finish() }   // every step ticked, a moment

    // ---- The window's own content
    Column {                              // disks
        id: diskList
        visible: root.mode === "disks"
        width: Theme.px(620)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.px(12)
        Repeater {
            model: root.mode === "disks" ? root.targets() : []
            Rectangle {
                readonly property string key: modelData.key
                readonly property string reason: root.why(modelData)
                readonly property bool navigable: reason === ""
                signal activated()
                // a plugged-in disk's games are copied at once, the originals kept (approved demo 6.6)
                onActivated: if (root.plugged) root.pickDisk(modelData.key); else root.confirm(modelData.key)
                width: parent.width
                height: rowColumn.implicitHeight + Theme.px(24)
                radius: Theme.radiusM
                color: Theme.surface
                border.color: Theme.line
                border.width: Math.max(1, Theme.px(1))
                opacity: navigable ? 1 : 0.5
                Column {
                    id: rowColumn
                    anchors { left: parent.left; right: parent.right; leftMargin: Theme.px(16); rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                    spacing: Theme.px(6)
                    Item {
                        width: parent.width
                        height: Math.max(rowName.implicitHeight, rowFree.implicitHeight)
                        Text {
                            id: rowName
                            text: root.theme ? root.theme.diskName(modelData.key) : ""
                            color: Theme.fg
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(17)
                        }
                        Text {
                            id: rowFree
                            anchors { right: parent.right; baseline: rowName.baseline }
                            text: Tr.tr("move.free", { free: GameInfo.size(modelData.free) })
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
                    Text {
                        visible: text !== ""
                        width: parent.width
                        text: parent.parent.reason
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
    Flickable {                           // which games to copy (6.6b): many games scroll in the window
        id: chooseFlick
        visible: root.mode === "choose"
        width: Theme.px(720) + 2 * pad   // the rows 720 wide; the margin keeps the selection's frame whole
        // a console among them: one more line above (4.9b), so the window stays whole at text size XL
        height: Math.min(contentHeight, Theme.px(root.plugGames.some(g => g.console === true) ? 300 : 360))
        anchors.horizontalCenter: parent.horizontalCenter
        clip: true
        readonly property real pad: Theme.px(10)
        contentHeight: chooseList.height + 2 * pad
        boundsBehavior: Flickable.StopAtBounds
        Behavior on contentY { enabled: !Theme.reduceMotion; NumberAnimation { duration: Theme.motionMs; easing.type: Easing.OutCubic } }
        Column {
            id: chooseList
            x: chooseFlick.pad; y: chooseFlick.pad
            width: Theme.px(720)
            spacing: Theme.px(10)
            readonly property real copyColumn: Theme.px(110)
            readonly property real removeColumn: Theme.px(190)
            readonly property real gap: Theme.px(8)
            Item {                        // the headings, over the switches
                width: parent.width
                height: copyHead.implicitHeight
                Text {
                    id: copyHead
                    x: parent.width - Theme.px(16) - chooseList.removeColumn - chooseList.gap - chooseList.copyColumn
                    width: chooseList.copyColumn
                    horizontalAlignment: Text.AlignHCenter
                    text: Tr.tr("move.plug.col.copy")
                    color: Theme.muted
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(12.5)
                }
                FitText {
                    x: parent.width - Theme.px(16) - chooseList.removeColumn
                    width: chooseList.removeColumn
                    horizontalAlignment: Text.AlignHCenter
                    text: Tr.tr("move.plug.col.remove")
                    color: Theme.muted
                    font.family: Theme.textFont
                    font.pixelSize: Theme.fs(12.5)
                }
            }
            Repeater {
                model: root.mode === "choose" ? [{ dir: "", title: Tr.tr(root.mixed ? "emu.plug.all" : "move.plug.all"), size: root.plugGames.reduce((a, g) => a + g.size, 0) }].concat(root.plugGames) : []
                Rectangle {
                    readonly property bool all: modelData.dir === ""
                    readonly property bool copied: all ? root.chosenGames.length === root.plugGames.length : root.chosen[modelData.dir] === true
                    width: chooseList.width
                    height: Math.max(label.implicitHeight, copySwitch.implicitHeight) + Theme.px(12)
                    radius: Theme.radiusS + Theme.px(2)
                    color: Theme.surface
                    border.color: Theme.line
                    border.width: Math.max(1, Theme.px(1))
                    Row {
                        anchors { left: parent.left; leftMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                        width: parent.width - Theme.px(32) - chooseList.copyColumn - chooseList.removeColumn - 2 * chooseList.gap
                        spacing: Theme.px(6)
                        FitText {
                            id: label
                            width: Math.min(implicitWidth, parent.width - sizeText.implicitWidth - parent.spacing)
                            text: modelData.title
                            color: Theme.fg
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(14.5)
                        }
                        Text {
                            id: sizeText
                            anchors.baseline: label.baseline
                            text: "· " + (modelData.console === true ? Tr.tr("emu.plug.console", { games: Tr.trn("games.count", modelData.games) }) + " · "
                                          : modelData.other === true ? Tr.trn("other.plug.files", modelData.files) + " · " : "") + GameInfo.sizeAuto(modelData.size)
                            color: Theme.muted
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(12.5)
                        }
                    }
                    SwitchCell {
                        id: copySwitch
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.width - Theme.px(16) - chooseList.removeColumn - chooseList.gap - chooseList.copyColumn + (chooseList.copyColumn - width) / 2
                        checked: parent.copied
                        onActivated: root.toggle(modelData.dir)
                    }
                    SwitchCell {
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.width - Theme.px(16) - chooseList.removeColumn + (chooseList.removeColumn - width) / 2
                        checked: parent.all ? root.allRemoved : root.removing[modelData.dir] === true
                        available: !root.fromReadOnly && (parent.all ? root.chosenGames.length > 0 : parent.copied)
                        onActivated: root.toggleRemove(modelData.dir)
                    }
                }
            }
        }
    }
    Text {                                // what happens to the originals (6.6c)
        visible: root.mode === "choose"
        width: Theme.px(720)
        anchors.horizontalCenter: parent.horizontalCenter
        horizontalAlignment: Text.AlignHCenter
        text: root.originalsNote(root.chosenGames)
        color: Theme.muted
        font.family: Theme.textFont
        font.pixelSize: Theme.fs(12.5)
        wrapMode: Text.Wrap
    }
    Column {                              // the confirmation's switch
        visible: root.mode === "confirm"
        width: Theme.px(620)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.px(10)
        SettingRow {
            width: parent.width
            text: Tr.tr("move.remove")
            checked: root.remove
            onActivated: root.remove = !root.remove
        }
        Text {
            width: parent.width
            text: root.remove ? Tr.tr(root.consoles ? "emu.move.remove.on" : "move.remove.on", { to: root.toName }) : Tr.tr(root.consoles ? "emu.move.remove.off" : "move.remove.off", { from: root.fromName })
            color: Theme.muted
            font.family: Theme.textFont
            font.pixelSize: Theme.fs(14.5)
            wrapMode: Text.Wrap
        }
    }
    Column {                              // the steps
        visible: root.mode === "run" || (root.mode === "failed" && root.games.length === 1)
        width: Theme.px(620)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.px(10)
        Repeater {
            // 6.6d: a kept original has no step
            model: [["copy", Tr.tr("move.step.copy", { disk: root.toName })], ["check", Tr.tr("move.step.check")]]
                   .concat(root.mode !== "failed" && root.currentRemove ? [["remove", Tr.tr("move.step.remove", { disk: root.fromName })]] : [])
            Column {
                readonly property string step: modelData[0]
                readonly property var order: ["copy", "check", "remove", "end"]
                readonly property string phase: root.mode === "failed" ? "failed" : root.st.state === "done" ? "end" : root.st.state
                readonly property string state: phase === "failed" ? (step === "check" ? "bad" : "done")
                    : order.indexOf(step) < order.indexOf(phase) ? "done" : step === phase ? "now" : ""
                width: parent.width
                spacing: Theme.px(6)
                Row {
                    width: parent.width
                    spacing: Theme.px(10)
                    Rectangle {
                        width: Theme.fs(22); height: width; radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: parent.parent.state === "done" ? Theme.accent : parent.parent.state === "bad" ? Theme.fg : "transparent"
                        border.color: parent.parent.state === "done" ? Theme.accent : parent.parent.state === "bad" ? Theme.fg
                                    : parent.parent.state === "now" ? Theme.accent : Theme.line
                        border.width: Theme.px(2)
                        Text {
                            anchors.centerIn: parent
                            text: parent.parent.parent.state === "done" ? "✓" : parent.parent.parent.state === "bad" ? "✕" : ""
                            color: parent.parent.parent.state === "bad" ? Theme.bg : Theme.onAccent
                            font.family: Theme.textFont
                            font.pixelSize: Theme.fs(13)
                        }
                        RotationAnimation on rotation {
                            running: parent.parent.state === "now" && !Theme.reduceMotion
                            from: 0; to: 360; duration: 1000; loops: Animation.Infinite
                        }
                    }
                    FitText {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - Theme.fs(22) - Theme.px(80)
                        text: modelData[1]
                        color: parent.parent.state === "" ? Theme.muted : Theme.fg
                        font.family: Theme.textFont
                        font.weight: parent.parent.state === "now" || parent.parent.state === "bad" ? Font.Medium : Font.Normal
                        font.pixelSize: Theme.fs(17)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: parent.parent.state === "now"      // 6.6d: every step's own percentage
                        text: (root.st.percent || 0) + "%"
                        color: Theme.fg
                        font.family: Theme.textFont
                        font.pixelSize: Theme.fs(14.5)
                    }
                }
                Rectangle {
                    visible: parent.state === "now"
                    x: Theme.fs(22) + Theme.px(10)
                    width: parent.width - x; height: Theme.px(8); radius: height / 2
                    color: Theme.raised
                    Rectangle {
                        width: parent.width * Math.min(1, (root.st.percent || 0) / 100)
                        height: parent.height; radius: height / 2
                        color: Theme.accent
                    }
                }
            }
        }
    }
    Text {                                // what did not work, under the steps
        visible: root.mode === "failed"
        width: Theme.px(620)
        anchors.horizontalCenter: parent.horizontalCenter
        horizontalAlignment: Text.AlignHCenter
        text: root.failText
        color: Theme.muted
        font.family: Theme.textFont
        font.pixelSize: Theme.fs(17)
        wrapMode: Text.Wrap
    }
}
