#!/usr/bin/env python3
"""Talks to KDE Connect over D-Bus for services/KdeConnect.qml.

Prints one JSON object per line: {"event": "devices", "available": bool, "devices": [...]} whenever
something changes, and {"event": "error" | "shared" | "mounted", "device": id, ...} for what was asked.
Commands come in on stdin, also as JSON lines: {"cmd": "share", "device": id, "urls": [...]}.
"""

import json
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

SERVICE = "org.kde.kdeconnect"
ROOT = "/modules/kdeconnect"
DEVICE = "org.kde.kdeconnect.device"
PROPS = "org.freedesktop.DBus.Properties"

bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
loop = GLib.MainLoop()
pending = 0
available = False


def emit(event, **data):
    print(json.dumps({"event": event, **data}), flush=True)


def call(path, iface, method, args=None, timeout=3000):
    return bus.call_sync(
        SERVICE, path, iface, method, args, None, Gio.DBusCallFlags.NO_AUTO_START, timeout, None
    ).unpack()


def get_all(path, iface):
    try:
        return call(path, PROPS, "GetAll", GLib.Variant("(s)", (iface,)))[0]
    except GLib.Error:
        return {}


def device_path(device, plugin=""):
    return f"{ROOT}/devices/{device}" + (f"/{plugin}" if plugin else "")


def read_devices():
    found = []
    # Only the ones in reach
    for device in call(ROOT, f"{SERVICE}.daemon", "devices", GLib.Variant("(bb)", (True, False)))[0]:
        info = get_all(device_path(device), DEVICE)
        paired = bool(info.get("isPaired", False))
        battery = get_all(device_path(device, "battery"), f"{DEVICE}.battery") if paired else {}
        found.append(
            {
                "id": device,
                "name": info.get("name", device),
                "type": info.get("type", "phone"),
                "paired": paired,
                # 0 not paired, 1 asked by us, 2 asked by the device, 3 paired
                "pairState": int(info.get("pairState", 3 if paired else 0)),
                "key": info.get("verificationKey", ""),
                "battery": int(battery.get("charge", -1)),
                "charging": bool(battery.get("isCharging", False)),
            }
        )
    return sorted(found, key=lambda d: (not d["paired"], d["name"].lower()))


def refresh():
    global pending
    pending = 0
    devices = []
    if available:
        try:
            devices = read_devices()
        except GLib.Error as e:
            print(e.message, file=sys.stderr)
    emit("devices", available=available, devices=devices)
    return False


def refresh_soon(*_):
    global pending
    if not pending:
        pending = GLib.timeout_add(150, refresh)


def on_owner(_bus, _name, _owner):
    global available
    available = True
    refresh_soon()


def on_vanished(_bus, _name):
    global available
    available = False
    refresh_soon()


def act(device, path, iface, method, args=None, done=None, timeout=5000):
    def finished(_bus, result):
        try:
            value = bus.call_finish(result).unpack()
        except GLib.Error as e:
            emit("error", device=device, message=e.message.split(": ", 1)[-1])
            return
        if done:
            done(value)

    bus.call(SERVICE, path, iface, method, args, None, Gio.DBusCallFlags.NO_AUTO_START, timeout, None, finished)


def handle(message):
    cmd, device = message["cmd"], message.get("device", "")
    if cmd == "refresh":
        if available:
            act("", ROOT, f"{SERVICE}.daemon", "forceOnNetworkChange", done=refresh_soon)
        refresh_soon()
    elif cmd in ("requestPairing", "acceptPairing", "cancelPairing", "unpair"):
        act(device, device_path(device), DEVICE, cmd, done=refresh_soon)
    elif cmd == "ring":
        act(device, device_path(device, "findmyphone"), f"{DEVICE}.findmyphone", "ring")
    elif cmd == "clipboard":
        act(device, device_path(device, "clipboard"), f"{DEVICE}.clipboard", "sendClipboard",
            done=lambda _: emit("shared", device=device, count=0))
    elif cmd == "share":
        urls = message["urls"]
        act(device, device_path(device, "share"), f"{DEVICE}.share", "shareUrls", GLib.Variant("(as)", (urls,)),
            done=lambda _: emit("shared", device=device, count=len(urls)))
    elif cmd == "browse":
        sftp, iface = device_path(device, "sftp"), f"{DEVICE}.sftp"

        def listed(value):
            # The shortest directory is the storage root, the others are inside it
            paths = sorted(value[0], key=len)
            if paths:
                emit("mounted", device=device, path=paths[0])
            else:
                emit("error", device=device, message="The phone shares no storage")

        def mounted(value):
            if value[0]:
                act(device, sftp, iface, "getDirectories", done=listed)
            else:
                act(device, sftp, iface, "getMountError",
                    done=lambda v: emit("error", device=device, message=v[0] or "Could not open the phone's storage"))

        act(device, sftp, iface, "mountAndWait", done=mounted, timeout=30000)


def on_stdin(channel, condition):
    status, line, _, _ = channel.read_line()
    if status == GLib.IOStatus.EOF:
        loop.quit()
        return False
    if line and line.strip():
        try:
            handle(json.loads(line))
        except (ValueError, KeyError) as e:
            print(f"Bad command: {e!r}", file=sys.stderr)
    return True


def on_signal(_bus, _sender, path, _iface, signal, args):
    if signal == "pairingFailed":
        emit("error", device=path.rsplit("/", 1)[-1], message=args.unpack()[0])
    refresh_soon()


for iface in (f"{SERVICE}.daemon", DEVICE, f"{DEVICE}.battery"):
    bus.signal_subscribe(SERVICE, iface, None, None, None, Gio.DBusSignalFlags.NONE, on_signal)

Gio.bus_watch_name_on_connection(bus, SERVICE, Gio.BusNameWatcherFlags.NONE, on_owner, on_vanished)

stdin = GLib.IOChannel.unix_new(0)
stdin.set_flags(GLib.IOFlags.NONBLOCK)
GLib.io_add_watch(stdin, GLib.PRIORITY_DEFAULT, GLib.IOCondition.IN | GLib.IOCondition.HUP, on_stdin)

loop.run()
