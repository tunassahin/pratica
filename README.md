# Pratica — Italian paperwork for international students

![tests](https://github.com/tunassahin/pratica/actions/workflows/tests.yml/badge.svg)

An iPhone app that puts the paperwork of studying in Italy in order for non-EU students: what to do, when it's due for *you*, what to bring and what it costs, with a link to the official page behind every step. No account, no tracking; everything stays on the phone.

<p>
<img src="https://raw.githubusercontent.com/tunassahin/pratica/screenshots/1-plan.png" width="230" alt="The plan, with the next deadline on top">
<img src="https://raw.githubusercontent.com/tunassahin/pratica/screenshots/2-permit.png" width="230" alt="The residence permit step: deadline, how it works, documents and costs">
<img src="https://raw.githubusercontent.com/tunassahin/pratica/screenshots/4-onboarding.png" width="230" alt="The questions that build the plan">
</p>

## What's in it

**The guide** ([`Pratica/Resources/content.json`](Pratica/Resources/content.json)): 16 steps in 6 phases, from Universitaly pre-enrolment and the study visa to the residence permit, codice fiscale, residence, health care, the exams a renewal needs, renewal, and the permits after graduation. Every step lists how it works, the documents to bring, the costs, where to go, and the official or university pages it is based on, with the date they were checked (20 December 2026).

**The deadline engine** ([`Pratica/Model/Engine.swift`](Pratica/Model/Engine.swift)): which steps apply (arrived or not, private flat or student residence, SSN or private cover, permit card or not, degree course or not) and when each is due:

| Rule | Example |
|---|---|
| working days after arrival | permit request: 8 working days, counted Monday to Saturday without national holidays (Easter Monday and, from 2026, 4 October included). This is the earliest reading of *giorni lavorativi*, so the app never shows a later date than the strictest one. |
| days after arrival | host's declaration: 48 hours; residence: 20 days |
| days before permit expiry | renewal: 60 days before |
| days after another step | updating residence: 60 days after the renewal |

Dates are whole days stored as days since 1970-01-01 and computed with integer arithmetic only, so a deadline never moves with the time zone.

**The app** (SwiftUI, iOS 17+): onboarding questions, the plan with the next deadline on top, a page per step with a document checklist, cost total, sources and notes, the profile, and local reminders a week before, the day before and on the day. Data is one JSON file in the app's sandbox with complete file protection.

## Verification

- [`tools/engine.py`](tools/engine.py) is a reference implementation of the same rules in Python, tested with pytest (13 tests): calendar arithmetic against Python's `datetime` over 300 years, Easter dates, the 2026 holiday change, a deadline across Christmas and New Year, every condition and rule, and a well-formed check of the content (unique ids, valid phases and rules, an https source on every step).
- [`tools/make_fixtures.py`](tools/make_fixtures.py) runs 400 random students through the Python engine and writes [`PraticaTests/fixtures.json`](PraticaTests/fixtures.json). The Swift tests reproduce every plan, deadline, status, "next up" order and reminder in it, so the two implementations can't drift apart.
- The Swift tests also check the day arithmetic against Foundation's calendar, the permit costs (16 + 30 + 70.46 = €116.46), saving and reloading the store, and erasing it.
- CI runs the Python tests on Ubuntu and `xcodebuild test` on an iPhone simulator on macOS for every push.

## Screenshots

[`scripts/screenshots.sh`](scripts/screenshots.sh) builds the app for the largest iPhone simulator, opens each screen with a demo student (`PRATICA_DEMO=1`, `PRATICA_SCREEN=…`) and saves App Store screenshots (1320 × 2868). The [screenshots workflow](.github/workflows/screenshots.yml) publishes them to the `screenshots` branch.

## Building

Open `Pratica.xcodeproj` in Xcode 16 or later, choose your team under *Signing & Capabilities*, and run. `python tools/make_fixtures.py` regenerates the test fixtures after a change to the content or the rules; `python tools/make_icon.py` redraws the icon. App Store Connect fields are in [`appstore/metadata.md`](appstore/metadata.md).

## Limits

- General, national information. Questure, Comuni and universities add their own requirements and booking systems; the app points to the official sources instead of copying local details that change.
- Degree students only in this version: exchange students, family members and EU citizens follow different rules.
- Regional scholarships (DSU) and ISEE are not covered yet.

## Disclaimer

Pratica is an independent guide, not an app of the Italian government, the Polizia di Stato or any university, and not legal advice. Check the linked official sources before you act.

## License

MIT
