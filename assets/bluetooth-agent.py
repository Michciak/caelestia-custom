#!/usr/bin/env python3
"""The Bluetooth pairing agent, for services/BtPairing.qml.

BlueZ asks it whatever a pairing needs from the person, and whether a device that is not trusted may connect. Each
question goes out as a JSON line, {"event": "ask", "id": 3, "kind": "confirm", "device": path, "name": "Phone", "icon":
"phone", "code": "012345"}, and
BlueZ only gets its answer once {"cmd": "answer", "id": 3, "value": true} comes in on stdin. With "trust": true the device
is not asked about again. {"event": "done", "id": 3} means there is nothing to answer any more. Pairing is started from here too, {"cmd": "pair", "device": path}, as this is
the one way to know why it failed: {"event": "paired", "device": path, "error": "AuthenticationFailed"}.
"""

import json
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

BLUEZ = "org.bluez"
PATH = "/caelestia/bluetooth"

AGENT = Gio.DBusNodeInfo.new_for_xml("""
<node>
  <interface name="org.bluez.Agent1">
    <method name="Release"/>
    <method name="Cancel"/>
    <method name="RequestPinCode"><arg type="o" direction="in"/><arg type="s" direction="out"/></method>
    <method name="RequestPasskey"><arg type="o" direction="in"/><arg type="u" direction="out"/></method>
    <method name="RequestConfirmation"><arg type="o" direction="in"/><arg type="u" direction="in"/></method>
    <method name="RequestAuthorization"><arg type="o" direction="in"/></method>
    <method name="AuthorizeService"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
    <method name="DisplayPinCode"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
    <method name="DisplayPasskey">
      <arg type="o" direction="in"/><arg type="u" direction="in"/><arg type="q" direction="in"/>
    </method>
  </interface>
</node>
""").interfaces[0]

bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
loop = GLib.MainLoop()
count = 0
question = None  # { id, kind, device, invocation, shown }, without an invocation when it only shows a code
pairing = set()  # Devices being paired from here


def emit(event, **data):
    print(json.dumps({"event": event, **data}), flush=True)


def call(path, iface, method, args=None, done=None, timeout=30000):
    def finished(_bus, result):
        error = ""
        try:
            bus.call_finish(result)
        except GLib.Error as e:
            error = (Gio.DBusError.get_remote_error(e) or "").rsplit(".", 1)[-1] or "Failed"
            print(f"{method} {path}: {e.message}", file=sys.stderr)
        if done:
            done(error)

    bus.call(BLUEZ, path, f"{BLUEZ}.{iface}", method, args, None, Gio.DBusCallFlags.NO_AUTO_START, timeout, None, finished)


def describe(device):
    try:
        props = bus.call_sync(
            BLUEZ, device, "org.freedesktop.DBus.Properties", "GetAll", GLib.Variant("(s)", (f"{BLUEZ}.Device1",)), None,
            Gio.DBusCallFlags.NO_AUTO_START, 1000, None
        ).unpack()[0]
    except GLib.Error:
        props = {}
    # The device picks its name, so it could be anything
    return {"name": " ".join(props.get("Alias", "").split())[:64], "icon": props.get("Icon", "")}


def set_trusted(device):
    value = GLib.Variant("(ssv)", (f"{BLUEZ}.Device1", "Trusted", GLib.Variant("b", True)))
    bus.call(BLUEZ, device, "org.freedesktop.DBus.Properties", "Set", value, None, Gio.DBusCallFlags.NO_AUTO_START, -1, None)


def ask(kind, device, invocation=None, **data):
    global question, count
    drop()
    count += 1
    question = {"id": count, "kind": kind, "device": device, "invocation": invocation}
    question["shown"] = describe(device)
    emit("ask", id=count, kind=kind, device=device, **question["shown"], **data)


def drop():
    """The question is of no use any more."""
    global question
    if question:
        if question["invocation"]:
            question["invocation"].return_dbus_error(f"{BLUEZ}.Error.Canceled", "Canceled")
        emit("done", id=question["id"])
        question = None


def answer(value, trust):
    global question
    kind, device, invocation = question["kind"], question["device"], question["invocation"]
    if kind == "passkey" and value is not False:
        value = int(value)
    question = None
    if not invocation:
        cancel(device)
    elif value is False:
        invocation.return_dbus_error(f"{BLUEZ}.Error.Rejected", "Rejected")
    elif kind == "pin":
        invocation.return_value(GLib.Variant("(s)", (value,)))
    elif kind == "passkey":
        invocation.return_value(GLib.Variant("(u)", (value,)))
    else:
        # Before the answer, as the next service of the device is up right after it
        if trust:
            set_trusted(device)
        invocation.return_value(None)


def on_agent_call(_bus, _sender, _path, _iface, method, args, invocation):
    device, *args = args.unpack() or [None]
    if method == "RequestConfirmation":
        ask("confirm", device, invocation, code=f"{args[0]:06}")
    elif method == "RequestAuthorization":
        ask("pair", device, invocation)
    elif method == "RequestPinCode":
        ask("pin", device, invocation)
    elif method == "RequestPasskey":
        ask("passkey", device, invocation)
    elif method == "AuthorizeService":
        ask("connect", device, invocation)
    elif method in ("DisplayPinCode", "DisplayPasskey"):
        invocation.return_value(None)
        code, typed = args if len(args) > 1 else (args[0], 0)
        code = code if isinstance(code, str) else f"{code:06}"
        if question and (question["kind"], question["device"]) == ("show", device):
            emit("ask", id=question["id"], kind="show", device=device, **question["shown"], code=code, typed=typed)
        else:
            ask("show", device, code=code, typed=typed)
    else:
        invocation.return_value(None)
        drop()


def pair(device):
    def paired(error):
        pairing.discard(device)
        if question and question["device"] == device:
            drop()
        if error not in ("", "AlreadyExists"):
            emit("paired", device=device, error=error)
            return
        # For it to also connect by itself later on
        set_trusted(device)
        # Not everything that can be paired can be connected to, so it does not matter if this fails
        call(device, "Device1", "Connect", done=lambda _: emit("paired", device=device, error=""))

    pairing.add(device)
    call(device, "Device1", "Pair", done=paired, timeout=180000)


def cancel(device):
    """Stops pairing with it, or connecting to it."""
    # With no pairing going on, CancelPairing makes BlueZ forget the device
    call(device, "Device1", "CancelPairing" if device in pairing else "Disconnect")


def handle(message):
    cmd = message["cmd"]
    if cmd == "pair" and message["device"] not in pairing:
        pair(message["device"])
    elif cmd == "cancel":
        cancel(message["device"])
    elif cmd == "answer" and question and question["id"] == message["id"]:
        answer(message["value"], message.get("trust", False))


def on_stdin(channel, _condition):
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


def on_bluez(*_):
    call("/org/bluez", "AgentManager1", "RegisterAgent", GLib.Variant("(os)", (PATH, "KeyboardDisplay")))
    call("/org/bluez", "AgentManager1", "RequestDefaultAgent", GLib.Variant("(o)", (PATH,)))


bus.register_object(PATH, AGENT, on_agent_call, None, None)
# Also when it starts again, as it does not remember its agents
Gio.bus_watch_name_on_connection(bus, BLUEZ, Gio.BusNameWatcherFlags.NONE, on_bluez, lambda *_: drop())

stdin = GLib.IOChannel.unix_new(0)
stdin.set_flags(GLib.IOFlags.NONBLOCK)
GLib.io_add_watch(stdin, GLib.PRIORITY_DEFAULT, GLib.IOCondition.IN | GLib.IOCondition.HUP, on_stdin)

loop.run()
