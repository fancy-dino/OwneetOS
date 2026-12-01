---
title: Complete user guide
subtitle: Everything your console can do, step by step
contents: Contents
version: For OwneetOS 0.1
back: owneetos.org
backtext: OwneetOS turns a PC into a game console you use with a controller, from the sofa: your Steam and GOG games, your own games for other consoles with the emulation program, your videos and music, and the streaming apps you choose.
licence: OwneetOS is free software, under the GNU General Public License 3.0 or later. Steam, GOG and the other names in this guide are trademarks of their owners and only say what works with OwneetOS; OwneetOS is not affiliated with them.
---

## Welcome

This guide shows everything OwneetOS can do: how to install it, how to find your way around the console, and how to
play, watch and listen. Every screen in it is a real screen of the console.

### All you need is a controller

You use the whole console with a controller, from the first start to the last game. The buttons are drawn as the console
draws them at the bottom of every screen: {A} chooses, {B} goes back, {LB} and {RB} move between the sections, and
{Home} (the controller's central button) always brings you back to the console.

> With a PlayStation or Nintendo controller the console draws that controller's own buttons: this guide uses the Xbox ones.

### How the console is made

The console has four sections, side by side in the top bar: **Home**, **Library**, **Apps** and **Settings**. {LB} and
{RB} go from one to the other. At the bottom of every screen the console tells you what each button does there.

## Before you start

### Requirements

| | Minimum | Recommended |
|---|---|---|
| Processor | 64-bit (x86-64) | 64-bit (x86-64) |
| Firmware | UEFI | UEFI |
| Memory | 4 GB RAM | 8 GB RAM |
| Graphics | any card | with Vulkan support |
| Storage | 32 GB | 32 GB + the space your games need |
| To install | a USB stick of 4 GB or more | a USB stick of 4 GB or more |
| Controller | Bluetooth, or with a cable | Bluetooth, or with a cable |

> Without Vulkan the console runs in its **reduced mode**: Home cannot open over a running game, so a short press of
> {Home} does nothing and holding it for 2 seconds closes the game; games that need Vulkan do not start.

Everything on the USB stick is erased when you write OwneetOS on it: make sure it is empty.

### Does your PC start in UEFI mode?

1. In Windows, open Start, type `msinfo32` and open **System Information**.
2. Find the line **BIOS Mode**. **UEFI**: your PC is suited to run OwneetOS. **Legacy**: the PC starts the old way; most
   PCs from 2012 on can switch to UEFI in their firmware settings (see "Start the PC from the stick"). A PC that cannot
   switch is not suited for OwneetOS.

> Installing erases the whole disk you choose, Windows included. Copy what you want to keep to another disk first.

## Installing OwneetOS

### Download OwneetOS

OwneetOS is one file, an **ISO image** of about 2 GB. Press **Download** at the top right of owneetos.org: the link
takes you to SourceForge, where the download starts. The file's name is like `owneetos-X.Y.Z-x86_64.iso`, where X, Y and
Z are the version number.

### Check the download

Two checks, for whoever wants them. They are not needed to install OwneetOS.

**Is the file complete?** From the same page download also `owneetos-X.Y.Z-x86_64.iso.sha256`, into the same folder
as the ISO, then work out the file's code:

- **Windows**: in that folder, open PowerShell and type `Get-FileHash owneetos-X.Y.Z-x86_64.iso`.
- **macOS**: in Terminal, in that folder, type `shasum -a 256 owneetos-X.Y.Z-x86_64.iso`.
- **Linux**: in a terminal, in that folder, type `sha256sum -c owneetos-X.Y.Z-x86_64.iso.sha256`: it must say **OK**.

On Windows and macOS open the `.sha256` file with a text editor: its long code must be the same as the one you got
(capital or small letters do not matter). If it is not, download the ISO again.

**Is it really ours?** You need GnuPG (on Windows, Gpg4win). Download also `owneetos-X.Y.Z-x86_64.iso.sig`, our
signature, and our public key `owneetos.asc` from owneetos.org, into the same folder. Import the key once with
`gpg --import owneetos.asc`, then check the signature with `gpg --verify owneetos-X.Y.Z-x86_64.iso.sig`. It must say
**Good signature from "OwneetOS Package Signing"**, with the primary key fingerprint
`B3BD F4E3 E477 2D3F 7E86 1A87 8D02 23BC EE51 456E`.

### Write the downloaded image

Everything on the stick is erased. You can use a free program, such as:

- **balenaEtcher** (Windows, macOS, Linux): choose the ISO, choose the stick, then Flash.
- **Ventoy** (Windows, Linux): install it on the stick once, then copy the ISO onto the stick like any file. The stick
  can keep other ISOs too.

### Start the PC from the stick

Plug the stick in, turn the PC on and press the boot menu key at once, a few times. Choose the USB stick: it shows its
name or its maker's (e.g. "USB HDD"). If it appears twice, choose the entry with "UEFI".

| Motherboard maker | Boot menu | Firmware settings |
|---|---|---|
| Acer | F12 (turn on "F12 Boot Menu" in the firmware first) | F2 (desktops: Del) |
| ASUS | Esc (laptops), F8 (desktops) | F2 or Del |
| Dell | F12 | F2 |
| HP | Esc, then F9 | Esc, then F10 |
| Lenovo | F12, or the Novo button | F2 (IdeaPad, Yoga), F1 (ThinkPad, desktops) |
| MSI | F11 | Del |
| Gigabyte | F12 | Del |
| ASRock | F11 | F2 or Del |
| Microsoft Surface | hold Volume down, press Power | hold Volume up, press Power |

Keys can change between models: the PC often shows them for a moment when it turns on. On laptops you may need Fn with
the F key.

**No key works?** From Windows: Settings → System → Recovery → Advanced startup → Restart now, then "Use a device" (the
stick), or Troubleshoot → Advanced options → UEFI Firmware Settings.

**In the firmware settings**, if the stick does not start or the PC is in Legacy:

- **Secure Boot: off.** Often under Security, Boot or Authentication. Some PCs let you change it only after setting a
  firmware (supervisor) password.
- **Legacy or CSM: off**, so the PC starts in UEFI.
- Save and exit, often with F10.

> With Secure Boot off, some Windows games with anti-cheat do not run: they need Secure Boot, and they do not run on
> OwneetOS.

### Try it first

The stick starts OwneetOS as it is, without installing: look around, try the controller and the network. Nothing is
written on the PC's disks, and nothing is kept when it turns off.

![Started from the stick: the strip at the top installs it.](user-guide-stick/01-live-home.png)

### Install with the controller

Choose **Install OwneetOS** on Home (or in Settings → System) and follow the screens: no keyboard, no mouse.

1. Choose the disk. Only the PC's internal disks are listed; Windows and encrypted disks are marked.
2. Everything on that disk is erased: the console asks you to say you understand.
3. Hold {A} for three seconds to start.
4. When it is done, remove the stick, then restart.

![Choosing the disk.](user-guide-stick/03-disks.png)

![Hold A for three seconds to start.](user-guide-stick/05-confirm-holding.png)

Dual boot is currently not supported.

## The first start

The console finds the controller, then asks for the language, the network and the time zone. Without internet choose
**Not now: set it up later**: games on disks and DRM-free games work without it.

![The language: the keyboard follows it.](user-guide-first-start/01-language.png)

![The network, for Steam, streaming and updates.](user-guide-first-start/03-network.png)

![The time zone.](user-guide-first-start/06-time-suggested.png)

To type a password or a name the console opens its own keyboard on the screen, used with the controller.

## Home

Home is where the console starts and where {Home} brings you back.

![Home.](user-guide-console/01-home.png)

### The game at the top

The big card at the top shows the game you played last, ready to start: **Play** starts it, **Details** shows how long
you played it, where it is and more. While a game or an app is open, the card shows it instead: **Resume** takes you back
to it, **Close** closes it.

### Recently played and all your games

Below the card are the games you played last, Steam and local games together. {A} starts a game, {X} shows its details,
{Menu} its options. **All games** at the end of the row opens the Library.

### Apps

On the right are your apps: Videos, Music, Steam and the streaming apps. With more than six apps the last place becomes
**All apps**, which opens the Apps section.

### Notifications

The bell in the top bar shows the notifications: a download that is ready, a disk plugged in, an update. {Y} on Home opens
their list.

### The quick menu

{B} on Home (and wherever there is nothing to go back to) opens the quick menu: **Power options** (sleep, restart, shut
down) and **Controls and features**, which shows what every button does.

![The quick menu.](user-guide-console/02-quick-menu.png)

## Library

The Library holds every game of your console: your Steam games and the games on your disks.

![The Library.](library/01-library.png)

### Finding a game

- {LT} and {RT} go through the filters: **All**, **Installed**, **Favorites**, **Steam** and **Local**.
- {Y} sorts the games: **Recently played**, **Name** or **Most played**.
- At the top right you see the disks and how much space is free. Press up from the first row and {A} to see them all.

![The disks and their free space.](apps-disks-sort/ads-03-disks-window.png)

### A game's details and options

{X} on a game shows its details: where it comes from, when you played it last and for how long, which disk it is on,
where its saves are. {Menu} shows its options: add it to your favorites, change its cover image, move it to another disk,
install or uninstall it, and more, depending on the game.

![A game's options.](home/06-options.png)

### Add games

**Add games**, the last place of the Library, explains every way to bring games to the console: the Steam store, and the
games folder on a disk.

## Games

### Steam games

Every game you own on Steam is in the Library, installed or not. {A} on a game that is not installed asks first, then
Steam downloads it; its cover and the notifications on Home show the progress, and a notification says when it is ready.
Uninstalling is in the game's options. Steam itself must be installed first (chapter "Apps").

While Steam is on screen, a short press of {Home} is Steam's own (its menu); hold it for a second to come back to the
console.

![Installing a Steam game.](library-steam/06-install-question.png)

### Games on a disk

Games without a store (DRM-free games, such as the ones from GOG) go in a folder called `Games` in the main folder of a disk or
USB stick, or on the console's own disk; the folder may also have its name in the console's language (`Giochi`,
`Spiele`, `Jeux`, `Juegos`). One folder per game, named after the game, with anything inside.

- **Ready-to-play games** start as they are, for Linux or for Windows. When the console cannot tell which file starts a
  game, it asks you once and remembers.
- **Games with an installer**: the console installs them by itself, in the background, after showing you the game's
  licence.
- A `cover.jpg` or `cover.png` in a game's folder becomes its cover.


### Windows games

Windows games run without Windows. The first time a Windows game is in the Library, the console downloads once what it
needs to run them (about 650 MB), when it is online; Settings → System shows the progress. Until then, a Windows game
says it needs that download.


### Your own emulators

OwneetOS comes with no emulator and no games, but it makes yours simple to use. In the main folder of a disk, beside the games
folder, make a folder called `Emulation` (or its name in the console's language). In it, one folder per console, named
as you like, with two folders inside: `Emulators` with the emulator, and `Games` with that console's games. Each game
then appears in the Library, and starts with its emulator.

When the console does not know how an emulator starts a game, the game's details let you choose it once for that
console. Use only programs you trust, and games you have the right to play.

![A game of your own emulator, with its details.](emulators/emu-02-details.png)

### The folder Other

A folder called `Other` (or its name in the console's language: `Altro`, `Sonstiges`, `Autres`, `Otro`) in the main folder of a
disk holds any files you want. OwneetOS does not handle its files by itself. The emulation program reads its system files
from the folder Other of the console's own disk.

### The controller as a mouse

Some windows are made for a mouse. With a game open, {Home} then **Resume with the pointer** turns the controller into a
mouse: the left stick moves the pointer, {A} clicks, and you can type text with the on-screen keyboard. It turns off by
itself when another window takes the screen.

![Resume with the pointer.](pointer/02-pointer-button.png)

## Apps

The Apps section holds every app of your console: Videos and Music, Steam, the streaming apps and the emulation program.
Reach it with {LB} and {RB}, or with **All apps** on the home screen.

![The Apps section: every app, its filters, the disks and how the apps are sorted.](apps-disks-sort/ads-01-section.png)

### Finding an app

- {LT} and {RT} go through the filters: **All**, **Games**, **Media**, **Local** (they work without the internet) and
  **Online**. Each one shows how many apps it has.
- {Y} sorts the apps: **Default order**, **Name** or **Most used**. The console remembers your choice.
- At the top right you see the disks and how much space is free. Press up from the first row and {A} to see them all.

![{Y} sorts the apps.](apps-disks-sort/ads-04-sort-window.png)

### Installing an app

An app that is not installed yet is dimmed, with a download mark. Choose it with {A}: the console tells you how much space
it takes and what it needs, then **Install**. The tile shows the progress; when it is done, the app is ready.

![Installing Steam: its space and what it needs.](steam-optional/so-03-install-window.png)

Protected videos (in some streaming apps) need Google's Widevine: the console asks you to accept Google's terms the first
time you open one of those apps.

### Opening and closing apps

{A} opens an app. An app that is open has a green dot on its tile, and {A} takes you back to it. To come back to the
console from an app, press {Home}; in Steam and in the emulation program press it for a second (a short press opens their
own menu). Inside the streaming apps, {View} shows what every button does there.

{Menu} on the tile of the open app shows its options: **Resume**, **Close** and, for the apps you installed, **Remove**.
Closing asks first, with **Cancel** selected, because whatever is playing stops.

![The options of the open app.](open-app-options/oa-04-tile-options.png)

### Steam

A new console has no Steam: install it from its tile like any other app. At its first start Steam downloads its own files
(about 2.5 GB), so it needs the internet.

To remove it, close Steam first, then {Menu} on its tile and **Remove**:

- **Remove, keep the games** keeps your games, your saves and your sign-in: install Steam again and you find everything.
- **Remove the games too** asks once more, with how many games and how much space: it deletes the games on every disk
  connected, and the saves that are not in Steam's cloud.

![Removing Steam: keep the games, or remove them too.](steam-optional/so-07-remove-window.png)

### The emulation program

**Emulation** is an app with its own interface, for your own games for other consoles. Install it from its tile; it
finds your games on the disks. In a game, a short press of {Home} opens its menu (saves, options, quit), and holding it for
a second comes back to the console.

## Videos and Music

**Videos** and **Music** play the files on your disks and USB sticks: put them in a folder called `Videos` or `Music` in
the main folder of a disk (or `Video`, `Movies`, `Film`, `Musica`, `Songs` and their names in the other languages). Everything
inside counts, sub-folders included.

### Videos

Videos shows the folders as they are, with their pictures. **Continue watching** at the top brings back the videos you
started: {A} goes on from where you stopped, and the options start them from the beginning.

![Videos.](media/02-videos-top.png)

### Music

Music has two views: **by folder**, as on the disk, and **by artist and album**, made from the songs' own details.

![Music by artist.](media/13-artists.png)

### The player

| Button | In the player |
|---|---|
| {A} | Pause / play |
| D-pad left / right | Back / forward 10 seconds |
| {LT} {RT} | Previous / next video or song |
| {X} | The next audio language |
| {Menu} | Subtitles: off, then each language |
| {Y} | Play the next video by itself, on or off |
| {B} | Back to the list (the position is kept) |
| {View} | What every button does |

The audio and subtitles you choose become the preferred ones for every video. {Home} brings you to the console while the
music goes on; the card at the top of Home shows what is playing.

![Home while a video plays.](media-player/03-home-hero.png)

## Disks and USB sticks

The console uses every disk and USB stick you plug in: their games, videos and music appear by themselves.

### Plugging in a disk with games

When you plug in a USB disk with games (or videos, music, or a folder Other), the console asks: **Play from here**, or
**Copy to the console**. Copying lets you choose what to copy and whether to remove the original from the USB disk once
its copy is checked; then you choose the disk to copy to. Files with the same names ask once: keep both, or replace them.

![A USB disk with games.](emulators-move/emum-12-plugged.png)

![What to copy, and what to remove from the USB disk.](emulators-move/emum-13-what-to-copy.png)

### Moving a game to another disk

{Menu} on a game, then **Move to another disk**: the copy is checked before the original goes. A copy goes on behind its
window: {Home} lets you use the console meanwhile.

![Moving a game.](emulators-move/emum-02-disks.png)

### Preparing a disk for games

Settings → Storage → **Prepare for games** turns a disk into a disk for the console: everything on it is erased, then
the console uses it for games and media, and Windows and Mac no longer read it.

### File manager

Settings → Advanced → **File manager** shows the files on the disks: the games' folders, their saves, the folders Other.
You can delete what is not needed; the console asks first.

![The file manager.](file-manager/02-places.png)

### Remove a disk safely

Before unplugging a USB disk or stick, go to Settings → Advanced → **Remove a disk safely** and choose it: a notification
says when you can unplug it. A disk with one of its games open, or with a copy going on, can be removed once they end.

![Remove a disk safely.](remove-disk/rd-02-which-disk.png)

## Settings

Settings has one page per subject: choose it on the left, then its settings on the right.

### Network

Wi-Fi networks nearby, with their signal; choose one and type its password with the on-screen keyboard. A network cable
works by itself.

![Network.](user-guide-settings/01-network.png)

### Controllers and Bluetooth

The controllers connected, with their battery. **Pair a new controller** adds a Bluetooth controller: put it in pairing
mode first.

![Controllers and Bluetooth.](user-guide-settings/02-controllers.png)

### Sound

Where the sound goes, its volume, and the console's own sounds.

### Display

The screen the console uses when there are several, its resolution, its refresh rate and its brightness. A change asks
you to keep it: without an answer, the previous setting comes back.

![Display.](user-guide-settings/04-display.png)

### Appearance

The color palette, the text size, the buttons drawn in the prompts (Xbox, PlayStation, Nintendo, or automatic) and
fewer animations.

![Appearance.](user-guide-settings/05-appearance.png)

### Language

The console's language, the keyboard layout, the time zone and the date and time.

### Storage

The disks of the console, and **Prepare for games** (chapter "Disks and USB sticks").

### System

The OwneetOS version, the updates (chapter "Updates"), the power options, Windows games, and the credits and licences.

### Advanced

The file manager and **Remove a disk safely** (chapter "Disks and USB sticks").

## Updates

### Updating OwneetOS

The console checks for updates by itself and tells you; you install them in Settings → System when you want:
**Download and install**, then **Restart now**. **What's new** tells you what changes.

![An update is available.](system-update/03-available.png)

### If an update does not work

If the console does not start well after an update, it goes back to the previous version by itself and tells you.

### Going back

**Go back to the previous version** brings back the version you had before the last update. **Other versions** lets you
go back to any published version. Your games, saves and profiles stay as they are: they do not go back.

![Choosing another version.](system-update-versions/03-list.png)

## Problems and answers

### The stick is not in the boot menu

Try another USB port (on a desktop, one at the back); turn off Fast Boot and switch Legacy / CSM to UEFI in the firmware
settings; as a last resort, write the stick again.

### A message about Secure Boot or a security violation

Secure Boot is still on: turn it off in the firmware settings (chapter "Installing OwneetOS").

### The PC goes straight to Windows

Press the key earlier and more times, or use Windows' Advanced startup.

### A black screen after the logo

On a desktop with a graphics card, plug the screen into the card, not into the motherboard; then wait a minute.

### The installer does not list my disk

It lists only the PC's internal disks of 32 GB or more: never USB disks.

### Something else

Tell us on GitHub: github.com/fancy-dino/OwneetOS/issues.
