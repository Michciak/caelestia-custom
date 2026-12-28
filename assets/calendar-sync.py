#!/usr/bin/env python3
"""Fetch iCal feeds listed in ~/.config/caelestia/calendar.json and print events as JSON.

Output (stdout): {"events": [...], "errors": [...], "calendars": [...]}
Each event: uid, title, start, end (ms since epoch), allDay, location, description,
calendar, colour, alarms (minutes before start; empty list = use default),
dayOff (public holiday from Google's Polish holidays calendar).

Feeds are cached in ~/.cache/caelestia/calendar/ so the last good copy is used when offline.
"""

import datetime as dt
import hashlib
import json
import os
import sys
import urllib.parse
import urllib.request

import icalendar
import recurring_ical_events

HOME = os.path.expanduser("~")
CONFIG = os.path.join(os.environ.get("XDG_CONFIG_HOME", f"{HOME}/.config"), "caelestia", "calendar.json")
CACHE_DIR = os.path.join(os.environ.get("XDG_CACHE_HOME", f"{HOME}/.cache"), "caelestia", "calendar")

PAST_DAYS = 62
FUTURE_DAYS = 400
DEFAULT_COLOURS = ["#8ab4f8", "#f28b82", "#81c995", "#fdd663", "#c58af9", "#78d9ec"]


def load_config() -> dict:
    try:
        with open(CONFIG) as f:
            return json.load(f)
    except FileNotFoundError:
        return {}


def fetch(url: str) -> bytes:
    """Download a feed, falling back to the cached copy when the network fails."""
    os.makedirs(CACHE_DIR, mode=0o700, exist_ok=True)
    cache = os.path.join(CACHE_DIR, hashlib.sha256(url.encode()).hexdigest()[:24] + ".ics")
    url = url.replace("webcal://", "https://", 1)
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "caelestia-calendar"})
        with urllib.request.urlopen(req, timeout=20) as r:
            data = r.read()
        tmp = cache + ".tmp"
        with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "wb") as f:
            f.write(data)
        os.replace(tmp, cache)
        return data
    except Exception:
        if os.path.exists(cache):
            with open(cache, "rb") as f:
                return f.read()
        raise


def to_ms(value, all_day: bool) -> int:
    if isinstance(value, dt.datetime):
        if value.tzinfo is None:
            value = value.astimezone()  # floating time = local time
        return int(value.timestamp() * 1000)
    # date (all day): local midnight
    return int(dt.datetime(value.year, value.month, value.day).astimezone().timestamp() * 1000)


def alarms_of(ev) -> list[int]:
    out = []
    for alarm in ev.walk("VALARM"):
        trig = alarm.get("TRIGGER")
        if trig is None:
            continue
        td = trig.dt
        if isinstance(td, dt.timedelta):
            out.append(int(-td.total_seconds() // 60))
    return sorted(set(m for m in out if m >= 0))


def holiday_info(url: str, description: str) -> tuple[str, bool]:
    """Description and day-off flag for an event, fixing Google's holiday labels.

    Google's Polish holidays calendar labels every observance (Mother's Day, New Year's Eve...)
    "Święto religijne" and adds a hint on hiding them; "Święto państwowe" are the statutory days off.
    """
    if "holiday@group.v.calendar.google.com" not in urllib.parse.unquote(url):
        return description, False
    label = description.strip().split("\n", 1)[0].strip()
    if label == "Święto religijne":
        return "Dzień okolicznościowy", False
    return description, label == "Święto państwowe"


def main() -> None:
    cfg = load_config()
    calendars = cfg.get("calendars", [])
    now = dt.datetime.now().astimezone()
    start = now - dt.timedelta(days=PAST_DAYS)
    end = now + dt.timedelta(days=FUTURE_DAYS)

    events, errors, cal_info = [], [], []
    for i, cal in enumerate(calendars):
        url = (cal.get("url") or "").strip()
        name = cal.get("name") or f"Calendar {i + 1}"
        colour = cal.get("colour") or cal.get("color") or DEFAULT_COLOURS[i % len(DEFAULT_COLOURS)]
        cal_info.append({"name": name, "colour": colour})
        if not url or cal.get("enabled") is False:
            continue
        try:
            ical = icalendar.Calendar.from_ical(fetch(url))
            for ev in recurring_ical_events.of(ical).between(start, end):
                if ev.name != "VEVENT" or str(ev.get("STATUS", "")).upper() == "CANCELLED":
                    continue
                s = ev.get("DTSTART").dt
                all_day = not isinstance(s, dt.datetime)
                e = ev.get("DTEND").dt if ev.get("DTEND") else (s + dt.timedelta(days=1) if all_day else s)
                description, day_off = holiday_info(url, str(ev.get("DESCRIPTION", "")))
                events.append({
                    "uid": str(ev.get("UID", "")),
                    "title": str(ev.get("SUMMARY", "")) or "(no title)",
                    "start": to_ms(s, all_day),
                    "end": to_ms(e, all_day),
                    "allDay": all_day,
                    "location": str(ev.get("LOCATION", "")),
                    "description": description,
                    "dayOff": day_off,
                    "calendar": name,
                    "colour": colour,
                    "alarms": alarms_of(ev),
                })
        except Exception as exc:  # report per-calendar, keep the others
            errors.append(f"{name}: {exc}")

    events.sort(key=lambda e: (e["start"], not e["allDay"], e["title"]))
    settings = {
        "refreshMinutes": int(cfg.get("refreshMinutes", 15)),
        "defaultReminderMinutes": int(cfg.get("defaultReminderMinutes", 10)),
        "allDayReminderTime": str(cfg.get("allDayReminderTime", "09:00")),
        "reminders": cfg.get("reminders", True) is not False,
    }
    json.dump({"events": events, "errors": errors, "calendars": cal_info, "settings": settings}, sys.stdout)


if __name__ == "__main__":
    main()
