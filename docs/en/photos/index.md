# Photos

With Photos, WuselWall shows **your own pictures from your own photo library**: as a slideshow on the wall display when nobody is using it, as memories of this day ("1 year ago") on Today and for the children, and on the page of a [trip](/en/trips/#photos). For a few weeks after a trip, the trip's pictures also show with the memories.

**WuselWall only shows the pictures.** It keeps no copy, shares nothing and changes nothing in your library: nothing is uploaded, deleted or shared.

Photos are **off** at first. You connect a library in two steps (see [Switching it on](#switch-on) and [Connecting Immich](#immich)).

<Shot name="photos-memories" alt="Today with the Memories card: small pictures of this day from earlier years" />

## Switching it on {#switch-on}

1. A parent switches **Photos** on under **Settings → Family → Functions** (see [Switching functions on and off](/en/settings/household#functions)).
2. A group **Photos** then appears in Settings. That is where you connect the photo library.

If you switch Photos off again, they disappear everywhere in the app; nothing is deleted. Your details for the library stay saved.

<Shot name="photos-settings" alt="The Photos settings group with the connected Immich photo library, the album and the switches for slideshow and memories" />

## Connecting the photo library {#immich}

So far this works with **Immich**, a photo manager you run yourself. More libraries are planned: shared albums from OneDrive and iCloud. Google Photos unfortunately does not allow other apps to get at your pictures.

**What you need first:** your Immich must be **reachable from the internet**, with an address that starts with `https://`. An Immich that can only be reached inside your home network does not work: your WuselWall server asks it, and the server only reaches public addresses.

### 1. Create a key in Immich

Open Immich in the browser and go to **Account Settings → API Keys**. Create a new key, give it a name such as "WuselWall" and choose exactly these three permissions:

- `asset.read`
- `asset.view`
- `album.read`

Copy the key right away: Immich shows it only once.

### 2. Connect it in WuselWall

Open **Settings → Photos** and enter:

- **Address**: the address of your Immich, starting with `https://`
- **API key**: the key from Immich

Tap **Connect**, then **Test**.

- **Works**: everything is right. The card shows **Connected**.
- **Address refused**: the address cannot be used. It must start with `https://` and be reachable from the internet. WuselWall does not accept an address for the home network only. Best copy it from the browser's address bar, in the browser where Immich works for you from outside.
- **Key refused**: Immich does not know the key, or it lacks one of the three permissions. Create a new key in Immich with all three and enter it.
- **Not reachable**: your server cannot get to Immich. Is it running? Is the address right? Is Immich really reachable from the internet? Try the address on a phone on mobile data, not on Wi-Fi.
- **Unexpected answer**: something answers at the address, but not like Immich. Usually another service sits in front of it, or the address does not point to Immich itself. Check the address; at that address Immich opens its sign-in page.

Nobody can read the key again: the page later shows only its last characters (**Key …1234**).

**Only parents can do this.** Other adults see whether a library is **Connected**, nothing more. **Disconnect** ends everything at once: the pictures disappear from the app, and your server no longer asks the library. In Immich you can also delete the key.

## Which pictures? {#album}

Under **Album** you choose **All photos** or a single album of your library.

::: warning Choose an album made for the wall
**Everyone in the family sees these photos**: the children, the wall display and so also visitors in the kitchen. With **All photos**, a picture may turn up that was not meant for everyone. Better create an album in Immich that you put together for the wall, and choose it here. WuselWall never shows videos, pictures in the trash or archived pictures.
:::

## The switches {#switches}

The **Photos** group has:

- **Slideshow on the wall**: whether the wall display shows pictures when nobody is using it (on at first)
- **Memories**: whether pictures of this day from earlier years appear on Today and for the children (on at first)

In the **Advanced** view (top right) two more appear:

- **Starts after**: how many minutes without a touch before the slideshow starts, from 2 to 60 minutes (5 at first)
- **Photos after a trip**: how many weeks after a trip its pictures show with the memories, from 1 to 12 weeks, or **Off** (4 weeks at first)

## The slideshow on the wall {#slideshow}

On the wall display and on a shared tablet showing the family view, the slideshow starts when nobody has touched the screen for the minutes you set. It does not start at night, nor while an appointment or a sheet is open.

- A new picture comes every 20 seconds, with a soft fade.
- The picture is **never cropped**: it sits whole on the screen, on a dark ground.
- At the bottom are the title ("3 years ago", the name of a trip) with the picture's date, and the time.
- **A touch** ends the slideshow and the week is back. The touch does not operate anything underneath.

First come the pictures of this day and of the latest trip, then random pictures from your library. If a picture cannot be loaded, the next one comes. If the library does not answer at all, the slideshow ends and starts again after the next waiting time.

<Shot name="photos-wall" alt="The wall display as a slideshow: one picture whole on the screen, with its title and date underneath and the time" wide />

More about the wall: [Wall display and children](/en/guide/wall#photos).

## Memories {#memories}

Pictures taken on this day in earlier years form one group per year: **1 year ago**, **5 years ago**. There are at most 12 pictures a year, up to 15 years back. On Today and on the children's home screen, the **Memories** card shows a few small pictures. A tap opens them large: swipe sideways for the next picture, and use the close button to go back. Nothing can be shared, downloaded or deleted.

If there is nothing for the day, there is no card.

If the parents set **Photos after a trip**, a trip's pictures also belong to the memories for that many weeks after it ended, on Today, for the children and in the slideshow. The trip's own page shows them too (see [Trips](/en/trips/#photos)).

## What happens to your pictures {#privacy}

- **Only your server talks to your library.** Phones and the wall display get the pictures from your server, never straight from the library.
- The library sees the internet address of your server and what is asked: a date or an album. **Nothing about who asks**: no names, no device, no account.
- **WuselWall stores no copy.** A picture sits in the app's memory only for a moment while it is shown.
- The API key is stored only on your server. No device can read it, not even yours.
- WuselWall never changes anything in the library. The key may only read and view.
