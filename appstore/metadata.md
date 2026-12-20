# App Store Connect: what to enter for Pratica 1.0

Copy each field as it is. Character limits are App Store Connect's own.

## App information

| Field | Value |
|---|---|
| Name (max 30) | `Pratica: Students in Italy` |
| Subtitle (max 30) | `Permit, codice fiscale, SSN` |
| Bundle ID | `com.tunasahin.pratica.ios` |
| SKU | `pratica-ios-1` |
| Primary language | English (U.S.) |
| Primary category | Education |
| Secondary category | Reference |
| Content rights | Does not contain, show or access third-party content |
| Age rating | Answer "None" / "No" to every question → 4+ |
| Price | Free (USD 0) |
| Availability | All countries and regions |

## Version 1.0

**Promotional text** (max 170, can be changed without a review)

```
Moving to Italy to study? See every step from visa to renewal, with your own deadlines and the official source behind each one.
```

**Description** (max 4000)

```
Pratica puts the paperwork of studying in Italy in order for non-EU students: what to do, when it's due for you, what to bring and what it costs, with a link to the official page behind every step.

Answer a few questions — when you arrive, where you'll live, your course, your health cover — and Pratica builds your plan:

• Before you leave: Universitaly pre-enrolment, the type D study visa, health cover for your arrival
• Your first 8 working days: the residence permit (permesso di soggiorno) request at the post office, your host's 48-hour declaration, your codice fiscale, enrolment at your university
• Your first months: fingerprints at the Questura, registering your residence, joining the national health service (SSN) or keeping a private policy
• While you study: the work limits of a study permit, and the exams your renewal needs
• Renewal: the renewal kit about two months before expiry, and updating your residence afterwards
• After graduation: the permit to look for work, and switching to a work permit

FOR EVERY STEP
• The deadline worked out from your dates, Italian public holidays included
• A checklist of documents to bring
• Costs with a total (revenue stamp, postal fees, permit fee)
• Where to go
• The official sources it is based on, and the date they were checked
• Your own notes

REMINDERS
A notification a week before, the day before and on the day of each deadline, scheduled by iOS on your iPhone.

PRIVATE BY DESIGN
No account, no ads, no tracking, no analytics. Your answers, progress and notes stay on your iPhone. The app works offline.

IMPORTANT
Pratica is an independent guide. It is not an app of the Italian government, the Polizia di Stato or any university, and it is not legal advice. Rules and fees change, and your Questura, Comune and university may ask for more: always check the linked official sources before you act. Something out of date? Every step has a link to tell us.
```

**Keywords** (max 100, comma separated, no spaces after commas)

```
permesso,soggiorno,residence permit,codice fiscale,questura,visa,student,university,SSN,Italy,study
```

**Support URL**: `https://tunasahin.com/pratica/`
**Marketing URL**: `https://tunasahin.com/pratica/`
**Privacy policy URL**: `https://tunasahin.com/pratica/privacy/`
**Copyright**: `2026 Tuna Şahin`

**Screenshots**: iPhone 6.9" display. Use the PNG files from the `screenshots` branch of this repository (1-plan, 2-permit, 3-residence, 4-onboarding, 5-about). App Store Connect scales them for smaller iPhones.

## App privacy

"Do you or your third-party partners collect data from this app?" → **No, we do not collect data from this app.** The label then reads *Data Not Collected*.

## App Review information

- Sign-in required: **No** (leave the box unticked)
- Contact: Tuna Şahin, contact@tunasahin.com
- Notes:

```
Pratica needs no account and works offline. On first launch, turn on "I know my arrival date" and pick any date, then tap "Show my plan". Open any step for its deadline, documents checklist, costs and official sources. Reminders are local notifications, asked for only when the user turns them on in the "You" tab.

The app is an independent guide for international students and says so on the first screen, in the plan footer and on the About tab: it is not affiliated with the Italian government and does not offer legal advice. Every step links to the official or university page it is based on.
```

## Export compliance

The app uses no encryption beyond what iOS provides; `ITSAppUsesNonExemptEncryption` is already `NO` in the Info.plist, so App Store Connect won't ask.
