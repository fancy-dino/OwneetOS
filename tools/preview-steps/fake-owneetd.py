#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
#
# A pretend owneetd for tools/frontend-preview (steps files starting with "@owneetd"): the same
# HTTP + JSON API on a Unix socket, with invented networks, controllers and Bluetooth devices,
# so that the Settings panels and windows can be seen without Wi-Fi or Bluetooth hardware.
# It is not the daemon: only what the interface asks, and simple made-up behaviour:
#   - Wi-Fi connect: password "wrongpassword" → wrong_password, other valid ones → connected (1.5 s);
#   - auto-pair on: after 3 s a "DualSense Wireless Controller" pairs;
#   - scan: wifi.scan_done after 1.5 s;
#   - display: two screens, modes of the TV, brightness; a change waits for "Keep" (screen 30 s,
#     mode 15 s);
#   - optional web apps (5.0.0): none installed; the first install takes 3 s (the engine), the next
#     ones and the removals are immediate; the last removal takes 1.5 s;
#   - the time zone (6.1): set at once; an Xbox wireless adapter that needs its firmware, which
#     installs in 3 s (FAKE_FIRSTSTART=1: a new console, not connected to any network);
#   - the system's mode (6.2): installed, or live with FAKE_MODE=live (started from the USB stick);
#   - moving games (6.6): a copy in about 3 s, then the check and the removal (FAKE_MOVE_FAIL=1: the
#     check fails; FAKE_MOVE_SLOW=1: four times slower, to look at it while it runs); pause, resume
#     and stop;
#   - the installer (6.4): the disks of demo 6.4, an installation in about 5 s (FAKE_INSTALL_FAIL=CODE:
#     it stops while copying with that error);
#   - the updates of an installed system (7.1), with FAKE_SYSUPDATE (otherwise a tester's PC that
#     updates from the USB stick): uptodate (checked yesterday; a check finds 0.4.0), available,
#     ready, fellback (went back by itself), installfail, backfail; a download and installation in
#     about 6 s, going back in 1 s. The older versions of demo 7.1-updates (7.1b): their list comes
#     with a check (already there, except with uptodate), the size of going back to one in about
#     2.5 s, going back to it like an installation.
#   - the player (5.6): POST /v1/player "starts" it (an app of kind "media", on screen after 1 s, a
#     video at 1:35 of 25:00, a song at 0:30 of 3:34); closing an app ends it;
#   - the command legend (5.6a): opened by a step's event (event legend.changed {...}), closed by
#     the interface (POST /v1/legend {"action": "close"}).
#
# Steps can send it events (tools/frontend-preview "event TYPE JSON"): one line each in the FIFO
# given as second argument.
#
#   fake-owneetd.py SOCKET [EVENTS_FIFO]

import base64
import datetime
import json
import os
import queue
import re
import shutil
import socketserver
import sys
import threading
import time
import urllib.parse
import zipfile
import zoneinfo
from http.server import BaseHTTPRequestHandler

lock = threading.Lock()
listeners = []

