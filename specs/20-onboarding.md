# 20 — Onboarding

*Added 2026-10-11.* Implements FR-5.6, FR-5.8 and FR-5.10 – FR-5.18, measured by NFR-17.
Decision context: [ADR-014](adr/ADR-014-self-service-onboarding.md). The identity model
underneath (device sessions, tap-to-switch, the guardian PIN) is unchanged and lives in
[08](08-users-auth-permissions.md); this document is about how people and devices get
*into* it.

> **2026-10-17: no Sign in with Apple or Google.** Adults sign in with a code by email or a
> password, and passkeys only exist in builds that name their own server. This document describes the app
> without the two providers; [ADR-014](adr/ADR-014-self-service-onboarding.md) records the change.

Onboarding is where a family app is won or lost. A household decides in the first ten
minutes whether this is "the new thing we use" or "the thing Papa installed", and the
second adult decides it in the first sixty seconds. Everything below is ordered by that.

## Six rules

1. **One door for adults.** Signing up and signing in are the same screen and the same
   flow. Nobody has to know whether they already have an account.
2. **Ask only what cannot be inferred or deferred.**
   *Inferred:* timezone and language (from the device), their colour (the next free one in
   the palette), the device's name ("Thomas’ iPhone"). *Deferred:* the guardian PIN (until the first shared device exists), avatars,
   presence baselines, a second factor, a passkey, push permission.
3. **Nobody types on a shared device.** Not a password, not a code, not a name. The wall
   display and the children's iPads are set up from a parent's phone.
4. **Every path ends inside the household**, never on an empty screen: a new household
   lands on Today with a few examples and the getting-started card.
5. **No dead ends.** Lost the invitation link? Use the code. No camera? Type the code on
   the phone. Forgot the password? The email code is the reset. A code expired while
   you were looking at it? It renews itself.
6. **No tours, carousels or coach marks.** One getting-started card and empty states
   that each name one action. A tour explains an app; a good first screen does not need
   one.

## Who arrives, on what

