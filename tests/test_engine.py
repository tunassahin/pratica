import datetime as dt
import json
import pathlib
import sys

import pytest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import engine as E  # noqa: E402
import make_fixtures  # noqa: E402

CONDITIONS = {"arrived", "notArrived", "privateHousing", "hasPermitExpiry", "degreeCourse"}
RULES = {"none", "arrivalDays", "arrivalWorkingDays", "permitExpiryMinus", "permitExpiry", "afterDone"}


def d(s):
    return E.parse(s)


def profile(**kw):
    p = {"arrival": None, "permitExpiry": None, "done": {}, "housing": "private", "health": "undecided",
         "course": "master"}
    p.update(kw)
    return p


# ------------------------------------------------------------------ days

def test_ordinal_matches_datetime_both_ways():
    base = dt.date(1970, 1, 1)
    for k in range(-800, 120000, 7):
        day = base + dt.timedelta(days=k)
        assert E.ordinal(day.year, day.month, day.day) == k
        assert E.civil(k) == (day.year, day.month, day.day)
        assert E.weekday(k) == day.weekday()


def test_easter():
    known = {2024: (3, 31), 2025: (4, 20), 2026: (4, 5), 2027: (3, 28), 2028: (4, 16), 2038: (4, 25)}
    for y, md in known.items():
        assert E.easter(y) == md


def test_holidays():
    assert E.is_holiday(d("2026-04-06"))              # Easter Monday 2026
    assert E.is_holiday(d("2027-10-04"))              # San Francesco, a Monday in 2027
    assert not E.is_holiday(d("2025-10-04"))          # not yet a holiday in 2025
    assert not E.is_holiday(d("2026-11-04"))          # 4 November is a commemoration, not a day off
    assert not E.is_working_day(d("2026-12-27"))      # Sunday
    assert E.is_working_day(d("2027-01-02"))          # Saturday counts


def test_eight_working_days_over_christmas():
    # Wed 23 Dec 2026: 24, 28, 29, 30, 31 Dec, Sat 2, Mon 4, Tue 5 Jan (25-26 Dec, 1 Jan, Sundays skipped)
    assert E.iso(E.add_working_days(d("2026-12-23"), 8)) == "2027-01-05"
    # an ordinary stretch: Mon 1 Feb 2027 -> 2-6 Feb, 8-10 Feb (only Sunday 7 skipped) -> Wed 10 Feb
    assert E.iso(E.add_working_days(d("2027-02-01"), 8)) == "2027-02-10"


# ------------------------------------------------------------------ content

def test_content_is_well_formed():
    c = E.load_content()
    phases = [p["id"] for p in c["phases"]]
    ids = [s["id"] for s in c["steps"]]
    assert len(set(ids)) == len(ids) and len(set(phases)) == len(phases)
    for s in c["steps"]:
        assert s["phase"] in phases
        assert s["title"] and s["summary"] and isinstance(s["how"], list)
        assert s["sources"], f"{s['id']} has no source"
        for src in s["sources"]:
            assert src["url"].startswith("https://") and src["title"]
        for cond in s["conditions"]:
            assert cond in CONDITIONS or cond.startswith(("done:", "health=")), cond
            if cond.startswith("done:"):
                assert cond[5:] in ids
        r = s["deadline"]
        assert r["rule"] in RULES
        if r["rule"] in ("arrivalDays", "arrivalWorkingDays", "permitExpiryMinus", "afterDone"):
            assert isinstance(r["days"], int) and r["days"] > 0
        if r["rule"] == "afterDone":
            assert r["step"] in ids
        for cost in s["costs"]:
            assert cost["amount"] > 0 and cost["label"]
    assert c["checked"] == c["version"].replace(".", "-")


def test_every_phase_has_steps():
    c = E.load_content()
    used = {s["phase"] for s in c["steps"]}
    assert used == {p["id"] for p in c["phases"]}


# ------------------------------------------------------------------ rules

def test_planning_before_arrival_shows_only_preparation():
    c = E.load_content()
    ids = [s["id"] for s in E.plan(c, profile(), d("2027-03-01"))]
    assert ids[:3] == ["universitaly", "visa", "insurance"]
    assert "permit-request" not in ids and "renew" not in ids
    assert "work-rules" in ids                 # unconditional information


def test_arrival_deadlines():
    c = E.load_content()
    p = profile(arrival=d("2027-09-15"))       # a Wednesday
    by = {s["id"]: E.deadline(s, p) for s in E.plan(c, p, d("2027-09-01"))}
    assert E.iso(by["hospitality"]) == "2027-09-17"
    assert E.iso(by["permit-request"]) == "2027-09-24"      # 16-18, 20-24: no holidays in between
    assert E.iso(by["residence"]) == "2027-10-05"
    assert by["codice-fiscale"] is None
    # an arrival date still in the future keeps the preparation steps; on the day they go
    assert "visa" in by
    assert "visa" not in [s["id"] for s in E.plan(c, p, d("2027-09-15"))]


def test_housing_and_health_conditions():
    c = E.load_content()
    for housing, shown in (("private", True), ("unsure", True), ("residence", False), ("hotel", False)):
        ids = [s["id"] for s in E.plan(c, profile(arrival=d("2027-01-10"), housing=housing), d("2027-01-11"))]
        assert ("hospitality" in ids) == shown
    ids = [s["id"] for s in E.plan(c, profile(arrival=d("2027-01-10"), health="private"), d("2027-01-11"))]
    assert "health" not in ids


def test_renewal_chain():
    c = E.load_content()
    p = profile(arrival=d("2026-10-01"), permitExpiry=d("2027-10-01"))
    by = {s["id"]: s for s in E.plan(c, p, d("2027-06-01"))}
    assert E.iso(E.deadline(by["renew"], p)) == "2027-08-02"
    assert "residence-update" not in by                     # needs residence and renewal done
    p["done"] = {"residence": d("2026-10-20"), "renew": d("2027-07-20")}
    by = {s["id"]: s for s in E.plan(c, p, d("2027-07-21"))}
    assert E.iso(E.deadline(by["residence-update"], p)) == "2027-09-18"
    assert E.status(by["renew"], p, d("2027-07-21")) == "done"


def test_statuses_and_next_up():
    c = E.load_content()
    p = profile(arrival=d("2027-09-15"))
    today = d("2027-09-23")
    st = {s["id"]: E.status(s, p, today) for s in E.plan(c, p, today)}
    assert st["hospitality"] == "overdue" and st["permit-request"] == "soon"
    assert E.next_up(c, p, today)[:3] == ["hospitality", "permit-request", "residence"]
    p["done"]["hospitality"] = d("2027-09-16")
    assert E.next_up(c, p, today)[0] == "permit-request"


def test_reminders():
    c = E.load_content()
    p = profile(arrival=d("2027-09-15"))
    r = E.reminders(c, p, d("2027-09-16"))
    assert ("permit-request", d("2027-09-17"), 7) in r
    assert ("hospitality", d("2027-09-16"), 1) in r and ("hospitality", d("2027-09-17"), 0) in r
    assert all(day >= d("2027-09-16") for _, day, _ in r)
    assert r == sorted(r, key=lambda t: (t[1], t[0], -t[2]))


def test_fixtures_are_current():
    path = ROOT / "PraticaTests" / "fixtures.json"
    stored = json.loads(path.read_text())["cases"]
    assert stored == make_fixtures.cases(), "run python tools/make_fixtures.py"
    kinds = {v for case in stored for v in case["status"].values()}
    assert kinds == {"done", "open", "overdue", "soon", "upcoming"}