state = {
    "time": {"zone": "UTC", "synchronized": True},
    "xone": {"needed": True, "state": ""},
    # the installer (6.4): the disks of the approved demo 6.4-installer
    "installer": {"state": "", "percent": 0},
    "moves": {"state": "", "paused": False, "index": 0, "count": 0, "percent": 0, "failed": [], "skipped": [], "moved": []},
    "disks": [
        {"path": "/dev/nvme0n1", "serial": "S1", "size": 500107862016, "model": "Samsung SSD 980", "usable": True,
         "reason": "", "windows": True, "bitlocker": True, "linux": False, "partitions": [{"path": "/dev/nvme0n1p1"}]},
        {"path": "/dev/sda", "serial": "S2", "size": 1000204886016, "model": "Crucial MX500", "usable": True,
         "reason": "", "windows": False, "bitlocker": False, "linux": False, "partitions": []},
        {"path": "/dev/sdb", "serial": "S3", "size": 16008609792, "model": "Kingston SSD", "usable": False,
         "reason": "too_small", "windows": False, "bitlocker": False, "linux": False, "partitions": [{"path": "/dev/sdb1"}]},
    ],
    "network": {
        "available": True, "state": "connected", "connectivity": "full",
        "wifi": {"present": True, "enabled": True, "hardware_enabled": True, "state": "connected",
                 "ssid": "Casa Rossi", "strength": 82},
        "ethernet": {"present": True, "connected": False},
    },
    "layout": "us",
    "networks": [
        {"ssid": "Casa Rossi", "strength": 82, "security": "wpa", "known": True, "connected": True},
        {"ssid": "Casa Rossi 5G", "strength": 64, "security": "wpa", "known": True, "connected": False},
        {"ssid": "Cafe Wi-Fi", "strength": 47, "security": "wpa", "known": False, "connected": False},
        {"ssid": "Biblioteca", "strength": 30, "security": "open", "known": False, "connected": False},
        {"ssid": "Office", "strength": 25, "security": "enterprise", "known": False, "connected": False},
        {"ssid": "TIM-38211", "strength": 21, "security": "wpa3", "known": False, "connected": False},
    ],
    "controllers": [
        {"id": "aa:bb:cc:dd:ee:01", "name": "Xbox Wireless Controller", "brand": "xbox", "connection": "bluetooth",
         "vendor_id": "045e", "product_id": "0b13", "has_guide": True, "battery": 78},
        {"id": "aa:bb:cc:dd:ee:02", "name": "Pro Controller", "brand": "nintendo", "connection": "bluetooth",
         "vendor_id": "057e", "product_id": "2009", "has_guide": True, "battery_level": "normal"},
        {"id": "usb-0000:00:14.0-2/input0", "name": "8BitDo Ultimate", "brand": "8bitdo", "connection": "usb",
         "vendor_id": "2dc8", "product_id": "3106", "has_guide": True},
    ],
    "bluetooth": {
        "adapter": True, "powered": True, "discovering": False, "auto_pair": False,
        "devices": [
            {"address": "AA:BB:CC:DD:EE:01", "name": "Xbox Wireless Controller", "paired": True, "trusted": True,
             "connected": True, "gamepad": True, "battery": 78},
            {"address": "AA:BB:CC:DD:EE:02", "name": "Pro Controller", "paired": True, "trusted": True,
             "connected": True, "gamepad": True},
            {"address": "AA:BB:CC:DD:EE:03", "name": "DualSense Wireless Controller", "paired": True, "trusted": True,
             "connected": False, "gamepad": True},
            {"address": "AA:BB:CC:DD:EE:04", "name": "JBL Tune 510BT", "paired": True, "trusted": True,
             "connected": False, "gamepad": False},
        ],
    },
    "display": {
        "available": True,
        "screens": [
            {"id": "card0-HDMI-A-1", "connector": "HDMI-A-1", "name": "LG TV", "internal": False, "active": True},
            {"id": "card1-DP-2", "connector": "DP-2", "name": "DELL P2419H", "internal": False, "active": False},
        ],
        "modes": ["3840x2160@60", "3840x2160@30", "2560x1440@120", "2560x1440@60", "1920x1080@120",
                  "1920x1080@60", "1280x720@60"],
        "mode": "auto",
        "brightness": 80,
    },
    "apps": [],
    # Steam (4.2): change it with the event line "fake.steam {...}" (e.g. {"allowed": false})
    # testers' updates from a USB stick (4.2b)
    "update": {"tester": not os.environ.get("FAKE_SYSUPDATE"), "state": "", "packages": [], "running": False},
    "system_update": {"installed": True, "state": "none", "current": "0.3.0", "size": 0, "packages": [], "percent": 0,
                      "checked": "", "checking": False, "on_previous": False,
                      "previous": {"version": "0.2.1", "since": "2026-10-12T08:00:00Z"},
                      "listed": False, "releases": [], "goto": None},
    # Windows games (4.5): nothing until the interface says the library has one; then about
    # 20 seconds of "getting ready"
    "windows": {"state": "none", "percent": 0, "needed": False},
    # games installed from their installers (4.6): queued or in progress
    "installs": [],
    # the controller as a mouse (4.7)
    "pointer": {"on": False},
    "player": {"open": False},
    "legend": {"open": False},
    "steam": {"installed": True, "allowed": True, "prepared": False, "running": False, "games": [],
              "downloads": [], "away": {}, "account": False, "licences": 0, "nvidia": False},
    # optional web apps (5.0.0)
    "catalog": {"allowed": True, "apps": [
        {"id": i, "nameKey": "app." + i, "icon": i[0].upper(), "url": "", "installed": False, "sizeMiB": 500}
        for i in ("netflix", "youtube", "spotify")] + [
        # 5.0.1: Steam, an optional app (its own tile); @nosteam: a new console without it
        {"id": "steam", "kind": "store", "nameKey": "app.store", "icon": "$", "url": "",
         "installed": not os.environ.get("FAKE_NOSTEAM"), "sizeMiB": 2600},
        # 5.0.1: the emulation program, with its own engine (packages/owneet-base/apps.json), not the web apps' browser
        {"id": "emulation", "kind": "program", "nameKey": "app.emulation", "icon": "E", "url": "",
         "installed": False, "sizeMiB": 350}]},
    "audio": {"available": True, "output": "hdmi", "volume": 60, "muted": False,
              "outputs": [{"id": "hdmi", "name": "TV (HDMI)"}, {"id": "speakers", "name": "Speakers"}]},
}
if os.environ.get("FAKE_MANYAPPS"):
    # the Apps page (5.7): three more invented web apps (their names shown as they are, no message
    # of their own), and seven apps installed with Videos, Music and the store
    state["catalog"]["apps"] += [{"id": i, "nameKey": n, "icon": n[0], "url": "", "installed": False, "sizeMiB": 1}
                                 for i, n in (("filmclub", "Film Club"), ("podcasts", "Podcasts"), ("radio", "Radio"))]
    for a in state["catalog"]["apps"]:
        if a.get("kind") not in ("store", "program"):
            a["installed"] = a["id"] in ("netflix", "spotify", "filmclub", "podcasts")
if os.environ.get("FAKE_NOSTEAM"):
    state["steam"]["installed"] = False


def publish(kind, data=None):
    with lock:
        for q in listeners:
            q.put((kind, data))


def later(seconds, fn):
    threading.Timer(seconds, fn).start()


# The updates of an installed system (7.1)
SYSUPDATE = os.environ.get("FAKE_SYSUPDATE", "")
NEW_RELEASE = {"version": "0.4.0", "size": 412000000,
               "notes": {"en": "Games on USB disks start faster, the library remembers where you were, and Bluetooth "
                               "controllers reconnect more quickly.",
                         "it": "I giochi sui dischi USB partono prima, la libreria ricorda dov’eri e i controller "
                               "Bluetooth si ricollegano più in fretta."},
               "packages": [{"name": "owneetd", "from": "0.22.0-1", "to": "0.23.0-1"},
                            {"name": "owneet-frontend", "from": "0.31.0-1", "to": "0.32.0-1"},
                            {"name": "linux", "from": "7.2.8.arch1-2", "to": "7.2.9.arch1-1"},
                            {"name": "mesa", "from": "1:26.0.1-1", "to": "1:26.0.2-1"},
                            {"name": "pipewire", "from": "1:1.6.0-1", "to": "1:1.6.1-1"},
                            {"name": "networkmanager", "from": "1.56.0-1", "to": "1.56.2-1"},
                            {"name": "bluez", "from": "5.84-1", "to": "5.85-1"},
                            {"name": "systemd", "from": "259.1-1", "to": "259.2-1"},
                            {"name": "steam", "from": "1.0.0.85-1", "to": "1.0.0.86-1"},
                            {"name": "brave-bin", "from": "1:1.97.57-1", "to": "1:1.98.10-1"}]}