| | Journey | Who | Device | Target (NFR-17) |
|---|---|---|---|---|
| J1 | **Start a family** | The first adult | Their own phone or laptop | ≤ 4 screens after sign-in (3 until 2026-11-30: the fourth is [the choice of functions](#choosing-the-functions)), ≤ 90 s from the email code, no typing beyond names |
| J2 | **Join a family** | An invited adult (the other parent, a grandparent, an au pair) | Their own phone | ≤ 2 screens after sign-in, ≤ 60 s from tapping the link |
| J3 | **Connect a shared device** | A guardian, holding their phone | Wall display, children's iPad, a family tablet | Zero typing on the shared device, ≤ 30 s of the guardian's time |
| J4 | **Come back** | Any adult with an account | A new or reset phone, the laptop | Sign-in, then straight to Today |
| J5 | **A child's own phone** | A guardian, for a child | The child's phone | As J3; the phone is bound to that child |
| J6 | **Leave** | Any adult | Their phone | Account or household deleted from inside the app |

Children never have accounts, email addresses or passwords. They exist as profiles that
guardians create, and they act through shared devices (or their own paired phone).

## The front door

What every device shows before it belongs to a household:

```
┌──────────────────────────────────────┐
│              (mascot)                │
│             WuselWall                │
│   Der Familienplan für die Küchenwand│
│                                      │
│  ┌────────────────────────────────┐  │
│  │ ✉ Anmelden oder Konto erstellen│  │
│  └────────────────────────────────┘  │
│                                      │
│  ───────────────── oder ──────────── │
│  Familien-Tablet oder Wanddisplay    │
│  verbinden →                         │
│                                      │
│  Ich habe einen Einladungscode       │
│  Datenschutz · Server ändern         │
└──────────────────────────────────────┘
```

- The email button serves sign-up and sign-in alike, and since 2026-11-04 says so: "Mit
  E-Mail fortfahren" left people unsure whether they needed an account first.
- **A server without a family** (its discovery document says `claimed: false`, and
  `household_creation` is not `open`) shows a card
  above the buttons, "Dieser Server hat noch keine Familie", with **Ich habe den
  Einrichtungsschlüssel**, which opens S1 ([Claiming the server](#claiming-the-server),
  2026-10-30). A setup link skips the front door and opens S1 directly. The email button
  then says only "Anmelden", because no new account can start there.
- *Revised 2026-10-26:* the email button is the one filled button. Below "oder" the other ways
  in are equal rows with an icon and a chevron: connecting a shared device, the invitation code,
  and on the web "Auf dem Handy weitermachen", which opens in place. Datenschutz and Server
  ändern stay quiet links.
- **"Familien-Tablet oder Wanddisplay verbinden"** is the shared-device path (J3). It is
  deliberately secondary: the phone in someone's hand is almost always their own.
- **"Ich habe einen Einladungscode"** takes a typed or scanned invitation code (J2 when
  the link was lost or the app was installed afterwards), keeps it, and returns here.
- Offline: the buttons are disabled under a "Keine Verbindung" banner, so nothing fails
  later with an error.
- **"Server ändern"** replaces ADR-015's "Eigener Server" (2026-10-13, [ADR-018](adr/ADR-018-self-hosted-only.md)):
  the server is chosen before the front door ([below](#choosing-the-server)), whose header
  shows its host; this quiet link corrects a wrong choice.
- **The M0.1 paths** (the founder wizard with its setup token, and code enrolment typed
  on the new device) stay for one release after step 9, for apps that have not updated,
  and are removed in [16, step 10.10](16-setup-plan.md#step-10--journey-gaps-before-launch-m15).
  There is no separate "Als Erziehungsberechtigter anmelden": every adult signs in with
  email.

### With email

> **Built 2026-10-15.** E1 takes the address, with "Mit Passwort anmelden" for the password path. E2 is the six-digit code: it submits itself when complete, and "Erneut senden" comes back after 60 s. E3 runs once for a new account, before it starts or joins a family: the code or a password of at least 10 characters. Email addresses are never autoconfirmed (`ENABLE_EMAIL_AUTOCONFIRM=false`, `enable_confirmations = true`), because invitations match confirmed addresses only. Einstellungen → Anmeldung sets or changes the password. The code mail uses the server installation's one selected email language, through either the hook or SMTP (see Email below).

```
 E1  Dein Konto                                E2  Code aus der E-Mail
     Wir schicken einen 6-stelligen Code …          [_][_][_][_][_][_]
     E-Mail-Adresse  [______________]               Kein Code? Erneut senden (in 60 s)
     [ Code senden ]                                Andere E-Mail-Adresse
     Mit Passwort anmelden ›
```

- **E1 → E2 is the default and covers sign-up, sign-in and the forgotten password.**
  E1 says so above the field (2026-11-04): "Neu hier? Der Code erstellt dein Konto. Schon
  ein Konto? Der Code meldet dich an." On a server without a family it says instead that a
  new account needs the setup key first.
  `signInWithOtp(email, shouldCreateUser: true, data: {locale})` sends a **6-digit
  code**, valid 10 minutes. The `locale` metadata does not choose email language. E2 accepts paste and the platform's one-time-code autofill,
  and submits itself on the sixth digit.
- **A code, not a magic link.** Links open in whatever browser the mail app chooses,
  often on a different device from the one being set up, and they do not work on a
  laptop where the mail is read on the phone. A code works everywhere.
- **"Mit Passwort anmelden"** reveals a password field on E1 for accounts that have one,
  and the line above the field says that, and to use a code without a password. A wrong combination says "E-Mail oder Passwort stimmt nicht", never which of the two,
  and offers "Stattdessen Code per E-Mail". That is the whole password-reset flow:
  sign in with a code, then set a new password in Settings. With the password field open, "Anmelden" is
  the one filled button and "Stattdessen Code per E-Mail" the quiet alternative; "Code senden"
  shows only while the field is closed.
- **New accounts choose how to sign in next time (E3)**, once, directly after their first
  code. "Dein Konto ist bereit." above the question tells them the code created the account:

  ```
  E3  Dein Konto ist bereit.
      Wie möchtest du dich künftig anmelden?
      (•) Mit Code per E-Mail — nichts zu merken
      ( ) Mit Passwort          [______________]  (min. 10 Zeichen, Stärke-Anzeige)
      ( ) Mit Face ID / Fingerabdruck (Passkey)   ← only once passkeys are verified
      [ Weiter ]
  ```

  This is how "sign up with a password" works: the address is verified by the code
  *before* a password exists. That means no unconfirmed accounts, no confirmation-link
  round trip, and no way to probe which addresses are registered, because E1 behaves
  the same for every address.
- No code after 60 s: E2 shows "Schau im Spam-Ordner nach", the resend button and
  "Andere Methode wählen".

### Choosing the server

*Rewritten 2026-10-13 ([ADR-018](adr/ADR-018-self-hosted-only.md); was "On a self-hosted
server" under ADR-015).* There is no WuselWall Cloud, and the store app has **no default
server**. On first start, before the front door, it asks for one, unless it was opened from
an invitation or pairing link, which carries the server:

```
 S0  Mit welchem Server verbindest du WuselWall?
     [ QR-Code des Servers scannen ]
     Adresse  [familie.example.org      ]  [ Weiter ]
     Ich habe eine Einladung (Link oder Code)
     Ohne Server ausprobieren ›
```

- **Invited people never see S0.** Invitation and pairing links carry the server in the
  fragment, `https://wuselwall.app/i/#‹token›@‹host›` (the same for `/p/`). The links site
  therefore never sees the token or the address (ADR-018, decision 8). Only someone who
  types an invitation code instead of tapping the link types the server too, and the
  inviter's share message and screen name it next to the code.
- **The founder** scans the QR code that the server's install script printed, or types the
  address. Since 2026-10-30 that QR code carries the setup key and opens S1, the claim
  ([below](#claiming-the-server)). The app fetches `https://‹host›/.well-known/wuselwall.json`. If the file is
  missing, if the server is outside the app's `api_version` window, or if the server needs a
  newer app (`min_app_version`), the message says exactly which. The app then remembers the
  server, and the front door shows its host under the logo until someone is signed in.
- **"Ohne Server ausprobieren"** opens the in-memory demo with the reference household.
  Nothing leaves the device. App Review uses it too, because no server of ours takes
  strangers.
- **Sign-in methods** are what the server's discovery document lists:
  - always email and password;
  - an email code if the operator configured SMTP (`sign_in.email_code`). A server without
    SMTP autoconfirms addresses, so E1 there signs up and signs in with a password, H0's
    email match is off, and a guardian resets a forgotten password with a one-time code
    ([Q48](14-open-questions.md), [16, step 10.4](16-setup-plan.md#step-10--journey-gaps-before-launch-m15));

  > **Built 2026-10-26 (issue #126).** `server-info` derives `sign_in.email_code` from
  > Auth's public settings (`!mailer_autoconfirm`); a document without it counts as a server
  > with mail. Without mail, E1 is `PasswordSignInPage`: **Neues Konto** (the default:
  > address and a password of at least 10 characters, `signUp`, no E2 or E3) and
  > **Anmelden**; signing up with an address that has an account first tries the typed
  > password, then switches to Anmelden with "Zu dieser Adresse gibt es schon ein Konto".
  > **Passwort vergessen?** opens the reset page (address, the guardian's code, a new
  > password; `api.password_reset_redeem`, anon, rate-limited 10 failures per client and 200
  > overall per 10 minutes). A guardian on a personal device creates the code next to another
  > adult in Mitglieder (**Passwort zurücksetzen**, `api.password_reset_create`: 8 symbols, 10
  > minutes, single use, a new one replaces the old, audited); the operator issues the same
  > code with `wuselwall password <email>` for a family whose only guardian forgot. A second
  > factor still applies. An invitation is matched by address only to a *proven* address
  > (`app.proven_email`: confirmed and `confirmation_sent_at` set, which an autoconfirmed
  > sign-up never has), the invitation dialog asks for no address, Settings promise no code,
  > and account deletion re-checks the password instead of mailing a code.

  Passkeys appear only in a build that names its own server; the store app offers them to no chosen server (ADR-018, amended 2026-10-21). The app never shows a button that will fail.

> **Trust in the chosen server (2026-11-02, security review F2/F7).** The app connects to a
> server it did not get from a typed address only after a confirmation that shows the host
> it is about to use (`ServerConfirmPage`, "Mit diesem Server verbinden?"): a server named by
> an opened, pasted or scanned link (invitation, pairing, setup link), any scanned code, and
> a typed address whose discovery document names another host (the web host naming the API
> host, for example). So an invited person on a fresh install sees one screen before the
> front door. The discovery document's `supabase_url` must be https (plain http only in debug
> builds, as for a typed address). A configured install never takes over a changed
> `supabase_url` or publishable key in the background: it keeps the stored values and shows a
> notice above every screen; **Neu verbinden** adopts them, and with a new address signs the
> device out first, so the old session never reaches it. The front door and every page that
> takes a code, a password or the setup key show "Server: ‹host›" in the apps. The client
> never reads a session from a link (`detectSessionInUri: false`), and the app's link parser
> accepts only `https` links of the links site without sign-in callback parameters
> (`access_token`, `refresh_token`, `code`, `token_type`, `error…`). Addresses travel between
> the setup pages in the router's state, never in the location.

### Claiming the server

*Built 2026-10-30 (migration `20261030100000_claim_server`).* Until then the setup key only
guarded H1: anyone who knew a server's address could create an account, and the key was
asked for last, after the code and E3, under a name ("Einrichtungscode") that looked like
the code from the mail. Now the key comes first, and a server with no family takes no
stranger's sign-up at all.

```
 S1  Server einrichten                                  familie.example.org
     ✓ Einrichtungsschlüssel angenommen. Der Server wartet auf seine Familie.
     E-Mail-Adresse  [______________]
     Danach: ein Code aus deiner E-Mail, dann eure Familie.
     [ Weiter ]                         Ich habe schon ein Konto ›
```

- **S1 replaces the front door** while a setup link's key is on the device; the front door
  of a server whose discovery document says `claimed: false` offers it under "Ich habe den
  Einrichtungsschlüssel", and without a stored key S1 shows a field for it. The key is
  checked with the server at once (`api.setup_claim(key)`): accepted, used, invalid or
  rate-limited, before anyone types an address.
- **Weiter announces the address**: `api.setup_claim(key, email)` records the address
  against the key. Then E1's call follows (the code, or on a server without mail the
  password page with the address filled in), and E2 and H1 show "‹host› wird eingerichtet"
  under their title. From E2, "Andere E-Mail-Adresse" goes back through S1, because the
  server lets only the announced address sign up. A typed key counts like a setup link's
  here (`setupPending`, 2026-11-04).
- **Before the key, E1 promises no new account** (2026-11-04). The front door's button says
  "Anmelden", E1 says that a new account needs the setup key first and links to S1, and
  without mail `PasswordSignInPage` offers only **Anmelden**, without the **Neues Konto** tab.
  A server set to `open` by hand needs no key: discovery reports the real mode
  (`household_creation: open`, migration `20261104110000`), and the app then shows the front
  door and E1 of a server with a family. A server from before that migration always says
  `token`, so its founder goes through S1.
- **The gate** is GoTrue's Before User Created hook (`app.before_user_created_hook`,
  `pg-functions://`, GoTrue 2.175 or newer, hosted projects included): while no household
  exists and `household_creation` is `code`, it refuses every sign-up unless the address
  claimed an unconsumed key within the last 15 minutes. The refusal reaches the app as
  `setup_key_required`, and E1 says the server has no family yet. Once a household exists
  the hook admits, in code mode, a sign-up only while an open, unexpired, unrevoked
  invitation exists in a live family (whether or not it names an address: the invited
  person may sign up with another one), or for an address that holds a live claim with a
  further unconsumed key; with nothing pending it refuses with `invitation_required`
  (migration `20261102140000`, security review 2026-11-01 F22). Addresses under the
  device-account marker domain are always refused. Open mode admits everyone. Device users
  are created by `app.create_auth_user`, never through GoTrue.
- **H1 asks for no key** when `my_account.setup_claimed` is true: `household_create`
  accepts the claim of the account's address (within a day) in place of a typed code and
  consumes the key as before, provided the address is proven (the founder redeemed a mailed
  code) or the call comes from the network of the client that made the claim (/24 or /64; a
  server without mail proves no address; `20261102140000`, F12). The app sends the key the
  setup link left on the device whenever it has one, and opens the key field when the server
  asks for a code after all. A typed code still works, for a key from an older QR code or a
  further founder code.
- **The key stays on the device** until it is consumed or expires (24 h): going back from
  S1 or E1 no longer deletes it, so nobody types 24 hex characters by hand.
- **Names.** The capability is the *setup key* (Einrichtungsschlüssel, clé de
  configuration, clave de configuración) everywhere: installer, docs, S1, H1. Only the
  mail's six digits are a *code*. Further founder codes in `code` mode keep their function
  and are keys in the same sense.
- **Not done: closing sign-up altogether.** The hook, not `DISABLE_SIGNUP`, is the gate,
  because invitations need open sign-up once the family exists, and E1 must answer the
  same for every address. A stray account on a claimed server still costs one row and
  sees nothing.

### Several ways into one account

Every account on a server with mail has its email code, and may add a password; on a server
without mail the password is the way in. In **Einstellungen → Konto → Anmeldung** an adult
sees the address the code goes to and sets or changes the password.
Passkeys sit in Einstellungen → Sicherheit, only in a build that names its own server.

## J1 — Start a family

> **Built 2026-10-15.** For an account without a family, H1 "Neue Familie" comes right after sign-in: family name, own name, colour, the examples checkbox (on H1, not on H2) and, only in `code` mode, the founder code. Then H2 "Wer gehört noch zu euch?" once. This phone becomes the founder's personal device, named automatically. Server: `api.my_account`, `api.household_create`, `api.household_add_members`, `app.founder_attempt`; `scripts/remote-setup-token.sh --founder` issues further founder codes. Sign-up is on (`enable_signup = true`). Since 2026-10-30 the founder's address claims the key on S1 before sign-in, and H1 asks for no key ([Claiming the server](#claiming-the-server)).

> **Built 2026-11-30 (issue #344):** after H2, F "Was soll WuselWall für euch tun?" once ([Choosing the functions](#choosing-the-functions)). J1 is four screens after sign-in: H1, H2, F, Today.

```
 Front door ─► [E1 ─► E2 ─► E3] ─┬─► H1 Neue Familie ─► H2 Wer gehört dazu? ─► F Funktionen ─► Today
                                 │
                                 └─► H0 Einladung wartet ─► J2   (instead of H1, only if
                                                                 an invitation matches
                                                                 this email)
```

**H0 — a waiting invitation.** If an open invitation names this account's verified email,
H0 replaces H1: "Julia hat dich zu *Familie Becker* eingeladen" with **Beitreten** (J2)
and **Eigene Familie anlegen**. This prevents the classic failure where the second parent
creates a second, empty household.

**H1 — "Neue Familie"**, one screen:

| Field | Prefill | Notes |
|---|---|---|
| Familienname | Empty | Required |
| Dein Name | The name in the account's metadata, if any | Editable |
| Deine Farbe | The first palette colour | A row of swatches; the choice is visible at once in the app bar |
| — | "Zeitzone Europa/Berlin · Sprache Deutsch — von deinem Gerät · Ändern" | One quiet line; changed in Settings later |
| Einrichtungsschlüssel | — | **Only while household creation is in `code` mode** (see [below](#household-creation-open-or-by-code)), and not when the address claimed the key on S1 |

At the bottom: "Ich wurde eingeladen" for anyone who arrived here by mistake.

**H2 — "Wer gehört noch zu euch?"**

```
  ● Thomas (du)                       Erwachsen
  ● [Emma________]          [ Kind | Erwachsen ]
  ● [Paul________]          [ Kind | Erwachsen ]
  + Person hinzufügen

  [✓] Mit Beispielen starten — 5 Aufgaben, 3 Belohnungen
  [ Fertig ]                          Überspringen
```

- A name and *Kind/Erwachsen* per row. *Kind* is `kind = child`, `role = member`;
  *Erwachsen* is `kind = adult`, `role = guardian`, which the invitation can still
  change (an au pair joins as an adult `member`).
  Each person gets the next free palette colour, shown as the dot, changeable later on
  the member page ([16, step 10.1](16-setup-plan.md#step-10--journey-gaps-before-launch-m15)),
  as are the name, the kind and the order. Avatars and baselines come later, where they
  are used. A child's row also offers an optional birthday ([Q50](14-open-questions.md),
  *since 2026-11-04*): it takes one tap to skip, and without it the questions at the table can't
  fit the child's age ([27](27-family-rituals.md#tischfrage)).
- **Examples are on by default**, because a task board with nothing on it teaches
  nothing. They are ordinary rows the family edits or deletes. The default shopping list
  "Supermarkt" and its categories are always created: they are structure, not examples.
- Adults added here are *not* invited yet. Inviting is one tap from the getting-started
  card, once the founder has seen the app.

### Choosing the functions

*Decided by the owner and built 2026-11-30 (issue #344, [ADR-024](adr/ADR-024-modules.md)).*
**F — "Was soll WuselWall für euch tun?"**, one screen after H2 (and after H2's *Überspringen*),
before the first arrival on Today:

```
  Was soll WuselWall für euch tun?
  Kalender und Heute sind immer dabei. Wählt dazu, was ihr braucht.

  [▣ Stundenplan  Stundenplan, Schulen und was mitzubringen ist.     ✓]
  [▣ Aufgaben     Aufgaben, Punkte und Belohnungen.                  ✓]
  [▣ Reisen       Reisen planen, vergleichen und packen.             ○]
  …
  Ändern könnt ihr das jederzeit unter Einstellungen → Familie → Funktionen.
  [ Weiter ]
```

- **The tiles** are the modules the app has a manifest for *and* the server a switch
  `module.<id>` for, in the app's module order: the icon, the name and the one sentence of
  the manifest. A switch the app does not know and a module the server does not know are
  not shown. One column on a phone, two from 600 logical pixels (the adult rail's 840
  included); each tile is one toggle for a screen reader (name, sentence, state), and the
  state is a tick or an empty ring as well as the tile's tint.
- **Chosen as the server has them**: for a family just created, every switch's catalogue
  default, so everything is chosen today and a later module whose default is off is
  shown unchosen. *Weiter* writes only the switches that differ, through
  `api.set_setting` as the founder (a guardian); with nothing changed it writes nothing,
  so there is no *Überspringen*. Rule 2 holds in that sense: nothing has to be answered.
- **`requires`** comes from the manifests: deselecting a module deselects every module
  that requires it, and choosing one chooses what it requires; a message says which.
- **A failed write** shows the usual error, a line above the buttons, and *Trotzdem weiter*
  under *Weiter* (which retries); the buttons stay in view below the tiles. What was written stays written; nobody is held on
  the screen.
- **Once, on the device that created the family.** H1's success records in secure storage,
  per server and account like H1's draft, that this device owes the choice; passing F clears
  it. So an app closed on H2 or F shows F at the next start (H2 is not repeated: its plan is in
  memory), and a restart after F never shows it. A family that existed before, an invited
  adult (J2), a paired device (J3) and another account on the same device never owe it, and
  only a personal device in its family is sent there. A server older than the switches (no
  `module.*` in `api.settings`) never shows it, and the record is dropped once the catalogue
  says so; H1 records nothing on a server whose discovery document lacks the feature
  `modules`.
- **Off only hides.** H1 and H2 have already seeded the family with everything on (starter
  chores and rewards when *Mit Beispielen starten* is on, the shopping list "Supermarkt" and
  its categories); deselecting a module keeps them, as switching it off later does.
- It is a route (`/welcome/functions`), so it counts as a screen: J1 is four screens after
  sign-in, J2 and J3 are unchanged (the journey tests in `app/test/journeys` assert all three).
  The first look follows it, on the first arrival on Today.

**Then:** this phone becomes the founder's **personal device**, silently, named from the
profile and the model ("Thomas’ iPhone", en "David's iPhone"; renamed in Settings). The
"name this device" page of M0.1 leaves the flow. The app opens on **Today** with the
getting-started card.

### Household creation: open, or by code

One instance setting, `household_creation`:

- **`open`**: any signed-in adult without a household can create one. Self-service.
- **`code`**: creating a household also needs a single-use **Gründungscode** (founder
  code) issued by the operator: `scripts/remote-setup-token.sh --founder` adds one code
  while households exist (the first one, the old setup token, comes from the script
  without the flag). Joining by invitation and pairing devices work as in
  `open`.

The instance starts in **`code`** and switches to `open` only when the opening gate in
[13](13-roadmap.md#opening-to-other-households) is passed. Until then, on a server that
has a family, a stranger who signs up gets an account that can do nothing but wait for an
invitation: that costs one row, and nothing in it is reachable through RLS. On a server
without a family the Before User Created hook refuses the sign-up altogether
([Claiming the server](#claiming-the-server)).

## J2 — Join a family

> **Built 2026-10-15.** Guardians invite from Einstellungen → Mitglieder or from the getting-started card: a code, a QR code, the link `https://wuselwall.app/i/#…` and the share sheet. An invitation is valid for 7 days and works once; "Erneut teilen" and "Zurückziehen" manage it. An invitee uses "Ich habe einen Einladungscode" on the front door, or reaches H0 automatically when the invitation names their confirmed email. The join confirmation reads "Du bist ‹Name› in ‹Familie›". The landing page is the website's `/i/`.
>
> **Built 2026-10-15:** universal links and Android App Links (the link opens the app, carries the server in the fragment and starts at the invitation banner); App Links once the Android signing fingerprints are published in the site configuration.
>
> **Built 2026-10-24:** an invitation link (or an invitation kept through the sign-in) that reaches a device already in a family no longer goes home silently: it shows "Du bist schon in *Familie X*", the inviter's banner from the preview, and **Familie verlassen** (the J6 leave, with its confirmation; the invitation is kept first, so the join confirmation follows) or **Abbrechen**. An invitation for the same family (compared by name, the preview carries no id) only says so. The getting-started card's "Partner:in einladen" first offers the adults without an account ("Julia" / "Jemand anderes"), so the partner added on H2 is invited as that profile instead of a second one; in the invitation dialog **Teilen** is the primary button.
>
> **Notices (built 2026-10-15):** the guardian notice "‹Name› ist beigetreten" and the new-sign-in notice of J4 are in-app cards at the top of the adult Today tab (there is no server push). They are not stored: `api.notices` derives them from the audit row that invitation acceptance writes and from the `device` rows of personal devices, so they cannot drift from the facts. A join notice goes to every guardian except the joiner (on a shared device only while the PIN step-up is valid); a sign-in notice goes to the same profile's other personal devices, for devices registered after the viewing one. Both age out after 14 days. "Gesehen" (`api.notice_dismiss`) hides one for the acting profile only, kept in `notice_dismissal`; the card links to Einstellungen (Mitglieder, Geräte with Sperren). A server without them gives the app no notices, no error. *Added 2026-11-14 (issue #242):* a third source, the kind `shopping` ("‹Name› kauft gerade ein (‹Liste›). Brauchst du noch etwas?", links to the Shopping tab on that list), is derived from `app.shopping_run` for every other adult whose `notify.shopping_start` is on, and carries `data` `{list_id, list_name}`; see [07](07-module-meals-shopping.md#telling-the-others-added-2026-11-14-issue-242).

**Inviting (a guardian, on their phone).** From the getting-started card, or
Einstellungen → Mitglieder → a person → **Einladen** (or **Erwachsene Person einladen**,
which creates the profile on the way):

| Choice | Default |
|---|---|
| Role | *Erziehungsberechtigt* (guardian); *Mitglied* for an au pair or a grandparent who should tick tasks but not approve rewards |
| Their email address | Optional. If given, the invitation is matched to it automatically (H0), and no link is needed |

The result is one invitation with three equivalent forms:

- a **link** `https://wuselwall.app/i/#‹token›@‹host›` (128-bit token, and the
  household's server in the fragment), handed to the share sheet with
  a ready message in the inviter's language ("Komm zu Familie Becker in WuselWall: ‹link›
  — oder gib in der App den Code K7QM‑3XRP ein, auf dem Server ‹host›.");
- an **8-character code** (`K7QM-3XRP`, the enrolment alphabet without look-alikes);
- a **QR code** on screen, for when the person is standing in the same kitchen.

Valid **7 days**, single use, revocable. A device code lives 10 minutes because it is used
on the spot; an invitation travels through a messenger and is opened tomorrow evening.
Open invitations show under Mitglieder as "Eingeladen · bis 18.10." with **Erneut teilen**
and **Zurückziehen**.

**Accepting (the invitee).**

1. **App installed:** the link is a universal link / Android App Link and opens the app
   at the front door with a banner: "Thomas hat dich zu *Familie Becker* eingeladen". The
   banner text comes from `api.invitation_preview`, which shows the household's name and
   the inviter's first name, and nothing else.
2. **App not installed:** the link opens a small DE/EN/FR/ES landing page with the store
   buttons and the code in large type. After installing, "Ich habe einen
   Einladungscode" on the front door. No third-party deferred-deep-link service is used
   (NFR-9). The code or the email match does that job.
3. **The invitation names their email:** they just sign in; H0 appears on its own.

After sign-in, one confirmation screen — **"Du bist Julia in Familie Becker"** — with the
name and colour the inviter chose, both editable, and **Beitreten**. The phone becomes
their personal device; they land on Today. Every guardian gets a notice ("Julia ist
beigetreten"), and the audit log records who invited whom. A guardian invitation is a
bearer credential to guardian rights, and that visibility is its counterweight.

An account that already belongs to a household cannot accept a second one (one household
per account, [Q43](14-open-questions.md)). It sees "Du bist schon in *Familie X*" and
the way to leave it.

## J3 — Connect a shared device

> **Built 2026-10-15.** Pairing replaces code enrolment on new devices. The new device shows a QR code and a code ("Familien-Tablet oder Wanddisplay verbinden"). A guardian's phone (Einstellungen → Geräte → Gerät verbinden, or the getting-started card) scans or types it, picks the kind (Wanddisplay, Kinder-Tablet, Tablet für alle, Handy eines Kindes), a name and, for a child's phone, the child, and sets the guardian PIN the first time. The wall display then shows a one-time kiosk checklist; the kids' tablet a welcome. The old code enrolment stays for one release, behind "Code für ein älteres Gerät erzeugen".

*Replaces the M0.1 enrolment flow (guardian generates a code, the code is typed on the new
device). The pairing runs the other way round: the new device shows a code and the
guardian's phone approves it.*

```
   NEW DEVICE (wall tablet)                     GUARDIAN'S PHONE
   ────────────────────────                     ─────────────────
   Front door → "verbinden"
   P1  ┌─────────────┐
       │  ▄▄ ▄ ▄▄▄   │   K7QM-3XRP                Getting-started card or
       │  QR code    │   "Öffne WuselWall auf     Einstellungen → Geräte → Gerät verbinden
       └─────────────┘    deinem Handy und        → scan (or type K7QM-3XRP)
       polls every 2 s    scanne diesen Code"     (or the phone's own camera: the QR is
                                                   the link https://wuselwall.app/p/K7QM3XRP)
                                                  G1  Was ist das für ein Gerät?
                                                      ▣ Wanddisplay
                                                      ▣ Kinder-Tablet
                                                      ▣ Tablet für alle
                                                      ▣ Handy eines Kindes → which child
                                                      Name: [Wanddisplay Küche]
                                                  G2  (first time only) Eltern-PIN festlegen
                                                  [ Verbinden ]
   "Verbunden mit Familie Becker ✓"  ◄──────────
   → kiosk tips / "Wer bist du?" / child's day
```

| G1 choice | `class` | `ui_register` | Bound profile |
|---|---|---|---|
| Wanddisplay | `kiosk` | `kiosk` | — |
| Kinder-Tablet | `shared` | `kid` | — |
| Tablet für alle | `shared` | `adult` | — |
| Handy eines Kindes (J5) | `personal` | `kid` | the chosen child |

- **The display code grants nothing on its own.** Only an approval by a guardian, from a
  personal device, binds the request to a household. Only the device that holds the
  request's secret can collect the credentials. An observed code is useless, unlike the
  M0.1 code, which anyone who read it within ten minutes could redeem. The approval
  screen repeats the code and says "Nur bestätigen, wenn du dieses Gerät vor dir siehst."
- **The code renews itself** while P1 is open (10-minute lifetime, a fresh code shortly
  before expiry), so a tablet left on P1 never ends up on an error.
- **G2 — the PIN, deferred until it means something.** The guardian PIN exists to unlock
  guardian actions on shared devices. A household without one needs no PIN, so J1 does
  not ask for it. The first time a guardian connects a shared or kiosk device, G2 asks
  them to set it (twice, on the numeric pad).
- **What the new device shows next:**
  - *Wanddisplay:* a one-time **kiosk checklist** on the tablet itself (pin the app or
    set it as the home app, keep the screen on, power at the wall), each item with the
    steps for that platform. Then the week board.
  - *Kinder-Tablet:* the mascot explains the avatar row once ("Tipp auf dein Bild, dann
    weiß WuselWall, wer du bist"), then the kid home.
  - *Handy eines Kindes:* that child's day.
- **The old way stays for one release** (`api.enrol_device` and its code entry), so an
  app that has not updated can still enrol. Then it goes (migrations stay compatible
  with the previous release, [16](16-setup-plan.md)).

## J4 — Come back

- **New or reset phone:** sign in with the email code or the password. The account already has a
  household, so a personal device is created silently and Today opens. The account's
  other devices get a notice ("Neu angemeldet: Thomas’ iPhone"), and Settings → Geräte
  lists the old phone for revocation.
- **Forgot the password:** sign in with an email code; set a new one in Settings. Without
  mail: a guardian's one-time code ("Choosing the server" above).
- **Second factor (TOTP), if switched on:** the code page follows sign-in as today.
  **Lost the authenticator?** Another guardian removes the factor from their own phone
  (Einstellungen → Mitglieder → person → *Zwei-Faktor zurücksetzen*, a guardian action,
  audited). A household with a single guardian is told so when enabling TOTP, and is
  pointed at a second signed-in guardian or a separate authenticator backup (built
  2026-11-10, #129). Passkeys remain off by default pending native verification; only
  a fixed-server verification build may opt in with `ENABLE_PASSKEYS=true`. Without a backup, recovery is a
  support request to the operator.

## J6 — Leave

> **Built 2026-10-15.** **Leaving** (Einstellungen → Konto, "Familie verlassen") is refused for the last guardian with an account. **Household deletion** does not use the "recent sign-in ≤ 5 min" rule: it is replaced by typing the family's name on a guardian's own phone. A deleted family can be restored for 14 days ("Wiederherstellen"; "Neu anfangen" when signing in again), then the daily `household-purge` job deletes it. Jobs skip deleted households. *(Changed 2026-10-19: deleting a family deletes it at once, after the name and a second step that asks for the word LÖSCHEN/DELETE; nothing is kept to restore. The 14 days and the purge job remain only for families marked deleted before, and for the family an account deletion leaves without anyone in it.)* **Account deletion** ("Konto löschen") asks for a fresh sign-in only when the server requires one (≤ 5 min), by email code. The profile stays in the family without an account. Guardians reset a co-guardian's second factor under Mitglieder.

Required by the App Store (guideline 5.1.1(v)) and Google Play, and the right thing
anyway.

| Action | Where, by whom | Effect |
|---|---|---|
| **Konto löschen** | Einstellungen → Konto; any adult; recent sign-in (≤ 5 min, else sign in again) | The Auth user and all its sessions are deleted; its personal devices are revoked. The **profile stays** as a non-account family member, with its history, unless also removed. The last guardian *with an account* cannot do this while other members exist: they delete the household or hand over first |
| **Familie verlassen** | Einstellungen → Konto; any adult who is not the last guardian | The account is unlinked from the profile; the account remains and can start or join another family |
| **Familie löschen** | Einstellungen → Familie; a guardian on a personal device; type the family's name, then the word LÖSCHEN (DELETE) | Every device is signed out and the household is **deleted at once with all its rows**, and the Auth users of its shared and kiosk devices with it; adult accounts stay. Nothing can be restored. Backups age out within their retention, which the privacy policy states |
| **Daten exportieren** | Einstellungen → Familie; guardian on a personal device | A zip file of the household's data, one JSON file per table (GDPR Art. 20; read in pages and streamed since 2026-10-21, so years of data fit; a server without the `household-export` function gives one JSON file). Built 2026-10-14: secrets (PIN and password hashes, token hashes, Auth ids) and technical bookkeeping are left out, devices appear by label only. Required before the opening gate, not before |

Google Play additionally requires a **web page** explaining how to request deletion. It
lives on the same small site as the invitation landing page.

## The first look

*Added 2026-11-15 (issue #280).* Testers judged the app by its colours before anything else,
so a personal device is offered its colours once: light, dark or as the device says, and the
theme of each ([17, Themes](17-design-system.md#themes)).

- **A sheet, not a screen.** It opens by itself over the home screen on the device's first
  arrival there, after J1 or J2 has ended. Rule 4 holds: the path ends inside the household,
  and the sheet stands in front of it. It is not a route, so no journey gets a screen longer
  and the screen counts of J1 and J2 are unchanged.
- **Its own preview.** A tap applies at once, to the sheet and to the home screen behind it.
  There is no carousel and nothing to read through (rule 6): the themes' names and small
  pictures are the whole content.
- **Skippable, and once.** Closing it in any way keeps the standard themes. The device
  records that the choice was offered, in its secure storage beside the appearance, at the
  moment the sheet opens, so an interrupted start does not ask twice. A device whose storage
  cannot be read is not asked at all. The same sheet stays under Einstellungen → Geräte →
  Dieses Gerät → Darstellung.
- **Personal devices only.** The family tablet and the wall are not asked: nobody answers a
  question on a shared device (rule 3), and one child would answer for everyone. A guardian
  changes their themes in the settings.
- **Installations from before the themes are asked once too**, on the first start after the
  update, because the update changes their colours anyway.
- This is deferred, not asked (rule 2): the standard themes apply until then, and on every
  screen before the household exists.

*Built 2026-11-15:* `FirstLookPrompt` around the adult home and `showLookSheet`
(`features/settings/ui/look_chooser.dart`), `looksProvider` (`app/theme/appearance.dart`).

## The getting-started card

> **Built 2026-10-15.** The items lead to their flows: "Partner:in einladen" opens the invitation flow; "Familien-Tablet verbinden" and "Wandanzeige einrichten" open pairing with the kind preset; "Kalender abonnieren" and "Stundenplan eintragen" their screens. The reminders row ("Erinnerungen einschalten") is local to the phone and shown only on personal devices (Q47).

Shown on Today in the adult register only, never on the kid or kiosk registers. Every
item is **derived from data**, not ticked by hand. "Kinder-Tablet verbinden" is done
because a shared device exists, so the card is right on every adult's phone, whoever did
the work.

| Item | Shown when | Done when | Scope |
|---|---|---|---|
| Partner einladen | Fewer than two adult accounts | A second adult account exists (shows "Eingeladen" while pending) | Household |
| Kinder-Tablet verbinden | A child profile exists | A `shared` device exists | Household |
| Wanddisplay einrichten | Always | A `kiosk` device exists | Household |
| Eltern-PIN festlegen | A shared/kiosk device exists | This guardian has a PIN | Per guardian |
| Erinnerungen einschalten | A personal device on Android or iOS | This device granted the notification permission (local reminders, Q47) | Per device |
| Kalender abonnieren (Outlook, iPhone) | The ICS feed is built (M1.3a) | A feed token exists | Household |
| Schneller anmelden mit Passkey | Passkeys verified on this platform | The account has a passkey | Per account |
| Stundenplan eintragen | A child profile exists | A school and a timetable exist (added 2026-10-14; since 2026-10-22 the school page proposes the term, lists the children as next steps and reads a sheet in: [24](24-school-import.md)) | Household |

*Built 2026-10-14:* the card with the items above except the passkey, which waits for
passkeys to be verified on a real device; the reminders row followed on 2026-10-15, and its
"done when" now follows the OS permission (2026-11-10, #129). Permission granted
keeps a completed row in the progress total while other setup steps remain; denied
stays open, dismissed is omitted. Foregrounding rechecks permission without prompting. Stundenplan
eintragen is the extra item: a family with a child in school wants the timetable in the
calendar, and the card says so in the adult's words.

- Progress counts every shown item, done or open ("2 von 6"). At most four open items are
  listed at a time; done items stay in the list. Each item can be dismissed ("Brauchen wir
  nicht"). The household-wide items are dismissed for everyone; "Eltern-PIN festlegen" only
  for the guardian who dismissed it. The card disappears when everything shown is done or
  dismissed, and returns from Einstellungen → Erste Schritte, which restores every dismissal
  of the household and of that guardian.
- Items appear only when their feature exists, so the card grows with the roadmap.
- Only a guardian on a personal or shared device sees the card; members and kiosks get none.
- The push-permission rule from [09](09-clients-and-ux.md#asking-for-notifications)
  holds: the system prompt appears only after a tap, never at first launch. The row
  *Erinnerungen einschalten* is one place for that tap; since 2026-12-12 a personal phone
  is also offered it once in a sheet on a later arrival at home, so a person who never
  sees this card is asked too.

## Empty states

Each module's empty state names **one** action, with the mascot, in the register's
voice. For example, the empty shopping list says "Noch nichts auf der Liste. Tipp auf
eine Kachel." and the empty task board says "Noch keine Aufgaben. Leg die erste an —
oder nimm eine von den Beispielen." These are written with the module, in all four application languages
(DE/EN/FR/ES), and reviewed in the screenshots ([docs](../docs/)).

## Failures and interruptions

| Situation | What the person sees |
|---|---|
| Wrong email code | "Der Code stimmt nicht." The field clears; after five wrong codes: "Fordere einen neuen Code an." |
| Expired email code | "Der Code ist abgelaufen." with **Neuen Code senden** directly under it |
| Invitation expired, used or withdrawn | "Diese Einladung gilt nicht mehr. Bitte ‹Thomas› um eine neue." |
| Created the family, closed the app on H2 or F | The next launch opens F (the choice of functions is recorded on the device); H2 is not repeated, its people are added from Einstellungen → Familie → Mitglieder |
| Signed up, closed the app before H1 | The next launch opens H1 with the local draft (built 2026-11-10, #129): family name, own name, colour and examples choice, isolated by server and Auth account in device-bound secure storage. Setup/founder codes are excluded; the existing setup-key store stays separate. Success, sign-out or choosing the invitation path clears the draft |
| Household creation in `code` mode, no code | "Neue Familien gibt es gerade nur mit Gründungscode." plus "Ich wurde eingeladen" |
| Pairing request approved but the tablet went offline | The tablet collects its credentials on its next poll, within the request's lifetime; otherwise the guardian sees it unconnected in Geräte and repeats J3 |
| A device revoked while in use | The front door, as today ([08](08-users-auth-permissions.md#device-pairing)) |

## Copy for the key screens

All four application languages, always ([AGENTS.md](../AGENTS.md), NFR-14). The table
below retains the original DE/EN reference copy; the complete DE/EN/FR/ES ARB files are
the source of truth once built, not a two-language limit on these screens.

| Key (indicative) | Deutsch | English |
|---|---|---|
<!-- FR/ES reference copy lives in the complete ARB catalogues; this table keeps the original DE/EN wording. -->
| `doorTagline` | Der Familienplan für die Küchenwand | The family plan for the kitchen wall |
| `doorEmail` | Anmelden oder Konto erstellen | Sign in or create an account |
| `signInCodeLead` | Wir schicken einen 6-stelligen Code an deine E-Mail-Adresse. Neu hier? Der Code erstellt dein Konto. Schon ein Konto? Der Code meldet dich an. | We’ll send a 6-digit code to your email address. New here? The code creates your account. Already have one? The code signs you in. |
| `emailSendCode` | Code senden | Send code |
| `doorUnclaimedAction` | Ich habe den Einrichtungsschlüssel | I have the setup key |
| `claimTitle` | Server einrichten | Set up your server |
| `claimKeyLabel` | Einrichtungsschlüssel | Setup key |
| `doorPairDevice` | Familien-Tablet oder Wanddisplay verbinden | Connect a family tablet or wall display |
| `doorInviteCode` | Ich habe einen Einladungscode | I have an invitation code |
| `emailCodeTitle` | Code aus der E-Mail | Code from the email |
| `emailHavePassword` | Mit Passwort anmelden | Sign in with a password |
| `emailWrongCredentials` | E-Mail oder Passwort stimmt nicht. | Email or password is incorrect. |
| `signInMethodTitle` | Wie möchtest du dich künftig anmelden? | How would you like to sign in next time? |
| `signInMethodCode` | Mit Code per E-Mail — nichts zu merken | With a code by email — nothing to remember |
| `householdNewTitle` | Neue Familie | New family |
| `householdMembersTitle` | Wer gehört noch zu euch? | Who else is in your family? |
| `householdSeedExamples` | Mit Beispielen starten — 5 Aufgaben, 3 Belohnungen | Start with examples — 5 tasks, 3 rewards |
| `inviteBanner` | {inviter} hat dich zu {household} eingeladen | {inviter} invited you to {household} |
| `inviteShareMessage` | Komm zu {household} in WuselWall: {link} — oder gib in der App den Code {code} ein. | Join {household} on WuselWall: {link} — or enter the code {code} in the app. |
| `joinConfirmTitle` | Du bist {name} in {household} | You are {name} in {household} |
| `pairShowTitle` | Öffne WuselWall auf deinem Handy und scanne diesen Code | Open WuselWall on your phone and scan this code |
| `pairApproveWarning` | Nur bestätigen, wenn du dieses Gerät vor dir siehst. | Only confirm if you can see this device in front of you. |
| `pairConnected` | Verbunden mit {household} | Connected to {household} |
| `gettingStartedTitle` | Erste Schritte | Getting started |

Auth emails (the code, the "new sign-in" notice) are server-side text and follow the same
rule. See [Email](#email) below.

## Server side

Indicative. Migrations, functions and policies follow the rules in
[03](03-architecture.md) and are specified in [16, step 9](16-setup-plan.md#step-9--onboarding-m10).

**Supabase Auth configuration.**
- `enable_signup = true`, `enable_anonymous_sign_ins = false`, `enable_manual_linking = false`.
- `[auth.email]`: `otp_length = 6`, `otp_expiry = 600`, `max_frequency = "60s"`.
- No external providers: `[auth.external.*]` stays off everywhere.
- The Before User Created hook, `[auth.hook.before_user_created]` →
  `pg-functions://postgres/app/before_user_created_hook` (compose:
  `GOTRUE_HOOK_BEFORE_USER_CREATED_*`; hosted: `hook_before_user_created_*` through
  `scripts/hosted-auth-config.mjs`): [Claiming the server](#claiming-the-server).
- `[auth.rate_limit]` set deliberately: email sends, verifications and sign-ins per IP.
  These come on top of the Cloudflare rules (S9 in [19](19-security-and-architecture-review.md)).
- `[auth.email.smtp]` pointing at the provider chosen in [Q41](14-open-questions.md).

**A new account has no household and therefore sees nothing.** The access-token hook adds
`household_id` only for a profile linked to the account (personal device) or an enrolled
device. RLS needs no change to be safe against a fresh stranger.

**Tables** (see [04](04-data-model.md#identity)): `invitation`, `pairing_request`,
`getting_started_dismissal`, `instance_setting`; `setup_token` keeps its name and becomes
the founder codes; `household` gains `created_by_profile_id` and `deleted_at`.

**Functions** (`api`, one per use case; anon-callable ones marked ◦):

| Function | Who | Does |
|---|---|---|
| `my_account` (view) | signed-in | Has a household? Pending invitations for the verified email(s)? Household-creation mode. At `aal1` with an authenticator it says `mfa_required` and withholds the address, names, family name and invitations |
| `household_create(name, display_name, colour, timezone, locale, founder_code?, seed_examples)` | signed-in, no household | Household, own guardian profile, seeds, and this session as a personal device, in one transaction |
| `household_add_members(actor, members jsonb)` | guardian | H2's rows |
| `invitation_create / _revoke` | guardian | Returns link token and code once; stores hashes |
| ◦ `setup_claim(key, email?)` | anyone, rate-limited like founder codes | Checks the setup key; with an address, announces it as the one that may sign up (S1) |
| ◦ `invitation_preview(token_or_code)` | anyone, rate-limited | Household name and inviter's first name, or "not valid" |
| `invitation_accept(token_or_code \| invitation_id)` | signed-in, no household | Links the account to the profile, registers the personal device, notifies guardians |
| ◦ `pairing_start()` | anyone, rate-limited per IP | Request id, secret, display code, expiry |
| ◦ `pairing_poll(request_id, secret)` | the requesting device | `pending` · `approved` with one-time credentials (as `enrol_device` returns them today) · `expired` |
| `pairing_approve(actor, code, label, class, register, profile?)` | guardian, personal device | Binds the request; refuses expired or claimed ones |
| `getting_started` (view) / `getting_started_dismiss(actor, key)` | adult | The card |
| `account_leave`, `household_delete(actor, confirm_name)`, `household_restore` | as in J6 | |
| `account-delete` (Edge Function) | signed-in | Deletes the Auth user with the Admin API: outbound HTTP, so not SQL |
| `guardian_reset_mfa(actor, profile)` | guardian, personal device | Removes another guardian's TOTP factor (Admin API in an Edge Function; see ADR-013's portability note) |

After this step, anon can call `health`, `server_info`, `setup_claim`, `invitation_preview`,
`pairing_start` and `pairing_poll`, plus `enrol_device` for one release. `setup_household` goes. The catalogue
test (`040_catalogue.test.sql`) is updated to exactly this list.

### Email

Every email uses **one installation-selected language**, `MAIL_LANGUAGE` (`de`, `en`,
`fr`, `es`; default German), independently of sign-in `locale`, device language or recipient
metadata. Subject, HTML and plain text contain only that language. A Supabase **send-email
hook** reads the catalogues in `supabase/functions/_shared/` and sends through Scaleway
Transactional Email when configured ([Q41](14-open-questions.md)). **Without the hook**,
SMTP uses the same selected language's GoTrue templates, not a bilingual fallback.
Installers and the hosted workflow configure first-signup and returning-sign-in mail alike;
updates preserve the choice and keys. Language-changing commands, template generation and
verification are in [10](10-deployment-and-ops.md#email-setup). Old sent mail does not change.
The app and non-mail server responses independently support DE/EN/FR/ES (NFR-14).

### Universal links and the landing pages

`https://wuselwall.app/i/‹token›` (invitations), `/p/‹code›` (pairing, so the phone's own
camera works) and `/.well-known/apple-app-site-association` plus `assetlinks.json` (also
needed by passkeys) form the **links site**. It is static and belongs to no backend; it is
served on `wuselwall.app`, beside the website ([ADR-017](adr/ADR-017-wuselwall-app-domain.md)). Every
server's invitations use it. The token and the server travel in the fragment, so the site
never receives them ([ADR-018](adr/ADR-018-self-hosted-only.md), decision 8). The landing
page reads the fragment in the browser, and the app gets the whole URL. The
landing pages support DE/EN/FR/ES in the separate website repository, with optional
language and theme controls. They explain the invitation or pairing flow and link to
the stores and privacy policy. Switching language preserves the token and server in
the fragment. The app's privacy/legal links continue to use the existing English
website pages until the localized website release is published. The deletion-request
page (Play) sits alongside.

## How "smooth" is checked

There is no analytics (NFR-9), so the targets in NFR-17 are checked by hand and by test:

- **The release checklist** times J1, J2 and J3 with a stopwatch on real devices, done by
  someone who has not seen the build, and records the times and every hesitation.
- **The E2E suite** ([18](18-testing-strategy.md)) asserts the screen count of J1 and J2.
  A pull request that adds a screen to either fails, and adding one becomes a decision
  rather than an accident.

## Not in onboarding v1

Apple, Google, Facebook, Microsoft, GitHub or any other provider (removed 2026-10-17); SMS codes (cost, and phone numbers
with a third party); magic links (see [above](#with-email)); *(a "look around first" mode is in since ADR-018: "Ohne Server ausprobieren")*; accounts for
children; several households per account ([Q43](14-open-questions.md)); importing from
other family apps (Cozi, FamCal), which would make switching easier but belongs in M3 at
the earliest.
