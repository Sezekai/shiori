# Shiori 1.6.2

Moves Shiori to update kit 1.3 (app-standards/updates). Nothing else in the app changes.

- If an update can't be installed, it stays downloaded and ready to try again. The shared updater now does this itself, so Shiori's own workaround from 1.6.1 is gone. On the PC and the phone you still see why it failed, and Shiori stays open.

---

# Shiori 1.6.1

Moves Shiori to update kit 1.2 (app-standards/updates). Nothing else in the app changes.

## Updates
- **Restart now** starts the install first, and Shiori only closes once it has started. If it can't start, Shiori stays open with your place and anything running untouched, shows why, and keeps the downloaded update ready to try again (or open the download page).
- **When I quit Shiori**: the update goes in as Shiori closes; if it can't, the reason is written to the log.
- **Phone:** if Android's installer can't open, Shiori says why and keeps the update ready.
- A new version is only offered once its file for your device (Windows or phone) is on GitHub, so Update never fails because a file isn't there yet.
- The tidy-up a minute after start-up no longer clears an update you've started downloading.

---

# Shiori 1.6.0

**This is the last version you need to install by hand.** From now on, press **Update** and Shiori does the rest.

## Updates from inside the app (PC and phone)
- A few seconds after Shiori opens (and twice a day while it runs), it checks GitHub. When there's a newer version you see it at the top, in the status bar ("Update to x.y.z"), and in **Settings → About** on the PC or **More → About** on the phone.
- **Update** shows the new version, its size and what's new. Then it downloads with a progress bar, %, MB done of MB total, speed, time elapsed and time left, and **Stop**.
- The download is checked: the size must match exactly, the fingerprint must match GitHub's, every file must unzip, and the new version must say it's the version asked for.
- **PC:** choose **Restart now** or **When I quit Shiori**. Shiori closes, the new version goes in place of the `App` folder, and Shiori opens again. Your library, history, settings and covers aren't touched. If anything goes wrong, the old version is put back and Shiori tells you why the next time it opens.
- **Phone:** the APK downloads, then Android's installer opens. The first time, Android asks you to allow installing from Shiori.
- After an update Shiori says "Updated to x.y.z".
- No "Windows protected your PC" warning: Shiori downloads the file itself.

## Tether
- Shiori can now be updated from Tether on the phone: its tile shows "Update: x.y.z", and Tether closes Shiori properly, swaps it in and reopens it if it was open.
- `Shiori.exe --quit` closes a running Shiori properly (saving everything); with nothing running it does nothing.

This time: PC, replace the `App` folder with the new one. Phone, install the new APK over the old one.

---

# Shiori 1.5.0

## Update checker (PC and phone)
- **Your version** shows in the status bar on the PC (click it to check again), and in More on the phone.
- **At startup** Shiori asks GitHub whether a newer version is out. If there is one, a banner appears (at the top on the PC, above the tabs on the phone) with an **Update** button. The status bar also turns into "Update to x.y.z".
- **Update** opens the release's download page in your browser, so you download and install it yourself. Nothing is downloaded or installed automatically.
- PC Settings has a new **Updates** section: your version, the newest, Check now, and a link to all releases. The banner's × hides it until the next start.

PC: replace the `App` folder with the new one. Phone: install the new APK over the old one.

---

# Shiori 1.4.0

## Look
- **New logo:** a light bookmark on crimson, so Shiori no longer looks like your other (green) apps. The window, taskbar, phone and sidebar all use it.
- **Saved pages** is centred, with a bigger heading, space at the top and between the parts.
- **Settings** is split into sections (Library sections, Reader, Library, Phone, Storage, Reset) listed on the left, centred, with space at the top.

## Lists
- Column headings and the rows under them line up exactly, everything is left-aligned, and a thin line separates the columns. The cover sits inside the first column, so there's no empty gap on the left.

## Scrolling (from Sable)
- Mouse-wheel scrolling glides like a web browser instead of jumping, and lands on whole screen pixels so covers don't shimmer.
- Titles passing under a still pointer don't light up while you scroll.

## Grid
- Small covers sit closer together, and drop the artist line.
- A row whose titles all fit on one line is shorter.

## Library
- Right-click menus open instantly, with no animation, shorter rows and icons.
- Middle-clicking the title already showing in the details panel closes the panel.

## Reader
- The title bar stays at the top (except in full screen), with the window buttons. Drag it to move the window, double-click to maximise.
- The icons at the top right are all the same, larger size.
- "Loading pages" no longer bounces up and down on big books. Pages let go of to save memory stay counted, and aren't read over and over.
- Right-click a page to save it. With two pages showing you choose: left, right, or both as one image.

## Also from Sable
- Closing is instant: the window goes straight away and everything is saved behind it. A page you were reading is recorded as you close.
- **Ctrl+W** closes Shiori.

PC: replace the `App` folder with the new one. Phone: install the new APK over the old one.

---

# Shiori 1.3.1

The phone app is now signed with Shiori's own key, so every future version installs over the last one and keeps your downloads and settings. **Install this one rather than 1.3.0.** If you already installed 1.3.0, uninstall it first (once only); the library and covers come back on the next sync.

---

# Shiori 1.3.0: the phone app

This release adds **Shiori for Android** (`Shiori-v1.3.0-android.apk`) alongside the Windows app.

## Setting it up
1. On the PC: Settings → **Phone** → tick **Let the phone app connect**. Windows may ask to let Shiori through the firewall: allow it on private networks.
2. Install the APK on the phone and open it. It finds the PC on your WiFi.
3. Press **Pair a phone** on the PC and type the 6-digit code on the phone. The first sync brings over the library, history and every cover.

## On the phone
- The same three sections, series, comics folders, search, filters and sorts, ratings, favourites, tags, mark read, long-press to tick several.
- **Read from the PC over WiFi.** All of a title's pages load in the background as soon as you open it, nearest first.
- **Downloads** to read anywhere, with a progress bar, %, speed, time taken and time left. CBR files are repacked as CBZ by the PC; your files aren't changed. Phone storage or SD card.
- **Offline:** the library, covers, history and stats are always on the phone. Reading done offline goes to the PC when you're back on the WiFi.
- **Reader:** all three directions plus a continuous strip, tap zones, swipe, volume keys, pinch and double-tap zoom, two pages side by side when unfolded, split wide pages, next chapter.
- **Save page** saves on the PC from the original file, or waits until you're connected. Duplicates from the same chapter ask first.
- **App lock** with fingerprint, face or PIN, and an option to hide Shiori in recent apps.
- **Storage** page showing what covers, downloads and data use.

## On the PC
- Settings → Phone: switch the connection on, pair phones, see which are connected, remove them, and an option to shrink very large pages when streaming.
- Reading from the phone shows in History marked "Phone", and counts in the stats.