# this version and the older ones (demo 7.1-updates)
RELEASES = [{"version": v, "date": d} for v, d in (
    ("0.3.0", "2026-10-18"), ("0.2.1", "2026-10-04"), ("0.2.0", "2026-09-27"), ("0.1.9", "2026-09-20"),
    ("0.1.8", "2026-09-13"), ("0.1.7", "2026-09-06"), ("0.1.6", "2026-08-30"), ("0.1.5", "2026-08-23"),
    ("0.1.4", "2026-08-16"), ("0.1.3", "2026-08-09"), ("0.1.2", "2026-08-02"), ("0.1.1", "2026-07-26"),
    ("0.1.0", "2026-07-19"))]


def sysupdate(**changes):
    with lock:
        state["system_update"].update(changes)
        data = json.loads(json.dumps(state["system_update"]))
    publish("system-update.changed", data)


def sysupdate_start():
    st = state["system_update"]
    now = datetime.datetime.now(datetime.timezone.utc)
    if SYSUPDATE != "uptodate":
        st.update(listed=True, releases=RELEASES)
    if SYSUPDATE == "uptodate":
        st["checked"] = (now - datetime.timedelta(days=1)).strftime("%Y-%m-%dT%H:%M:%SZ")
    elif SYSUPDATE in ("available", "installfail"):
        st.update(NEW_RELEASE, state="available", checked=now.strftime("%Y-%m-%dT%H:%M:%SZ"))
    elif SYSUPDATE == "ready":
        st.update(NEW_RELEASE, state="ready", packages=[])
    elif SYSUPDATE == "fellback":
        st.update(previous=None, rolled_back=now.strftime("%Y-%m-%dT%H:%M:%SZ"))
    else:
        st["checked"] = now.strftime("%Y-%m-%dT%H:%M:%SZ")


def sysupdate_install():
    for i in range(1, 11):
        later(i * 0.3, lambda i=i: sysupdate(state="downloading", percent=i * 10))
    for i in range(1, 6):
        later(3 + i * 0.5, lambda i=i: sysupdate(state="installing", percent=i * 20))
    if SYSUPDATE == "installfail":
        later(6, lambda: sysupdate(state="failed", error="install_failed", percent=0))
    else:
        later(6, lambda: sysupdate(state="ready", percent=0, packages=[]))


# Steam's downloads (4.2c): the first one moves, the others wait; about 20 seconds a game, after
# Steam has prepared it (FAKE_STEAM_PREPARE seconds, 2 by default; @steamprepare: 60: "preparing", no percentage,
# open item 8)
STEAM_PREPARE = float(os.environ.get("FAKE_STEAM_PREPARE", "2"))


def steam_publish():
    with lock:
        data = json.loads(json.dumps(state["steam"]))
    publish("steam.changed", data)


def steam_install(appid):
    with lock:
        ds = state["steam"]["downloads"]
        if any(d["appid"] == appid for d in ds):
            return
        start = len(ds) == 0
        ds.append({"appid": appid, "state": "preparing" if start else "queued", "done": 0, "total": 4_200_000_000, "rate": 0})
    steam_publish()
    if start:
        later(STEAM_PREPARE, steam_tick)


