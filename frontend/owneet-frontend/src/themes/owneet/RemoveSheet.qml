// SPDX-License-Identifier: GPL-3.0-or-later
// Settings → Advanced → "Remove a disk safely" (approved demo design/demos/6.12-remove-disk-safely.html,
// open item 44, [[disks]]): the USB disks and sticks, each with its free space (the disks inside the
// console are not listed); one that cannot go now is off and says why (one of its games is open, a copy
// to or from it is going on). A on a disk closes the window and owneetd unmounts it
// (POST /v1/disks/eject); a notice then says it can be unplugged, and that it comes back only when
// plugged in again. Something else still using it (a video playing): it stays, and a toast says so.
import QtQuick 2.15
import "foundation"

Dialog {
    id: root
    property Item theme: null            // diskName(), notify(), diskBusy(), diskEjecting()
    property var toast: null
    property var disks: []

    contentWidth: Theme.px(560)

    // the disks that can be unplugged: the USB ones
    function removable() { return storage.volumes().filter(v => v.key !== "internal" && v.usb === true); }
    function reason(v) {
        const busy = theme ? theme.diskBusy(v.key) : "";
        return busy === "game" ? Tr.tr("remove.busy.game") : busy === "copy" ? Tr.tr("remove.busy.copy") : "";
    }
    function openList() {
        disks = removable();
        if (disks.length === 0)
            return;
        title = Tr.tr("remove.title");
        text = Tr.tr("remove.text");
        buttons = [];
        prompts = defaultPrompts;
        backAction = null;
        initialItem = null;
        open();
        Qt.callLater(() => {
            const rows = Nav.navigables(list);
            if (rows[0]) focusItem(rows[0]);
        });
    }
    function eject(v) {
        close(true);
        const key = v.key, name = theme ? theme.diskName(key) : key;
        if (theme) theme.diskEjecting(key, true);
        owneetd.post("/v1/disks/eject", { path: key }, (status, data) => {
            if (status === 200) {
                if (root.theme) root.theme.notify({ key: "remove.done", args: { disk: name }, detailKey: "remove.done.text", icon: "check", kind: "info" });
                return;
            }
            if (root.theme) root.theme.diskEjecting(key, false);
            Nav.feedback("error");
            const code = data && data.error ? data.error.code : "";
            if (root.toast) root.toast.show(Tr.tr(code === "disks.busy" ? "remove.error.busy" : "remove.error", { disk: name }));
        });
    }
    // a disk plugged in or out while the window is open
    Connections {
        target: storage
        function onVolumesChanged() {
            if (!root.visible)
                return;
            root.disks = root.removable();
            if (root.disks.length === 0)
                root.close(true);
        }
    }

    Column {
        id: list
        width: Theme.px(560)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.px(12)
        Repeater {
            model: root.disks
            Rectangle {
                readonly property string key: modelData.key
                readonly property string why: root.reason(modelData)
                readonly property bool navigable: why === ""
                signal activated()
                onActivated: root.eject(modelData)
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
                            anchors { left: parent.left; right: rowFree.left; rightMargin: Theme.px(16) }
                            text: root.theme ? root.theme.diskName(modelData.key) : ""
                            color: Theme.fg
                            elide: Text.ElideRight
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
                    Text {
                        visible: text !== ""
                        width: parent.width
                        text: parent.parent.why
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
}
