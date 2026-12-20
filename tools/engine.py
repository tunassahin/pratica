"""Reference implementation of Pratica's deadline engine, in Python.

The Swift app (Pratica/Model/Engine.swift) implements the same rules. tools/make_fixtures.py runs this
file on many random profiles and writes PraticaTests/fixtures.json; the Swift tests read that file and
must produce the same steps, dates, statuses and order. Dates are whole days, counted as days since
1970-01-01 with integer arithmetic only, so both languages agree exactly and time zones never enter.
"""

from __future__ import annotations

import json
import pathlib

CONTENT = pathlib.Path(__file__).resolve().parents[1] / "Pratica" / "Resources" / "content.json"
SOON = 14                       # days: "due soon"
REMIND_BEFORE = (7, 1, 0)       # reminder offsets in days before a deadline


# ------------------------------------------------------------------ days

def ordinal(y: int, m: int, d: int) -> int:
    """Days since 1970-01-01 (Howard Hinnant's days_from_civil)."""
    y -= m <= 2
    era = (y if y >= 0 else y - 399) // 400
    yoe = y - era * 400
    doy = (153 * (m + (-3 if m > 2 else 9)) + 2) // 5 + d - 1
    doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
    return era * 146097 + doe - 719468


def civil(z: int) -> tuple:
    z += 719468
    era = (z if z >= 0 else z - 146096) // 146097
    doe = z - era * 146097
    yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
    y = yoe + era * 400
    doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
    mp = (5 * doy + 2) // 153
    d = doy - (153 * mp + 2) // 5 + 1
    m = mp + (3 if mp < 10 else -9)
    return y + (m <= 2), m, d


def iso(z: int) -> str:
    y, m, d = civil(z)
    return f"{y:04d}-{m:02d}-{d:02d}"


def parse(s: str) -> int:
    y, m, d = map(int, s.split("-"))
    return ordinal(y, m, d)


def weekday(z: int) -> int:
    """0 = Monday ... 6 = Sunday (1970-01-01 was a Thursday)."""
    return (z + 3) % 7


def easter(y: int) -> tuple:
    """Gregorian Easter Sunday (anonymous algorithm)."""
    a, b, c = y % 19, y // 100, y % 100
    d, e = b // 4, b % 4
    f = (b + 8) // 25
    g = (b - f + 1) // 3
    h = (19 * a + b - d - g + 15) % 30
    i, k = c // 4, c % 4
    l = (32 + 2 * e + 2 * i - h - k) % 7
    m = (a + 11 * h + 22 * l) // 451
    month = (h + l - 7 * m + 114) // 31
    day = (h + l - 7 * m + 114) % 31 + 1
    return month, day


FIXED_HOLIDAYS = [(1, 1), (1, 6), (4, 25), (5, 1), (6, 2), (8, 15), (11, 1), (12, 8), (12, 25), (12, 26)]


def is_holiday(z: int) -> bool:
    y, m, d = civil(z)
    if (m, d) in FIXED_HOLIDAYS:
        return True
    if (m, d) == (10, 4) and y >= 2026:          # San Francesco, national holiday again from 2026
        return True
    em, ed = easter(y)
    return z == ordinal(y, em, ed) + 1           # Easter Monday


def is_working_day(z: int) -> bool:
    """Monday to Saturday, not a national holiday: the earliest reading of 'giorni lavorativi'."""
    return weekday(z) != 6 and not is_holiday(z)


def add_working_days(z: int, n: int) -> int:
    count = 0
    while count < n:
        z += 1
        if is_working_day(z):
            count += 1
    return z


# ------------------------------------------------------------------ profile and rules

def flags_ok(cond: str, p: dict, today: int) -> bool:
    if cond == "arrived":
        return p.get("arrival") is not None
    if cond == "notArrived":
        return p.get("arrival") is None or p["arrival"] > today
    if cond == "privateHousing":
        return p["housing"] in ("private", "unsure")
    if cond == "hasPermitExpiry":
        return p.get("permitExpiry") is not None
    if cond == "degreeCourse":
        return p["course"] != "other"
    if cond.startswith("done:"):
        return cond[5:] in p["done"]
    if cond.startswith("health="):
        return p["health"] in cond[7:].split("|")
    raise ValueError(f"unknown condition {cond!r}")


def applies(step: dict, p: dict, today: int) -> bool:
    return all(flags_ok(c, p, today) for c in step["conditions"])


def deadline(step: dict, p: dict):
    r = step["deadline"]
    rule = r["rule"]
    if rule == "none":
        return None
    if rule == "arrivalDays":
        return None if p.get("arrival") is None else p["arrival"] + r["days"]
    if rule == "arrivalWorkingDays":
        return None if p.get("arrival") is None else add_working_days(p["arrival"], r["days"])
    if rule == "permitExpiryMinus":
        return None if p.get("permitExpiry") is None else p["permitExpiry"] - r["days"]
    if rule == "permitExpiry":
        return p.get("permitExpiry")
    if rule == "afterDone":
        done = p["done"].get(r["step"])
        return None if done is None else done + r["days"]
    raise ValueError(f"unknown rule {rule!r}")


def status(step: dict, p: dict, today: int) -> str:
    if step["id"] in p["done"]:
        return "done"
    d = deadline(step, p)
    if d is None:
        return "open"
    if d < today:
        return "overdue"
    if d - today <= SOON:
        return "soon"
    return "upcoming"


def plan(content: dict, p: dict, today: int) -> list:
    """The steps that apply, in display order: by phase, then as written."""
    phase_rank = {ph["id"]: k for k, ph in enumerate(content["phases"])}
    steps = [s for s in content["steps"] if applies(s, p, today)]
    order = {s["id"]: k for k, s in enumerate(content["steps"])}
    return sorted(steps, key=lambda s: (phase_rank[s["phase"]], order[s["id"]]))


def next_up(content: dict, p: dict, today: int) -> list:
    """Undone steps with a date, soonest first (overdue ones first of all); ties keep display order."""
    out = [(deadline(s, p), k, s) for k, s in enumerate(plan(content, p, today))
           if s["id"] not in p["done"] and deadline(s, p) is not None]
    return [s["id"] for _, _, s in sorted(out, key=lambda t: (t[0], t[1]))]


def reminders(content: dict, p: dict, today: int) -> list:
    """(step id, day, days before) for every reminder still in the future, soonest first."""
    out = []
    for s in plan(content, p, today):
        d = deadline(s, p)
        if d is None or s["id"] in p["done"]:
            continue
        for before in REMIND_BEFORE:
            if d - before >= today:
                out.append((s["id"], d - before, before))
    return sorted(out, key=lambda t: (t[1], t[0], -t[2]))


def load_content() -> dict:
    return json.loads(CONTENT.read_text())