def steam_tick():
    with lock:
        ds = state["steam"]["downloads"]
        if not ds:
            return
        d = ds[0]
        d["state"], d["rate"] = "downloading", 41_600_000
        d["done"] = min(d["total"], d["done"] + d["total"] // 40)
        wait = 0.5
        if d["done"] >= d["total"]:
            ds.pop(0)
            state["steam"]["games"].append(d["appid"])
            if ds:
                ds[0]["state"], wait = "preparing", STEAM_PREPARE
    steam_publish()
    later(wait, steam_tick)


# Installers (4.6): an install takes a few seconds (GOG's .sh with a percentage, Windows
# installers without), then the game is in the home folder's games folder with owneetd's mark
def install_inspect(body):
    path = body.get("installer", "")
    info = {"need": 0, "exact": False, "free": 212 * 10**9, "licence": ""}
    if body.get("kind") == "sh":
        try:
            with zipfile.ZipFile(path) as z:
                info["need"] = sum(f.file_size for f in z.infolist() if f.filename.startswith("data/noarch/"))
                info["exact"] = True
                for f in z.infolist():
                    if re.search(r"(?i)(eula|licen[cs]e|terms)[^/]*\.txt$", f.filename):
                        info["licence"] = z.read(f).decode("utf-8", "replace")
                        break
        except (OSError, zipfile.BadZipFile):
            pass
    else:
        try:
            info["need"] = 2 * os.path.getsize(path)
        except OSError:
            pass
    return info


def installs_copy():
    return {"installs": json.loads(json.dumps(state["installs"]))}


def mark_installing(i):
    """As owneetd: the folder being installed holds a mark naming its installer, kind and title."""
    try:
        os.makedirs(i["dest"], exist_ok=True)
        with open(os.path.join(i["dest"], ".owneet-installing"), "w") as f:
            json.dump({"installer": i["installer"], "kind": i["kind"], "title": i["title"]}, f)
    except OSError:
        pass


def unmark_installing(i):
    try:
        os.remove(os.path.join(i["dest"], ".owneet-installing"))
    except OSError:
        pass


def install_tick():
    with lock:
        cur = next((i for i in state["installs"] if i["state"] == "installing"), None)
        if cur is None:
            return
        cur["done"] += cur["total"] // 6 if cur["total"] else 1
        finished = cur["done"] >= (cur["total"] or 30)   # Windows installers: half a minute
        if finished:
            state["installs"].remove(cur)
            nxt = next((i for i in state["installs"] if i["state"] == "queued"), None)
            if nxt:
                nxt["state"] = "installing"
                mark_installing(nxt)
        snapshot = installs_copy()
        more = bool(state["installs"])
    if finished:
        unmark_installing(cur)
        dest = cur["dest"]
        os.makedirs(dest, exist_ok=True)
        start = os.path.join(dest, "start.sh" if cur["kind"] == "sh" else "game.exe")
        with open(start, "w") as f:
            f.write("#!/bin/sh\nexec true\n")
        os.chmod(start, 0o755)
        with open(os.path.join(dest, ".owneet-installed"), "w") as f:
            json.dump({"installer": cur["installer"], "kind": cur["kind"]}, f)
    publish("installs.changed", snapshot)
    if finished:
        publish("install.done", {"dest": cur["dest"], "title": cur["title"]})
    if more:
        later(1, install_tick)


def windows_tick():
    with lock:
        w = state["windows"]
        w["percent"] = min(100, w["percent"] + 5)
        if w["percent"] >= 100:
            w["state"] = "ready"
        data = dict(w)
    publish("windows.changed", data)
    if data["state"] != "ready":
        later(1, windows_tick)


def steam_uninstall(appid):
    with lock:
        st = state["steam"]
        st["downloads"] = [d for d in st["downloads"] if d["appid"] != appid]
        st["games"] = [g for g in st["games"] if g != appid]
    steam_publish()


def set_connected(ssid):
    with lock:
        for n in state["networks"]:
            n["connected"] = n["ssid"] == ssid
            if n["connected"]:
                n["known"] = True
        wifi = state["network"]["wifi"]
        net = next((n for n in state["networks"] if n["ssid"] == ssid), None)
        wifi["state"] = "connected" if net else "disconnected"
        if net:
            wifi["ssid"], wifi["strength"] = ssid, net["strength"]
        else:
            wifi.pop("ssid", None)
            wifi.pop("strength", None)
        state["network"]["state"] = "connected" if net or state["network"]["ethernet"]["connected"] else "disconnected"
        snapshot = json.loads(json.dumps(state["network"]))
    publish("network.changed", snapshot)


pending = {"timer": None, "undo": None}


def display_change(kind, undo):
    """A change waits for "Keep": without it, undo after 15 s."""
    if pending["timer"]:
        pending["timer"].cancel()
    else:
        pending["undo"] = undo
    secs = 30 if kind == "screen" else 15
    pending["timer"] = threading.Timer(secs, display_revert)
    pending["timer"].start()
    with lock:
        state["display"]["pending"] = {"kind": kind, "seconds": secs}
        snapshot = json.loads(json.dumps(state["display"]))
    publish("display.pending", {"kind": kind, "seconds": secs})
    publish("display.changed", snapshot)


def display_done(event):
    if pending["timer"]:
        pending["timer"].cancel()
    pending["timer"] = None
    with lock:
        kind = state["display"].pop("pending", {}).get("kind", "")
    publish(event, {"kind": kind})
    with lock:
        snapshot = json.loads(json.dumps(state["display"]))
    publish("display.changed", snapshot)


def display_revert():
    undo, pending["undo"] = pending["undo"], None
    if undo:
        undo()
    display_done("display.reverted")


def zone_known(zone):
    try:
        zoneinfo.ZoneInfo(zone)
        return "/" in zone and ".." not in zone
    except Exception:
        return False


def time_status():
    now = datetime.datetime.fromtimestamp(time.time() + state.get("manual", 0), zoneinfo.ZoneInfo(state["time"]["zone"]))
    return dict(state["time"], date=now.strftime("%Y-%m-%d"), time=now.strftime("%H:%M"))


def zone_offsets(path):
    zones = urllib.parse.parse_qs(urllib.parse.urlparse(path).query).get("zone", [])
    now = datetime.datetime.now(datetime.timezone.utc)
    return [{"zone": z, "offset": int(now.astimezone(zoneinfo.ZoneInfo(z)).utcoffset().total_seconds())}
            for z in zones if zone_known(z)]


def pair_new():
    if not state["bluetooth"]["auto_pair"]:
        return
    publish("bluetooth.pairing", {"address": "AA:BB:CC:DD:EE:03", "name": "DualSense Wireless Controller"})
    time.sleep(1)
    with lock:
        for d in state["bluetooth"]["devices"]:
            if d["address"] == "AA:BB:CC:DD:EE:03":
                d["connected"] = True
        state["controllers"].append({"id": "aa:bb:cc:dd:ee:03", "name": "DualSense Wireless Controller",
                                     "brand": "playstation", "connection": "bluetooth", "vendor_id": "054c",
                                     "product_id": "0ce6", "has_guide": True, "battery": 45})
        state["bluetooth"]["auto_pair"] = False
    publish("bluetooth.paired", {"address": "AA:BB:CC:DD:EE:03", "name": "DualSense Wireless Controller"})
    publish("controller.added", {"id": "aa:bb:cc:dd:ee:03"})
    publish("bluetooth.auto_pair", {"enabled": False})


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def address_string(self):
        return "unix"

    def reply(self, status, body=None):
        data = b"" if body is None else json.dumps(body).encode()
        self.send_response(status)
        if body is not None:
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def error(self, status, code):
        self.reply(status, {"error": {"code": code, "message": code}})

    def body(self):
        n = int(self.headers.get("Content-Length") or 0)
        return json.loads(self.rfile.read(n) or b"{}")

    def do_GET(self):
        path = self.path
        if path == "/v1/events":
            return self.events()
        with lock:
            if path.startswith("/v1/time/zones"):
                return self.reply(200, {"zones": zone_offsets(path)})
            answers = {
                "/v1/time": time_status(),
                "/v1/xone": state["xone"],
                "/v1/installer": state["installer"],
                "/v1/moves": state["moves"],
                "/v1/installer/disks": {"disks": state["disks"]},
                "/v1/status": {"session_mode": os.environ.get("FAKE_SESSION", "cage"), "owneetos_version": "preview",
                               "mode": os.environ.get("FAKE_MODE", "installed")},
                "/v1/apps": {"apps": state["apps"], "focus": "home"},
                "/v1/steam": state["steam"],
                "/v1/update": state["update"],
                "/v1/system-update": state["system_update"],
                "/v1/apps/catalog": state["catalog"],
                "/v1/windows": state["windows"],
                "/v1/installs": {"installs": state["installs"]},
                "/v1/pointer": state["pointer"],
                "/v1/player": state["player"],
                "/v1/legend": state["legend"],
                "/v1/controllers": {"controllers": state["controllers"]},
                "/v1/network": state["network"],
                "/v1/network/wifi": {"networks": state["networks"]},
                "/v1/bluetooth": state["bluetooth"],
                "/v1/audio": state["audio"],
                "/v1/display": state["display"],
                "/v1/input/layout": {"layout": state["layout"], "supported": ["de", "es", "fr", "it", "us"]},
            }
            answer = json.loads(json.dumps(answers.get(path))) if path in answers else None
        if answer is None:
            return self.error(404, "not_found")
        self.reply(200, answer)

    def do_POST(self):
        path, body = self.path, self.body()
        if path == "/v1/xone/install":
            with lock:
                state["xone"] = {"needed": True, "state": "installing"}
            publish("xone.changed", state["xone"])

            def installed():
                with lock:
                    state["xone"] = {"needed": False, "state": "installed"}
                publish("xone.changed", state["xone"])
            later(3, installed)
            return self.reply(202)
        if path == "/v1/moves/same":
            # 5.0.1a / 6.6f: the files of a kept folder (Other, videos, music) that the destination's folder of
            # the same kind has already
            kinds = (("other", "altro", "autre", "autres", "otro", "andere", "sonstiges"),
                     ("videos", "video", "vidéos", "vídeos", "movies", "film", "films", "filme", "películas"),
                     ("music", "musica", "musik", "musique", "música", "songs", "canzoni", "brani", "chansons", "canciones", "lieder"))
            src, to = body.get("dir", ""), body.get("to", "")
            names = next((k for k in kinds if os.path.basename(src).lower() in k), ())
            root = os.path.expanduser("~") if to == "internal" else to
            dest = next((os.path.join(root, d) for d in (os.listdir(root) if os.path.isdir(root) else [])
                         if d.lower() in names and os.path.isdir(os.path.join(root, d))), "")
            same = []
            for base, _, files in os.walk(src):
                for f in files:
                    rel = os.path.relpath(os.path.join(base, f), src)
                    if dest and os.path.exists(os.path.join(dest, rel)):
                        same.append(rel)
            return self.reply(200, {"names": sorted(same)})
        if path == "/v1/disks/eject":
            # 6.12: the disk's folder goes, as when it is unplugged; a file ".busy" on it: still in use
            disk = body.get("path", "")
            if not disk.startswith("/tmp/disks/") or not os.path.isdir(disk):
                return self.reply(400, {"error": {"code": "disks.invalid", "message": "not a disk"}})
            if os.path.exists(os.path.join(disk, ".busy")):
                return self.reply(409, {"error": {"code": "disks.busy", "message": "in use"}})
            os.makedirs("/tmp/unplugged", exist_ok=True)
            os.rename(disk, os.path.join("/tmp/unplugged", os.path.basename(disk)))
            return self.reply(200, {})
        if path == "/v1/moves":
            games = body.get("games") or []
            with lock:
                state["moves"] = {"state": "copy", "paused": False, "index": 0, "count": len(games), "title": games[0]["title"],
                                  "percent": 0, "remove": bool(body.get("remove")) or bool(games[0].get("remove")),
                                  "failed": [], "skipped": [], "moved": [], "stop": False, "skip": False}
            remove_all = bool(body.get("remove"))   # or each game's own "remove" (6.6c)

            def seen(mv):
                return {k: v for k, v in mv.items() if k not in ("stop", "skip")}

            # a step with its percentage (6.6d: the copy, the check and the removal)
            def step(mv, name, pause):
                with lock:
                    mv.update(state=name, percent=0)
                for pct in range(0, 101, 5):
                    if name == "copy":
                        while mv["paused"] and not mv["stop"] and not mv["skip"]:
                            time.sleep(0.1)
                        if mv["stop"] or mv["skip"]:
                            return "stop" if mv["stop"] else "skip"
                    with lock:
                        mv["percent"] = pct
                    publish("moves.changed", seen(mv))
                    time.sleep(pause * (4 if os.environ.get("FAKE_MOVE_SLOW") else 1))
                return ""

            def run():
                mv = state["moves"]
                for i, g in enumerate(games):
                    with lock:
                        mv.update(index=i, title=g["title"], remove=remove_all or bool(g.get("remove")), skip=False)
                    how = step(mv, "copy", 0.15)
                    if how == "stop":
                        with lock:
                            mv["state"] = "cancelled"
                        publish("moves.changed", seen(mv))
                        return
                    if how == "skip":            # only this game (6.6d)
                        with lock:
                            mv["skipped"].append(g["title"])
                            mv["paused"] = False
                        continue
                    step(mv, "check", 0.1)
                    if os.environ.get("FAKE_MOVE_FAIL"):
                        with lock:
                            mv["failed"].append(g["title"])
                        continue
                    if mv["remove"]:
                        step(mv, "remove", 0.12)
                    with lock:
                        mv["moved"].append(g["dir"])
                with lock:
                    mv["state"] = "done"
                publish("moves.changed", seen(mv))
            threading.Thread(target=run, daemon=True).start()
            return self.reply(202)
        if path in ("/v1/moves/pause", "/v1/moves/resume", "/v1/moves/stop", "/v1/moves/skip"):
            mv = state["moves"]
            with lock:
                if path.endswith("pause"):
                    mv["paused"] = True
                elif path.endswith("resume"):
                    mv["paused"] = False
                elif path.endswith("skip"):
                    mv["skip"] = True
                else:
                    mv["stop"] = True
            publish("moves.changed", {k: v for k, v in mv.items() if k not in ("stop", "skip")})
            return self.reply(202)
        if path == "/v1/installer/start":
            disk = next((d for d in state["disks"] if d["path"] == body.get("disk")), None)
            if not disk or disk["size"] != body.get("size") or disk["serial"] != body.get("serial"):
                return self.error(409, "installer.disk_changed")
            if (disk["windows"] or disk["bitlocker"]) and not body.get("erase_windows"):
                return self.error(400, "installer.windows_not_confirmed")
            fail = os.environ.get("FAKE_INSTALL_FAIL", "")

            def progress(st, pct, err=""):
                with lock:
                    state["installer"] = {"state": st, "percent": pct, "error": err}
                publish("installer.changed", state["installer"])
            steps = [("preparing", 0), ("partitioning", 3), ("copying", 10), ("copying", 45), ("copying", 80),
                     ("setting_up", 90), ("boot", 97), ("done", 100)]
            for i, (st, pct) in enumerate(steps):
                if fail and st == "copying" and pct == 45:
                    later(0.6 * i, lambda: progress("failed", 0, fail))
                    break
                later(0.6 * i, lambda st=st, pct=pct: progress(st, pct))
            return self.reply(202)
        if path == "/v1/network/wifi/scan":
            later(1.5, lambda: publish("wifi.scan_done"))
            return self.reply(202)
        if path == "/v1/network/wifi/connect":
            ssid = body.get("ssid", "")
            publish("network.connecting", {"ssid": ssid})
            time.sleep(1.5)
            net = next((n for n in state["networks"] if n["ssid"] == ssid), None)
            if not net:
                return self.error(404, "network.not_found")
            if net["security"] != "open" and not net["known"]:
                password = body.get("password", "")
                if password == "":
                    return self.error(422, "network.password_required")
                if not 8 <= len(password) <= 63:
                    return self.error(400, "network.invalid_password")
                if password == "wrongpassword":
                    publish("network.connect_failed", {"ssid": ssid, "error": "network.wrong_password"})
                    return self.error(422, "network.wrong_password")
            set_connected(ssid)
            return self.reply(204)
        if path == "/v1/network/wifi/disconnect":
            set_connected("")
            return self.reply(204)
        if path == "/v1/bluetooth/auto-pair":
            with lock:
                state["bluetooth"]["auto_pair"] = bool(body.get("enabled"))
            publish("bluetooth.auto_pair", {"enabled": state["bluetooth"]["auto_pair"]})
            if state["bluetooth"]["auto_pair"]:
                later(3, pair_new)
            return self.reply(204)
        if path.startswith("/v1/bluetooth/devices/") and path.endswith("/disconnect"):
            address = path.split("/")[4].upper()
            with lock:
                for d in state["bluetooth"]["devices"]:
                    if d["address"] == address:
                        d["connected"] = False
                state["controllers"] = [c for c in state["controllers"] if c["id"].upper() != address]
            publish("controller.removed", {"id": address.lower()})
            return self.reply(204)
        if path == "/v1/display/confirm":
            pending["undo"] = None
            display_done("display.confirmed")
            return self.reply(204)
        if path == "/v1/display/revert":
            display_revert()
            return self.reply(204)
        if path.startswith("/v1/power/"):
            return self.reply(204)
        if path == "/v1/system-update/check":
            sysupdate(checking=True)
            now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
            later(1.5, lambda: sysupdate(**dict(NEW_RELEASE, state="available", checking=False, checked=now,
                                                listed=True, releases=RELEASES)))
            return self.reply(202)
        if path == "/v1/system-update/size":
            version = body.get("version", "")
            sysupdate(goto={"version": version, "size": 0, "sizing": True})
            later(2.5, lambda: sysupdate(goto={"version": version, "size": 1503238553, "sizing": False}))
            return self.reply(202)
        if path == "/v1/system-update/go-to":
            sysupdate(version=body.get("version", ""), size=1503238553, packages=[], notes={})
            sysupdate_install()
            return self.reply(202)
        if path == "/v1/system-update/install":
            sysupdate_install()
            return self.reply(202)
        if path == "/v1/system-update/go-back":
            sysupdate(back="working")
            later(1, lambda: sysupdate(back="failed" if SYSUPDATE == "backfail" else "done"))
            return self.reply(202)
        if path == "/v1/system-update/notice-seen":
            sysupdate(rolled_back="", back="")
            return self.reply(204)
        if path in ("/v1/update/check", "/v1/update/apply"):
            pkgs = [{"name": "owneetd", "from": "0.11.7-1", "to": "0.11.8-1"},
                    {"name": "owneet-frontend", "from": "0.16.4-1", "to": "0.16.5-1"}]
            def result(st):
                with lock:
                    state["update"].update(st)
                publish("update.changed", dict(state["update"]))
            if path.endswith("check"):
                later(1.5, lambda: result({"state": "available", "packages": pkgs, "running": False}))
            else:
                later(0.5, lambda: result({"state": "installing", "packages": pkgs, "running": True}))
                later(3, lambda: result({"state": "done", "packages": pkgs, "running": False}))
            return self.reply(202)
        if path.startswith("/v1/apps/catalog/"):
            _, _, _, _, app_id, action = path.split("/")
            catalog = state["catalog"]
            app = next((a for a in catalog["apps"] if a["id"] == app_id), None)
            if not app:
                return self.error(404, "apps.unknown")
            if any(a.get("busy") for a in catalog["apps"]):
                return self.error(409, "apps.busy")
            store = app.get("kind") == "store"
            own = store or app.get("kind") == "program"     # an app with its own package, not the browser
            web = [a for a in catalog["apps"] if a.get("kind") not in ("store", "program")]
            installed = [a for a in web if a["installed"]]

            def finish():
                with lock:
                    app.pop("busy", None)
                    app["installed"] = action == "install"
                    if store:       # 5.0.1: Steam's own package
                        state["steam"]["installed"] = action == "install"
                    engine = any(a["installed"] for a in web)
                    for a in web:
                        a["sizeMiB"] = 0 if engine else 500
                    data = json.loads(json.dumps(catalog))
                data["result"] = {"id": app_id, "action": action, "ok": True}
                publish("apps.catalog.changed", data)
            slow = own or (action == "install" and not installed) or (action == "remove" and installed == [app])
            if not slow:
                finish()
                return self.reply(202)
            with lock:
                app["busy"] = action
                data = json.loads(json.dumps(catalog))
            publish("apps.catalog.changed", data)
            later(3 if action == "install" else 1.5, finish)
            return self.reply(202)
        if path == "/v1/apps/launch":  # a game on a disk (4.5): its window appears after a few seconds
            app = {"id": body.get("id", "game"), "name": body.get("name", ""), "kind": "game"}
            with lock:
                state["apps"].append(app)
            publish("app.started", app)
            # 4.9: an emulator of the user's; OldBoxEmu, with a game and no option -g, closes straight away
            words = base64.b64decode(body["command"][1]).split(b"\0") if body.get("command", [""])[0].endswith("owneet-emulator-run") else []
            if words:
                print("emulator:", [w.decode() for w in words[1:]], flush=True)
            if len(words) > 2 and b"OldBoxEmu" in words[1] and words[2] and b"-g" not in words[3:]:
                def ended():
                    with lock:
                        state["apps"].remove(app)
                    publish("app.exited", {"id": app["id"], "name": app["name"], "result": "exit-code"})
                later(1.5, ended)
                return self.reply(201, {"id": app["id"]})
            later(4, lambda: publish("focus.changed", {"focus": app["id"]}))
            return self.reply(201, {"id": app["id"]})
        if path == "/v1/legend":    # 5.6a: the interface closes it (View in the app opens it: a step's event)
            if body.get("action") != "close":
                return self.error(400, "legend.invalid")
            with lock:
                app = state["legend"].get("app", "")
                state["legend"] = {"open": False}
            publish("legend.changed", {"open": False, "app": app})
            return self.reply(204)
        if path == "/v1/player":    # 5.6: what the console sends; the player "plays" the item
            items, i = body.get("items") or [{}], body.get("index", 0)
            it = items[i]
            video = body.get("kind") != "music"
            player = {"open": True, "kind": body.get("kind"), "index": i, "count": len(items), "path": it.get("path", ""),
                      "title": it.get("title", ""), "folder": it.get("folder", ""), "artist": it.get("artist", ""),
                      "album": it.get("album", ""), "position": 95 if video else 30, "duration": 1500 if video else 214,
                      "paused": False, "autoplay": body.get("autoplay", True),
                      "audio_language": body.get("audio_language", ""), "subtitles": body.get("subtitles", "")}
            app = {"id": "player", "name": it.get("title", ""), "kind": "media"}
            with lock:
                state["apps"] = [a for a in state["apps"] if a["id"] != "player"] + [app]
                state["player"] = player
            publish("app.started", app)
            publish("player.changed", player)
            later(1, lambda: publish("focus.changed", {"focus": "player"}))
            return self.reply(201, player)
        if path.startswith("/v1/apps/") and path.endswith("/close"):
            app_id = urllib.parse.unquote(path[len("/v1/apps/"):-len("/close")])
            with lock:
                app = next((a for a in state["apps"] if a["id"] == app_id), None)
                state["apps"] = [a for a in state["apps"] if a["id"] != app_id]
                if app_id == "player":
                    state["player"] = dict(state["player"], open=False)
                player = dict(state["player"])
            if app is None:
                return self.error(404, "apps.unknown_app")
            publish("app.exited", {"id": app_id, "name": app["name"], "result": "success"})
            if app_id == "player":
                publish("player.changed", player)
            publish("focus.changed", {"focus": "home"})
            return self.reply(204)
        if path == "/v1/pointer":   # 4.7: on for a running app, off by hand
            with lock:
                if body.get("on"):
                    if not any(a["id"] == body.get("app") for a in state["apps"]):
                        return self.error(404, "apps.unknown")
                    state["pointer"] = {"on": True, "app": body["app"]}
                else:
                    state["pointer"] = {"on": False, "reason": "user"}
                snapshot = dict(state["pointer"])
            publish("pointer.changed", snapshot)
            return self.reply(204)
        if path in ("/v1/input/text", "/v1/input/key", "/v1/input/pointer", "/v1/input/click"):
            return self.reply(204)
        if path.startswith("/v1/apps/") and path.endswith("/focus"):
            return self.reply(204)
        if path == "/v1/installs/inspect":
            return self.reply(200, install_inspect(body))
        if path == "/v1/installs":
            info = install_inspect(body)
            with lock:
                first = not state["installs"]
                state["installs"].append({"dest": body["dest"], "title": body.get("title", ""), "kind": body["kind"],
                                          "installer": body["installer"], "state": "installing" if first else "queued",
                                          "done": 0, "total": info["need"] if body["kind"] == "sh" else 0})
                if first:
                    mark_installing(state["installs"][-1])
                snapshot = installs_copy()
            publish("installs.changed", snapshot)
            if first:
                later(1, install_tick)
            return self.reply(202)
        if path == "/v1/installs/stop":
            with lock:
                gone = [i for i in state["installs"] if i["dest"] == body.get("dest")]
                state["installs"] = [i for i in state["installs"] if i["dest"] != body.get("dest")]
                if gone and gone[0]["state"] == "installing":
                    unmark_installing(gone[0])
                    nxt = next((i for i in state["installs"] if i["state"] == "queued"), None)
                    if nxt:
                        nxt["state"] = "installing"
                        mark_installing(nxt)
                snapshot = installs_copy()
            if not gone:
                return self.error(404, "installs.not_found")
            publish("installs.changed", snapshot)
            publish("install.failed", {"dest": gone[0]["dest"], "title": gone[0]["title"], "reason": "cancelled"})
            return self.reply(204)
        if path == "/v1/installs/uninstall":
            dest = body.get("dest", "")
            if not os.path.exists(os.path.join(dest, ".owneet-installed")):
                return self.error(404, "installs.not_found")
            shutil.rmtree(dest)
            return self.reply(204)
        if path == "/v1/windows/needed":
            with lock:
                w = state["windows"]
                first = not w["needed"]
                w["needed"] = True
                if first:
                    w["state"] = "downloading"
            if first:
                later(1, windows_tick)
            return self.reply(204)
        if path == "/v1/steam":
            req = body
            if req.get("ask"):     # 4.2c: the next start asks the user first (Steam shown at once)
                return self.reply(202)
            with lock:
                steam = state["steam"]
                if not steam["allowed"]:
                    return self.error(409, "steam.needs_install")
                # 4.2c: Steam's confirmation is accepted at once; downloads move on by themselves
                if req.get("install"):
                    later(1.5, lambda: steam_install(req["install"]))
                elif req.get("uninstall"):
                    later(1.5, lambda: steam_uninstall(req["uninstall"]))
                starting = not steam["running"]
                steam["running"] = True
                if starting:
                    state["apps"].append({"id": "steam", "name": "Steam", "kind": "app"})
            if starting:   # Steam's window appears after a while (minutes the first time)
                publish("app.started", {"id": "steam", "name": "Steam", "kind": "app"})
                later(6, lambda: (state["steam"].update(prepared=True), publish("app.window", {"id": "steam"})))
            return self.reply(202)
        self.error(404, "not_found")

    def do_PUT(self):
        path, body = self.path, self.body()
        if path == "/v1/time/now":
            try:
                t = datetime.datetime.strptime(body.get("date", "") + " " + body.get("time", ""), "%Y-%m-%d %H:%M")
            except ValueError:
                return self.error(400, "time.bad_time")
            name = body.get("zone") or state["time"]["zone"]
            if not zone_known(name):
                return self.error(400, "time.unknown_zone")
            zone = zoneinfo.ZoneInfo(name)
            with lock:
                state["manual"] = t.replace(tzinfo=zone).timestamp() - time.time()
            publish("time.changed", time_status())
            return self.reply(200, time_status())
        if path == "/v1/time/zone":
            zone = body.get("zone", "")
            if not zone_known(zone):
                return self.error(400, "time.unknown_zone")
            with lock:
                state["time"]["zone"] = zone
            publish("time.changed", time_status())
            return self.reply(200, time_status())
        if path == "/v1/network/wifi/enabled":
            with lock:
                state["network"]["wifi"]["enabled"] = bool(body.get("enabled"))
            set_connected("Casa Rossi" if body.get("enabled") else "")
            return self.reply(204)
        if path == "/v1/display/mode":
            mode = body.get("mode", "")
            if mode != "auto" and mode not in state["display"]["modes"]:
                return self.error(400, "display.unknown_mode")
            before = state["display"]["mode"]
            state["display"]["mode"] = mode
            display_change("mode", lambda: state["display"].update(mode=before))
            return self.reply(204)
        if path == "/v1/display/screen":
            target = body.get("id", "")
            if target not in [x["id"] for x in state["display"]["screens"]]:
                return self.error(404, "display.unknown_screen")
            before = next(x["id"] for x in state["display"]["screens"] if x["active"])

            def use(screen_id):
                for x in state["display"]["screens"]:
                    x["active"] = x["id"] == screen_id
            use(target)
            display_change("screen", lambda: use(before))
            return self.reply(204)
        if path == "/v1/display/brightness":
            state["display"]["brightness"] = int(body.get("value", 0))
            return self.reply(204)
        if path in ("/v1/audio/mute", "/v1/audio/volume"):
            with lock:
                state["audio"].update(body)
        if path == "/v1/input/layout":
            with lock:
                state["layout"] = body.get("layout", "us")
        if path.startswith("/v1/audio/") or path == "/v1/input/layout":
            publish("input.layout_changed" if "layout" in path else "audio.changed", body)
            return self.reply(204)
        self.error(404, "not_found")

    def do_DELETE(self):
        path = self.path
        if path.startswith("/v1/network/wifi/"):
            ssid = urllib.parse.unquote(path[len("/v1/network/wifi/"):])
            with lock:
                for n in state["networks"]:
                    if n["ssid"] == ssid:
                        n["known"] = False
            if state["network"]["wifi"].get("ssid") == ssid:
                set_connected("")
            publish("network.forgotten", {"ssid": ssid})
            return self.reply(204)
        if path.startswith("/v1/bluetooth/devices/"):
            address = path.split("/")[4].upper()
            with lock:
                state["bluetooth"]["devices"] = [d for d in state["bluetooth"]["devices"] if d["address"] != address]
                state["controllers"] = [c for c in state["controllers"] if c["id"].upper() != address]
            publish("bluetooth.forgotten", {"address": address})
            publish("controller.removed", {"id": address.lower()})
            return self.reply(204)
        self.error(404, "not_found")

    def events(self):
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.end_headers()
        q = queue.Queue()
        with lock:
            listeners.append(q)
        try:
            while True:
                kind, data = q.get()
                block = json.dumps({"type": kind, "data": data})
                self.wfile.write(f"event: {kind}\ndata: {block}\n\n".encode())
                self.wfile.flush()
        except OSError:
            pass
        finally:
            with lock:
                listeners.remove(q)


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True


def read_events(path):
    while True:
        with open(path) as fifo:
            for line in fifo:
                kind, _, data = line.strip().partition(" ")
                if not kind:
                    continue
                payload = json.loads(data) if data else None
                with lock:            # games and apps announced by events are "running"
                    if kind == "fake.steam":
                        state["steam"].update(payload)
                        kind, payload = "steam.changed", json.loads(json.dumps(state["steam"]))
                    if kind == "legend.changed":
                        state["legend"] = dict(payload)
                    if kind == "app.started":
                        state["apps"].append(payload)
                    elif kind == "app.exited":
                        state["apps"] = [a for a in state["apps"] if a["id"] != payload["id"]]
                publish(kind, payload)


if __name__ == "__main__":
    sock = sys.argv[1]
    sysupdate_start()
    if os.environ.get("FAKE_FIRSTSTART"):   # a new console: no network joined yet
        state["time"]["synchronized"] = False
        state["network"]["state"] = "disconnected"
        state["network"]["wifi"].update({"state": "disconnected", "ssid": "", "strength": 0})
        for n in state["networks"]:
            n["connected"] = False
            n["known"] = False
    if os.environ.get("FAKE_STEAM"):   # the invented Steam folder of fake-steam.py
        state["steam"].update({"prepared": True, "account": True, "nvidia": True, "games": ["2001", "2002", "2010"],
                               "away": {"2003": "Games SSD"}})
    if len(sys.argv) > 2:
        threading.Thread(target=read_events, args=(sys.argv[2],), daemon=True).start()
    if os.path.exists(sock):
        os.remove(sock)
    Server(sock, Handler).serve_forever()
