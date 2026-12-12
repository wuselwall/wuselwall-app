# 14 — Open Questions

Decisions deliberately deferred. Each has a point by which it must be answered, so that
none of them quietly becomes a blocker. Anything that surfaces during implementation
lands here rather than in the module being built.

## Current decision queue

The [four-milestone roadmap](13-roadmap.md) replaces the old M0/M1/M2 deadlines below.
Those sections preserve the decision record and stable question IDs; they are not a
second schedule. The remaining decisions follow the next work package:

| When | Questions | Next action |
|---|---|---|
| **3 — Family Alpha: qualification** | Q55–Q57 (decided; native checks) | Check Reduce Motion on a real iPad, sound latency on the tablets and the wall header at two metres |
| **3 — Family Alpha: qualification** | Q37; household choices Q11/Q12/Q14 | Verify the available child-device distribution route; record display and backup choices privately in the release evidence ([#135](https://github.com/wuselwall/wuselwall-app/issues/135)) |
| **3 — Family Alpha: learn** | Curated defaults, including Q13 and Q25–Q27 | Review after two weeks of use; preserve household overrides ([#136](https://github.com/wuselwall/wuselwall-app/issues/136)) |
| Q59 | May a machine-learning model run in the app or on the family's server? | The user asked (2026-10-31) how matching could cut the typing; phones run small models now; specs/28 said "no machine learning" | **Decided 2026-10-31 by [ADR-021](adr/ADR-021-local-matching.md):** yes, when it is bundled and silent: no runtime download, no vendor SDK that reports home (the ML Kit finding of Q49), no cloud tier. Rules and one shared dictionary first; a static-embedding table of a few MB in pure Dart when the corpus shows the rules plateau; a `llama.cpp` sidecar on the family's server only later, optional, with its own spec ([29](29-local-matching.md)) |
| **Approved; implementation pending** | Q38/Q47 | [ADR-022](adr/ADR-022-encrypted-push-relay.md): optional encrypted relay, APNs direct for iOS and FCM for Android; shopping first ([#274](https://github.com/wuselwall/wuselwall-app/issues/274)) |
| **Later, with a real case** | Q15–Q17, Q20, Q28, Q43 | Select from [23](23-roadmap-after-alpha.md), without a promised release |

Q48 (no-mail sign-up), Q50 (birthdays), Q51–Q57 and Q58 are decided implementation scope,
not unanswered blockers. Q48 was built 2026-10-26 (milestone 1); Q50–Q57 were built with milestone 2. Q53's recorded
DE/EN-first question-deck exception does not reduce the four-language interface scope.

**Since 2026-10-11, a question whose answer differs between households is a setting.**
What stays open here is only the *curated default*; each household sets its own value in
Einstellungen ([21 — Household settings](21-household-settings.md)). All proposed defaults
are collected for review in [#10](https://github.com/wuselwall/wuselwall-app/issues/10). Facts about the reference household (its
schools, its rota, where its display hangs) are setup data, not product decisions.

## Before M0

| # | Question | Why it matters | Leaning |
|---|---|---|---|
| Q1 | Which domain? | Needed for TLS, feed URLs, the OAuth issuer and the PWA scope. Changing it later invalidates every subscribed ICS feed. | **Decided 2026-08-30: own `.de` domain** (not a free dyndns subdomain), with `home.` and `mcp.` subdomains. Use a wildcard cert (DNS-01) so subdomains don't appear individually in CT logs. Pick the actual domain name next. **Superseded 2026-10-13 ([ADR-017](adr/ADR-017-wuselwall-app-domain.md)): `wuselwall.app`** for the project's website, docs and links site. Since [ADR-018](adr/ADR-018-self-hosted-only.md) each server lives on its operator's own domain. |
| Q2 | SvelteKit or Next.js? | [ADR-003](adr/ADR-003-technology-stack.md) recommends SvelteKit; you may prefer the larger ecosystem | ~~Decided 2026-08-30: SvelteKit.~~ **Superseded 2026-10-11: Flutter clients on self-hosted Supabase** ([ADR-010](adr/ADR-010-flutter-and-self-hosted-supabase.md)). |
| Q3 | GitHub or a self-hosted forge? | Determines the CI and registry path | **Decided 2026-08-30: GitHub.** GHCR is no longer needed — Supabase's images are pulled from upstream and nothing is built into an image ([16](16-setup-plan.md)). |
| Q35 | Is a Mac available — own, borrowed, or a second-hand Mac mini? | Without one, iOS builds exist only in CI: no simulator, no Xcode debugger, iOS-only bugs diagnosed from TestFlight crash reports ([ADR-011](adr/ADR-011-native-distribution-and-ci-cd.md)) | *Added 2026-10-11.* Start without; buy or borrow one if the first iOS-specific bug costs more than an evening. *Resolved 2026-10-11:* a MacBook Pro is available — iOS Simulator, Xcode and local iOS builds ([18](18-testing-strategy.md)) |
| Q36 | Accept the higher running cost? | The Apple Developer Program (€99/year) and an 8 GB server for Supabase put the total at ≈ €18–21/month, against the original ≤ €10 target (NFR-7) | *Added 2026-10-11.* Accept: the €99 is the price of native apps on iOS at all, and a 4 GB server would make Supabase the thing that stalls. NFR-7 is revised as *proposed* until confirmed **Resolved 2026-10-11 by [ADR-013](adr/ADR-013-self-hosted-compose-stack.md):** a server at home instead of a rented one, so the total is ≈ €8–12/month and NFR-7's €10 target roughly holds. |
| Q37 | Can the children's Apple accounts be TestFlight testers? | Child accounts under Family Sharing may not be addable as App Store Connect users or may not be allowed to run TestFlight | *Added 2026-10-11.* Try it with one iPad as soon as the developer account is active (M0.4). If it fails: Ad Hoc builds to the iPads' registered UDIDs, installed from a web page. *Since Q42 the public App Store listing is the route for a family's iPads; the question remains for TestFlight builds only* |

## Before M1.0 (onboarding)

*Added 2026-10-11 with [ADR-014](adr/ADR-014-self-service-onboarding.md).*

| # | Question | Why it matters | Leaning |
|---|---|---|---|
| Q41 | Which SMTP provider sends the sign-in codes? | Email codes do not work without one (Mailpit only catches mail on the home network; hosted Supabase's built-in mail is for testing, not production); the provider sees addresses and codes (NFR-9), and deliverability decides whether people get in at all | **Decided 2026-10-11: Scaleway Transactional Email** (Paris, EU company; 300 mails/month free, then €0.25 per 1,000; transactional only, no "sent with" footer; SMTP and an HTTP API). One project per server with its own credentials, sending from a subdomain with SPF, DKIM and DMARC; other operators bring their own provider. Setup in [10](10-deployment-and-ops.md#4-sign-in-and-mail). Brevo's free plan was the runner-up but stamps its branding on mails; Postmark has the best deliverability but is a US company |
| Q43 | One household per account — what about separated parents, or a grandparent in two families? | `profile.auth_user_id` is unique, so an adult can be in one household. Patchwork families are common, and a child living in two homes is the hardest case | One household per account in v1; the data model does not prevent a later household switcher (a second linked profile per account, the household chosen per session). Revisit when a real family asks, not before |

## Before opening to other households

*The gate in [13](13-roadmap.md#opening-to-other-households).*

| # | Question | Why it matters | Leaning |
|---|---|---|---|
| Q40 | Where does the one project with everyone's households run? | ADR-014 puts all households in one project, and the app has one backend URL | **Decided 2026-10-11 ([ADR-015](adr/ADR-015-saas-and-self-hosted-flavours.md)): two flavours.** *WuselWall Cloud*, a hosted Supabase project in the user's own account (Frankfurt, Pro plan), is the store app's default and holds every self-service household. *Self-hosted* stacks are reached by the same app through "Eigener Server". Whether Cloud is ever charged for is left open **Superseded 2026-10-13 by [ADR-018](adr/ADR-018-self-hosted-only.md): self-hosted only.** No Cloud; the store app has no default server, and every household lives on a server its own operator runs |
| Q42 | How do strangers install the app? | Internal testing reaches only App Store Connect users and listed Play testers | **Decided 2026-10-11: public App Store and Google Play listings** once the developer accounts exist ([ADR-015](adr/ADR-015-saas-and-self-hosted-flavours.md)); TestFlight and the Play internal track stay as pre-release channels |
| Q44 | Captcha on sign-up? | Supabase Auth supports hCaptcha and Turnstile; both are third parties in the sign-up path and awkward in native apps | **Decided 2026-10-11: no captcha.** Rate limits, `code` mode until the gate and the empty-account clean-up carry abuse control |
| Q45 | Which domain do other families see? | Invitation links, universal links, App Links, the passkey relying-party ID and Cloud's custom domain are bound to it; changing it later breaks every passkey and every outstanding link | **Decided 2026-10-13: `wuselwall.app`** ([ADR-017](adr/ADR-017-wuselwall-app-domain.md)). Website, docs and links site on the apex; passkey RP ID `wuselwall.app`. |
| Q46 | *(Withdrawn 2026-10-14: a question about one operator's own server, answered outside the repository.)* | | |
| Q47 | How do self-hosted servers send push notifications to the store app? | Only the project holds the store app's provider credentials; arbitrary family servers cannot send directly. Local reminders and Realtime cannot reliably reach a closed phone. | **Decided 2026-11-15: build an optional project-operated encrypted relay**, [ADR-022](adr/ADR-022-encrypted-push-relay.md). The real case is the shopping-trip request of 2026-11-14 (#242); the owner approved push in [#243](https://github.com/wuselwall/wuselwall-app/issues/243#issuecomment-6894901234). Family server → device authenticated encryption; provider credentials only at the relay, no persistent device registry, message queue or household records there. Routing tokens, network addresses, timing and size remain exposed metadata, disclosed before activation. This is the sole transport exception to ADR-018, not household hosting. **Approved, not built:** [#274](https://github.com/wuselwall/wuselwall-app/issues/274) owns shopping delivery and physical closed-phone evidence. Existing local reminders, Realtime and Today remain; task/reward pushes follow separately. |
| Q48 | How does sign-up work on a server without SMTP? | E1→E2 (code first, password after) needs mail ([20](20-onboarding.md#with-email)). A family's NAS often has no mail set up | *Added 2026-10-13.* Sign-up with email and password and an unconfirmed address (`mailer_autoconfirm`), offered only when the discovery document says there is no mail. Founder codes and invitations keep strangers out. A forgotten password is reset by a guardian on a personal device (a new one-time code shown on screen), not by mail. **Decided 2026-10-16, to build in [16, step 10.4](16-setup-plan.md#step-10--journey-gaps-before-launch-m15):** the kit is built and installs with autoconfirm off, so without SMTP nobody can sign up today. Autoconfirm only without SMTP, `sign_in.email_code` in the discovery document, and no automatic invitation match by email on such servers, because an autoconfirmed address proves nothing **Built 2026-10-26 (issue #126):** the installers autoconfirm only without mail, `server-info` publishes `sign_in.email_code`, invitations match proven addresses only (`app.proven_email`), guardian reset codes (`api.password_reset_create`/`_redeem`) and `wuselwall password`; one deviation: the reset is a rate-limited SQL function, not an Edge Function, as pairing already sets Auth passwords from SQL |
| Q49 | What replaces ML Kit in the Android QR scanner? | `mobile_scanner` uses Google's ML Kit on Android, which reports device, app and performance data with an installation ID to Google (NFR-9, [11](11-security-and-privacy.md)). iOS uses Apple's Vision and is fine | **Built 2026-10-14:** the `camera` plugin (BSD-3-Clause; on Android CameraX, Apache-2.0) plus `zxing2` (BSD-3-Clause, a Dart port of ZXing), both decoding on the device with no telemetry. `mobile_scanner` and ML Kit are gone from the app, and the privacy policy no longer names ML Kit. The native build is verified by CI only |

*Built 2026-10-14 (local notifications first):* the app now schedules the reminders it can compute itself, with no server and no third party: the morning summary and event reminders (`notify.morning_summary`, `notify.event_reminder`) for the acting member on a personal device, planned seven days ahead from the calendar and open chores the app already loads, and replaced on every change. Android and iOS only, through `flutter_local_notifications` with `timezone` and `flutter_timezone`; nothing is sent anywhere. Nothing is scheduled until the OS permission is granted, which the app asks for only after a tap on *Erinnerungen einschalten*. Pushes that need a server event (`notify.task_verified`, `notify.redemption_request`) are not built: guardians see pending approvals as a notice on Today instead ([16, step 10.5](16-setup-plan.md#step-10--journey-gaps-before-launch-m15)). **2026-11-15:** the shopping request met the real-use condition; the relay is approved in ADR-022, with implementation pending in #274. This does not change the shipped local-only behaviour.

## Before M1.2 (tasks)

| # | Question | Why it matters | Leaning |
|---|---|---|---|
| Q39 | Which design direction — A Küchentisch, B Pausenhof or C Fjord? | Sets the theme tokens before the first real screens (M1.2) are built; changing later is cheap in code but means re-reviewing every screen **Decided 2026-10-11: A "Küchentisch"**, in every register ([17](17-design-system.md)). B's outlines for the kid register remain the fallback if the children find it too plain |
| Q4 | What is a point actually worth? | The exchange rate sets the entire economy's feel. Too generous and rewards are meaningless; too stingy and the children disengage in week two. | *Since 2026-10-11 a setting* (`tasks.points.*`); open is the default. Proposed: duty 1 (0–3), bonus 5, starter rewards 5 / 15 / 50. Expect to recalibrate once. → [#6](https://github.com/wuselwall/wuselwall-app/issues/6) |
| Q5 | Which chores are duties and which are bonuses? | The intrinsic-motivation argument in [06](06-module-tasks.md) hinges on this line | *Since 2026-10-11:* the default kind is `duty` (a setting), and the starter chores carry a proposed kind each. Each household sorts its own chores with the children present — participation in the rules is most of the buy-in. → [#7](https://github.com/wuselwall/wuselwall-app/issues/7) |
| Q6 | Do points convert to pocket money? | Changes the psychology significantly and is very hard to walk back | Not in v1, as a design rule rather than a setting; no money items in the starter rewards. → [#8](https://github.com/wuselwall/wuselwall-app/issues/8) |
| Q7 | How many joker days per month? | Anti-frustration tuning for younger children | *Since 2026-10-11 a setting* (`tasks.jokers_per_month`, overridable per member). Proposed: 1 per streak per calendar month, used automatically. → [#9](https://github.com/wuselwall/wuselwall-app/issues/9) |

## Before M1.3 (calendar, presence and Stundenplan)

| # | Question | Why it matters | Leaning |
|---|---|---|---|
| Q8 | Do the children get calendar write access? | Affects the kid register and the permission matrix | **Decided 2026-10-11: yes, for events they attend themselves**; deleting another member's event stays a guardian action. A household setting (`calendar.members_edit_own_events`), default on |
| Q9 | Should chore due dates appear in the ICS feed? | An Outlook calendar full of "empty the dishwasher" is unhelpful at work | **Decided 2026-10-11: no by default**; a per-token filter option, off for every new token |
| Q10 | Which external calendars should the M2 import handle first? | Determines how much the import feature actually needs to handle | Sports club and bin collection (plain ICS URLs). Ferien come from the regional feed ([15](15-module-school-timetable.md#holidays)); the timetable itself is not an import |

*Q18–Q24 were added 2026-08-30 with the A5 requirement. Most are answerable in one
conversation with the family — and that conversation is worth having before the grid
editor is built, not after.*

| Q18 | Which regions does the product support, and how is a school's region chosen? | The Ferien import is per region, and bell times differ per school | *Answered 2026-10-14:* regions are subdivisions of the public OpenHolidays dataset (openholidaysapi.org, ODbL 1.0): Germany, Austria, Switzerland (Kanton, Bezirk, Gemeinde) and Liechtenstein, to any depth the data has. `household.region` is asked with the first school and proposed for every further one; each school has its own `region_code`. Public holidays (Feiertage) apply automatically from the region; school holidays (Ferien) are imported with a preview and stay editable, because Swiss school holidays differ by Gemeinde and the import never guesses one. The server fetches the data, weekly and on demand; the apps never contact OpenHolidays ([15](15-module-school-timetable.md#holidays)). The reference household is in Berlin (one child in Klasse 5, one in the Schulanfangsphase) — that is setup data |
| Q19 | Do schools use A/B weeks (Doppelwochen)? | If not, a whole layer of UI never has to be drawn | *Resolved 2026-10-11 by generalisation:* A/B weeks stay in v1 and are switched on per timetable; a new timetable is `weekly`, so households without them never see the concept |
| Q20 | Does either school publish a timetable or substitution feed (WebUntis, IServ, Schulmanager)? | Decides whether manual entry is a stopgap or the permanent answer | Assume manual for v1 either way — an import is an M3 addition, not a v1 dependency |
| Q21 | How does a shift rota typically arrive — paper, PDF, an employer app? And how far ahead? | Decides whether the `rdates` month grid is sufficient or whether it needs a bulk-paste path | Month grid first (the reference household's rota arrives monthly). Revisit only if entering a month takes more than a minute |
| Q22 | Is Hort/Betreuung a timetable row or a presence entry? | Affects both the grid editor and the "isst mit" defaulting | **Decided 2026-10-11: a timetable row with `kind='care'`** — it is part of the child's school day and the parent reads it there |
| Q23 | Who maintains the Stundenplan, and may the children enter an Entfall? | Guardian-only is simpler; a nine-year-old reporting "Mathe fällt aus" is also genuinely useful | **Decided 2026-10-11: guardian-only in v1.** Kept as a household setting (`school.members_report_changes`, default off) so it can be opened per household later |
| Q24 | Does the timetable go into the ICS feed at all, and collapsed or per lesson? | An Outlook calendar with sixty lessons a week is an unsubscribed calendar | **Decided 2026-10-11: off for every new token**; the collapsed school-day block is one checkbox per token, per-lesson available but never default |

## Before M1.6 (launch)

| # | Question | Why it matters | Leaning |
|---|---|---|---|
| Q11 | Which wall-display hardware does the product recommend? | Constrains the kiosk register and needs lead time to order | Cheap Android tablet (≥ 1280×800, landscape) running the native app in kiosk mode; Fully Kiosk with the web build only as a fallback — see [09](09-clients-and-ux.md#the-wall-display). *Revised 2026-10-11* |
| Q12 | Where does the display go? | Needs power and a viewing angle from where people stand | *Not a product decision (2026-10-11):* guidance for every household in the user documentation — kitchen, adult eye level, children's columns reachable |
| Q13 | Which notifications are on by default? | Over-notifying in week one trains the family to ignore the app permanently | *A member setting since 2026-10-11.* Proposed: morning summary at 07:00 only; everything else opt-in — see [#10](https://github.com/wuselwall/wuselwall-app/issues/10) |
| Q14 | Backup target: Backblaze B2 or Hetzner Storage Box? | Cost versus keeping everything in Germany | B2 is cheaper; the Storage Box keeps data in-country. Both encrypted client-side, so either is defensible. *Since ADR-013:* the dumps land on the server first; the off-site copy via restic goes to any S3-compatible store the operator picks (docs/server/extras). |
| Q38 | Push: FCM for both platforms, or FCM for Android and APNs directly for iOS? | FCM for both simplifies integration but adds Google to iOS delivery. APNs direct costs a second sender and native client integration. | **Decided 2026-11-15: APNs directly for iOS, FCM for Android**, [ADR-022](adr/ADR-022-encrypted-push-relay.md). Both are sent by the project relay, never with provider credentials on family servers. Authenticated encrypted content; iOS alert service extension for local decryption, Android FCM data messages decrypted/displayed locally. No Firebase push SDK on iOS, no Analytics/Crashlytics. The local-only deferral of 2026-10-15 ends; implementation and native delivery evidence remain open in #274. |
| Q28 | Should `busy_until` ("Termine bis 17:00") be typed in daily, or is that the moment a private work-calendar subscription earns its place? | Typing it every morning is exactly the kind of chore that lapses in week three | Hand-entered in v1; if it lapses, subscribe to the work calendar read-only in M3 and take **only** the end of the last meeting from it |
| Q25 | What counts as a "key appointment" that reaches the kitchen display? | The week board is only trusted if it is complete, and only readable if it is not | Explicit flag; its default is a household setting (`calendar.key_default`), first on for whole-family events and off for personal ones; on for every new event since 2026-12-03 (issue #381, the owner's decision) |
| Q26 | When should the week board roll over to the coming week? | Sunday-evening planning wants next week; Saturday morning still wants today | A household setting (`board.rollover`), proposed default Saturday 12:00. Watch what actually gets asked at the display |
| Q27 | Are the children's names on the wall display, or initials and colours? | The display is visible to anyone in the kitchen, including visitors | A household setting (`board.member_label`), proposed default: names. Initials are harder to read at two metres |
| Q51 | Should Wusel read its lines aloud for early readers? | A seven-year-old reads slowly, and Wusel's line is the friendliest text on the kid home. The platform voices are on-device on iOS; on Android the engine may be a vendor's that can reach the network (P2) | **Decided 2026-10-24: no.** Lines stay short and the pose carries the mood ([25](25-wusel.md#accessibility)) |
| Q52 | Which occasions decorate the wall by default? | Advent and Ostern are religious in origin and cultural in practice; a family that does not keep them should not have to switch them off, and one that does should not have to find them | **Decided 2026-10-24:** one switch per occasion under *Erweitert*, defaults by the country of `household.region`. Easter is computed each year, Western (Gregorian) and Orthodox (Julian) separately, and the region's own public Easter decides which is on. Occasions on other calendars (Eid, Hanukkah, Diwali, Nouruz) come when a family asks ([26](26-colour-and-ambience.md#defaults-per-country)) |
| Q53 | Who writes and reviews the FR and ES table questions and Wusel lines? | ~150 questions and ~60 lines per language, written in the language rather than translated; tone matters when the reader is seven (P9) | **Decided 2026-10-24:** DE and EN ship about 150 questions; FR and ES ship 50 each, chosen from researched 150-question drafts without a native review, so the Tischfrage appears in all four languages. *2026-11-04: doubled for ages 4 to 16 (about 300 and 100), the new FR and ES questions also without a native review.* Wusel's lines and every other string stay complete in all four ([27](27-family-rituals.md#tischfrage)) |
| Q54 | Is the wall tablet's panel OLED? | An always-on board with a static header burns in on OLED; LCD only needs the night theme | **Decided 2026-10-24:** it may be OLED, and the OS's burn-in protection covers system UI, not a static full-screen app. So `device.pixel_shift`, an on-device setting under *Erweitert*, on by default for the kiosk register ([26](26-colour-and-ambience.md#protecting-the-wall)) |
| Q55 | Does iOS Reduce Motion reach Flutter's `disableAnimations`? | Every celebration and Wusel's motion depend on one motion check; a forum report says it did not on Flutter 3.27, and a framework change proposes a separate flag | **Decided 2026-10-24: no.** Flutter 3.47's documentation says iOS Reduce Motion is exposed as `AccessibilityFeatures.reduceMotion` and does not set `disableAnimations`; `motionAllowed` reads both ([26](26-colour-and-ambience.md#motion)) |
| Q56 | Where do the four sounds come from? | Bundled assets need a clear licence in `NOTICE`; a sound from a commercial library cannot ship in an open repository | **Decided 2026-10-24:** synthesised for the project from sine tones by `scripts/sound-effects.mjs`; no third-party sound ([26](26-colour-and-ambience.md#sound-and-haptics)) |
| Q57 | How do Vorfreude, the Tischfrage and the Wochenrückblick tile share the board header? | All three want the header, and the board's week must stay readable from two metres (P6) | **Decided 2026-10-24:** the header's middle shows the Tischfrage during its meal window instead of the next-up line; Vorfreude (as many as fit) and the Rückblick tile live in the footer ([27](27-family-rituals.md#vorfreude)) |
| Q58 | Should Wusel leave its box and move over the whole screen? | Children asked for Wusel, and motion computed each frame is what Flutter does well. But spec 25 said Wusel never covers content and never initiates, and the trial had not yet judged the Wusel in its box | **Decided 2026-10-26 by the user:** yes, specified and built in one branch before the trial. In the kid register and on the wall only. Wusel acts only after a moment, then has a 30 s afterglow; it does not wander on its own. In the kid register it joins the chores and carries the points, the eyes follow the finger, it can be tickled, and it reacts to tilting (native only). On the wall it leaves its corner only for a member's last chore and otherwise stays there for the tickles. No picking up and throwing ([25](25-wusel.md#wusel-on-the-move)) |
| Q60 | How does a family send an appointment to another family without WuselWall becoming a messenger? | The user asked (2026-11-11): a Spieleabend with a family that uses WuselWall on its own server, or Outlook. Anything between households is out of scope ([01](01-vision-and-scope.md#explicitly-out-of-scope)), chat is P8, and a server that stores other people's addresses or carries messages takes on duties a family tool should not have | **Decided 2026-11-11:** one event as an `.ics` file, built on the device and handed to the share sheet; the family's own messenger carries it. No server part, no stored contacts, no replies, no link that follows changes ([05](05-module-calendar.md#sharing-one-event), FR-1.20). Opening such a file in WuselWall followed 2026-11-12 (FR-1.21, [05](05-module-calendar.md#receiving-one)): a copy in the family's own calendar after a guardian's preview, recognised by the file's UID when it comes again |

## Answered by the mockups

| # | Question | Answer |
|---|---|---|
| Q29 | Tiles with pictures, or a text list, for capture? | **Decided 2026-09-02: tiles**, with a self-hosted icon set. See [07](07-module-meals-shopping.md#settled-on-2026-09-02) |
| Q30 | May the children add shopping items? | **Decided 2026-09-02: yes**, same screen as everyone else, with the adder's colour on each row. Since 2026-11-04 the kid register's tab for it is a guardian's switch, off for a new family (`household.kid_shopping`). Since 2026-11-28 the switch covers every place a child meets the list: the simple view, the tablet for everyone and the wall while nobody or a child is chosen ([09](09-clients-and-ux.md#screens-by-register)) |
| Q31 | One shopping list or several? | **Decided 2026-09-02: several**, with Supermarkt as the default and the only one on the wall |
| Q32 | How is quantity captured without a numeric field? | **Decided 2026-09-02:** tap counts up; long press opens one free-text field ("Bio", "500 g", "Dose") |
| Q33 | Should the kiosk be able to add to the shopping list? | **Decided 2026-09-02: yes**, tiles only, no search field, default list only (FR-8.12). Since 2026-11-28, where `household.kid_shopping` is off, only once an adult has tapped their name |
| Q34 | Merge "wer ist wo" and "Termine" on the week board? | **Decided 2026-09-02: no** — see the rejected layouts in [09](09-clients-and-ux.md#considered-and-rejected-merging-the-zones) |

## Later questions (former M2)

**2026-10-24:** Q15–Q17 are parked with
[MCP and AI assistants](deferred/mcp-and-ai-assistants.md). Their original leanings below
are retained research, with no active milestone or instruction to verify/build now.

| # | Question | Why it matters | Leaning |
|---|---|---|---|
| Q15 | Does self-hosted Supabase Auth's OAuth 2.1 server cover MCP's requirements as of the 2026-07-28 spec? *(was: Better Auth's OIDC provider; revised 2026-10-11)* | Determines whether OAuth is configuration or a build | Verify early; if not, `family:read` over a static bearer token is an acceptable interim. *Checked 2026-10-16:* the OAuth 2.1 server is in public beta and available self-hosted (authorization code with PKCE, dynamic client registration), but each server must bring its own login and consent screens, and MCP 2026-07-28 prefers Client ID Metadata Documents over dynamic registration. **Phase 2 shipped with the interim** (per-person `wwa_` assistant keys, [12](12-mcp-and-assistants.md#part-2--the-mcp-server)); OAuth is a build, scheduled with the write scopes |
| Q16 | Which assistant gets write access first, and to what? | Sets the blast radius of a misunderstanding | Shopping only. It is the most useful and the least destructive. |
| Q17 | Should assistant-created items look different in the UI? | Trust and reviewability | Yes — a small marker, and a filter in the audit view |
| Q50 | Birthdays: a field on the profile, or a yearly event? | The most-asked family date, and the data model ([04](04-data-model.md#identity)) lists `profile.birthday`, but no migration has added it. A field gives "Paul wird 8" on the board's day header and an age for task defaults; a yearly event works today, but has to be entered per person and knows no age | *Added 2026-10-16.* Lean: the field, projected like public holidays (a read-only occurrence, never an event row), written on the member page of [16, step 10.1](16-setup-plan.md#step-10--journey-gaps-before-launch-m15). Grandparents and friends stay yearly events. ~~Decide after the first weeks of use (M2)~~ **Decided 2026-10-24 by [ADR-020](adr/ADR-020-a-lighter-day.md):** the field, built before M1.6 in [16, step 11.6](16-setup-plan.md#step-11--a-lighter-day-m15), because Vorfreude counts down to birthdays |

## Deferred indefinitely

Recorded so they are not re-litigated every time they occur to someone.

- ~~**Multi-household support.** No. See [01](01-vision-and-scope.md).~~ **Reversed
  2026-10-11 by [ADR-014](adr/ADR-014-self-service-onboarding.md)**: self-service
  households. Still deferred: anything *between* households (Q43).
- **A sibling leaderboard.** No. See [06](06-module-tasks.md).
- **Two-way Outlook/Google sync.** No. See [ADR-001](adr/ADR-001-calendar-backbone.md).
- **Per-item privacy between family members.** No, unless a concrete need appears.
- ~~**A public App Store or Play Store listing.** No — internal distribution only
  ([ADR-011](adr/ADR-011-native-distribution-and-ci-cd.md)).~~ **Reversed 2026-10-11 by
  [Q42](#before-opening-to-other-households):** public listings, with TestFlight and the Play
  testing tracks as pre-release channels.

## How to use this file

When something comes up mid-build that is not required by the module in front of you,
write it here with the milestone by which it must be decided, and carry on. That is the
mechanism that keeps [13 — Roadmap](13-roadmap.md)'s cut lines from eroding — and cut
lines eroding, not technical difficulty, is what usually ends projects like this one.
