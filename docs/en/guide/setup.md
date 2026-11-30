# Signing in and connecting

At the very first start, the app asks which server to connect to ([Installing the app](/en/guide/install#at-first-start-which-server)). Then it goes on here.

The start screen is where everything begins. You sign in with your account, join a family by **invitation**, or connect a **shared device**.

## Which way in?

| You want to … | Start here |
|---|---|
| Create the first family on a new server | Use the [setup key](#setup-key) first, then sign in and create the family |
| Join with an invitation | [Join the family](#_3-joining-a-family); you do not create another family |
| Use your account on another personal phone | [Sign in](#_1-signing-in) with the same account |
| Connect a shared tablet or kitchen wall | [Connect a shared device](#_4-connecting-a-family-tablet-or-wall-display); a parent approves it on their phone |

The setup key, email sign-in code and invitation code do different jobs. Use the one the current page asks for.

When you are offline, the start screen explains that signing in, accepting invitations,
and connecting shared devices need an internet connection. These options return when
you reconnect.

<Shot name="setup-start" alt="WuselWall start screen" />

At the bottom, **Privacy policy** opens the policy in your browser. Without a connection
the link is disabled; the policy is not stored in the app.

The start screen has three ways in:

- **Sign in or create an account**: for you as an adult, on your own phone, whether you already have an account or not.
- **I have an invitation code**: a family has invited you.
- **Connect a family tablet or wall display**: for a device that belongs to everyone. An adult approves it on their phone.

## The setup key: a server without a family yet {#setup-key}

A freshly installed server has no family. Whoever installed it holds the **setup key**:
the installation prints it, and the setup link or QR code carries it. The start screen of
such a server says so and offers **I have the setup key**; the setup link opens **Set up
your server** directly. The button below it then reads just **Sign in**, for accounts that
already exist.

There you enter your email address next to the key. WuselWall checks the key with the
server and announces your address with it: until the family exists, the server creates an
account for that address only, and anyone else is told that the server has no family yet.
Then comes the code from your email, or a password on a server without email, and
**New family** asks for no key any more. Nobody types the key again; whoever runs the
server can issue a new one with `./wuselwall setup-token` as long as no family exists.

<Shot name="setup-claim" alt="Set up your server with the setup key and email address" />

## 1. Signing in

### With email from your server

Tap **Sign in or create an account**, enter a valid email address and tap **Send code**. **You do not need an account first:** the steps are the same either way. If the address is new, the code creates your account; if it already has one, the code signs you in. The app checks the field before sending anything. WuselWall sends you a **six-digit code**. It is valid for **10 minutes**. Enter it and you are in. If it does not arrive, check your spam folder or tap **No code? Send again**; a new code comes at the earliest after one minute.

Keep the page with the code field open and enter the code from the email there.
You do not need a sign-in link or a second sign-in. The email code verifies your
address; it is different from the setup key for a new server.

<Shot name="setup-sign-in" alt="Signing in with email" />

Prefer a password? Tap **Sign in with a password**. This is for an account that already has one; if yours has none yet, or you forgot it, use the code. Enter your email address and password and tap **Sign in**; the app checks both before signing in. You set the password under **Settings → Account & security → Sign-in**, at least 10 characters. The code by email stays possible as long as your server sends email.

The first time you create an account, WuselWall asks once how you want to sign in from now on: with the **code by email** (nothing to remember) or with a **password**.

If two-factor sign-in is on, the six-digit code from your authenticator app follows (see [Security](/en/settings/security)).

### On a server without email {#without-email}

Some family servers send no email ([Email](/en/server/email)). Then **Sign in or create an account** opens on **New account**: enter your address and a password of at least 10 characters, and tap **Create account**. There is no code and no confirmation email. Already have an account? Tap **Sign in**. If you forget your password, tap **Forgot your password?** and ask a parent of your family for a code ([Reset password](/en/settings/members-devices#reset-password)). Before such a server has a family, it offers only **Sign in**; **New account** follows once you have entered the [setup key](#setup-key).

## 2. Creating a new family

If your account does not belong to a family yet, WuselWall opens **New family**. You do this once, on your own phone:

1. **Family name**, for example "Becker".
2. **Your name** and **Your colour**. The colour appears wherever you add something.
3. Optionally **Start with examples**: a few tasks and rewards that you can change or delete.
4. The **setup key**, if your server requires one and you did not enter it before signing in ([The setup key](#setup-key)). It comes from the server installation or the person who runs your server — not from your sign-in email.

If you opened the setup link or QR code from the server installation, or entered the
key under **I have the setup key**, WuselWall announced your address with it before
sign-in. You do not enter it again on **New family**. Treat the setup link like a key
and share it only with the person who is creating your family.

<Shot name="new-family" alt="New family form" />

If you close the app here, the family name, your name, your colour and your examples choice stay on this device. The next start with the same account and server resumes here. Creating the family, signing out or switching to an invitation clears the draft. A setup key typed here is not saved in the draft.

If the app stays on this page for more than 15 seconds after creation, it shows a message.
You can then choose **I was invited** or **Sign out**. **Create family** stays locked to
avoid accidentally creating a second family. If confirmation arrives later, the app
continues automatically.

Tap **Create family**. Then comes the page **Who else is in your family?**: enter children and other adults by name, so they appear in the lists. You can invite adults later; **Skip** continues at once.

Then WuselWall asks once: **What should WuselWall do for you?** Each function of the app is a tile with its name and one sentence about it. What your server switches on for a new family is already chosen, usually everything. Tap a tile to deselect it or choose it again, then tap **Continue**. What you deselect disappears from the app; nothing is deleted, not even the examples already created. If you leave everything as it is, **Continue** changes nothing. You can change it any time under [Settings → Family → Functions](/en/settings/household#functions).

<Shot name="functions-choice" alt="What should WuselWall do for you? The functions as tiles, all chosen" />

This page comes only once, and only on the phone that created the family. Someone who joins by invitation, a connected device and a family that already uses WuselWall never see it. If you close the app before, it comes again at the next start. If saving fails, try again or go on with **Continue anyway**. A server that does not know the functions yet skips the page.

This phone becomes your **personal phone**. It gets a name automatically, such as "David's iPhone", which you can change under **Settings → Devices**. Then the **Today** tab opens.

## 3. Joining a family

If a family has invited you, you get a **link**, a **QR code** or a **code**. The link and the QR code also contain your family's **server**. If WuselWall is already on your phone, the link opens the app directly: you do not choose a server or type anything. If the app is not connected to a server yet, it first shows the address of the link's server and asks whether to connect to it ([At first start](/en/guide/install#at-first-start-which-server)). If the app is not installed yet, the link shows a page with the stores; install the app, then open the link again.

If you only got the code, you enter it in the app:

1. On the start screen, tap **I have an invitation code**. If the app still asks for the server, enter code and server together, like `K7QM3XRP@family.example.org`; the invitation message names the server.
2. Paste the code or the whole link, then tap **Check invitation**.
3. WuselWall shows what you are invited to: **You are ‹name› in ‹family›**. You can adjust your name and colour here. **Join** adds you.

If the family entered your email address and you verified it with an email code, WuselWall shows the invitation after sign-in automatically. On a server without email, use the invitation link, QR code or invitation code instead. Invitations are valid for **7 days** and work **once**; how to send them is described under [Members and devices](/en/settings/members-devices#invite-an-adult).

An account belongs to exactly **one** family. If you open an invitation while you are already in a family, WuselWall shows **You're already in ‹family›** and who invited you where. **Leave family** takes you through leaving, with a confirmation; after that the invitation carries on directly. **Cancel** leaves everything as it is. If the invitation is for the family you are already in, WuselWall just says so.

## 4. Connecting a family tablet or wall display

This is how the **wall display** in the kitchen, a **children's tablet** or a **shared tablet** join the household. You do not type a code, only briefly use your phone. The new device's QR code also names the server; if you open it with your phone's camera, WuselWall starts right at the confirmation:

1. On the new device, tap **Connect a family tablet or wall display**. It shows a **QR code** and a code.
2. On your phone, open **Settings → Devices → Connect a device**. You can also start from the **Getting started** card on the Today tab.
3. Scan the QR code or type in the code, and tap **Next**. As you type, letters automatically appear in uppercase and the dash is inserted. You can enter the code in lowercase without the dash.
4. Choose the kind of device: **Wall display**, **Children's tablet**, **Shared tablet** or **A child's phone**. For a child's phone you pick the child. Give the device a name and tap **Connect**.
5. The first time, you set the **parent PIN**. It confirms changes on shared devices (see [Who are you?](/en/guide/who-are-you)).

<Shot name="pair-device" alt="New device shows a QR code and a code" />

<Shot name="pair-approve" alt="A parent's phone: check the device and connect it" />

After that the new device is ready. The wall display shows a short checklist once, so that it keeps running (see [Wall display and children](/en/guide/wall)). The code is valid for **10 minutes** and works **once**. If it does not match, start again on the new device.

::: tip Older devices
A device with an older version of WuselWall still takes the old code: under **Settings → Advanced → Devices** tap **Create a code for an older device**. This option stays while supported older app versions still need it.
:::
