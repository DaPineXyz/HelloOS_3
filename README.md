# HelloOS 0.1

A from-scratch mobile OS: **mainline Linux kernel + Buildroot userspace + a Qt/QML shell**,
styled after Android 2.3. Every part of the UI is its own **.pkg**.

    packages/     one folder per package (becomes <name>.pkg)
      framework   library  HelloOS.UI  (Dialog, SafeImage, TitleBar)
      systemui    the UI: window, status bar, notification shade, soft keys, boot animation, error dialogs
      launcher    home screen + app drawer
      phone contacts messaging browser calculator clock gallery music settings   (apps)
    shell/        helloos-shell: tiny C++ host that unpacks .pkg files and loads systemui
    bootanim/     boot_anim.zip (committed) + its source: info.xml, part0/, boot.wav
    scripts/      pack.sh, dev.sh, build.sh, run-qemu.sh, fetch-assets.sh
    external/     Buildroot external tree (defconfig, kernel fragment, init script, package)

## The .pkg format
A `.pkg` is a plain tar archive. `manifest.json` must be at its root:

    { "id": "phone", "name": "Phone", "version": "0.1", "type": "app",
      "order": 10, "entry": "Phone.qml", "icon": "icon.png" }

`type`: `systemui` (exactly one), `launcher`, `app`, or `library` (needs `"module": "HelloOS.UI"`).
Apps show up in the launcher automatically. Add an app = add a folder in `packages/`.
Packs are unpacked to `/tmp/helloos` at boot (`HELLOOS_RUNTIME`).

## Where shared code and styles go
Code and styles do not have to live in one file. Anything reusable goes into the framework (`packages/framework/`, imported as `HelloOS.UI`):
`Style.qml` (singleton: `Style.accent`, `Style.rowHeight`, ...), components such as `TextButton`, `SafeImage`, `ThemedImage`, `AppIconImage`, `UiSound`, and
JavaScript such as `WebUtil.js` (`WebUtil.resolve(...)`). Register each new file in `framework/qmldir`. Big screens are split the same way: SystemUI has
`NavBar.qml`, `ControlPanel.qml`, `RecentsView.qml`, `LockScreen.qml`; Settings has `AboutPage.qml` and `AppsPage.qml`.

## Bootable ISO (x86_64)
The x86_64 build also produces `helloos-x86_64.iso` (isolinux, BIOS; hybrid, so it also boots from a USB stick when written with `dd` or Rufus in DD mode).
The whole system runs from RAM (initrd), so give the VM at least 1-2 GB. Try it: `./scripts/run-qemu.sh x86_64 iso` (or attach the ISO to VirtualBox/VMware/virt-manager as a BIOS machine).
The kernel only has VM-style graphics (Bochs/VESA framebuffer, `vga=0x317`): it is meant for QEMU and VMs, not guaranteed on real hardware.
In GitHub Actions, a manual run gives the ISO inside an artifact (GitHub zips artifacts); pushing a `v*` tag attaches the plain `.iso` to a Release.

## System UI notes
- **Default app icon:** an app without an icon (or an unreadable one) shows `framework/assets/def_icon.png` via `AppIconImage`; no dialog.
- **Theming:** the nav bar icons are recoloured with `ThemedImage` (shell image provider `image://tint/`, no shaders). An app opts into
  black icons with `property bool lightScreen: true` on its root item (white screen); the default is white icons.
- **Bars:** the status bar is fully black (100% opaque) and its icons are drawn as-is, not recoloured; the nav bar is black at 35% opacity over a backdrop that is white for light apps, black otherwise, and its icons are themed.
- **Wi-Fi / signal:** `hw.wifiLevel()` (sysfs + /proc/net/wireless, hidden when not connected) and `hw.signalLevel()` (ModemManager `mmcli`,
  "null" icon when there is no modem or reading). The modem path is untested on real hardware.
- **DevTest** (`packages/devtest`): developer app that pins what the status bar shows: battery level, unplugged / charging / no battery, Wi-Fi level,
  signal level, "connected" vs plain icon art. It also fires test events (notification, lock screen, incoming call, error dialog). The overrides live in
  `Main.qml` (`devOverride`), so they survive closing the app and reset on reboot; "Auto" / "Reset all overrides" go back to the real hardware values.
  SystemUI hooks the app up through its `devTest` property, `dev` property and `devCommand()` signal.
- **Recents:** nav bar's third key. Cards show the app icon + name over a snapshot; tap to open, swipe to dismiss. Apps can handle Back
  themselves with `function handleBack()` (return true when consumed), e.g. Settings → About phone.
- **Lock screen** is part of SystemUI (`systemui/LockScreen.qml`, PNGs in `systemui/assets/`; text button). It shows after boot and on the power key (`L` in dev).
- **In-call UI:** its own package `incallui.pkg` (type `incallui`) with its own PNGs and text buttons. `win.showCall(number, incoming)` opens the call UI; `Hardware` has
  `incomingCall(number)` / `callEnded()` signals for a modem backend to emit (not wired yet, so no real calls trigger it).
- **UI sounds:** `framework/audio/ui/{lock,unlock,charge}.wav`, played through `UiSound` (`sounds.play("unlock")`). Lock = power key / `L` (not the lock at the end of boot), unlock, and plugging in the charger. They are synthetic placeholders: replace the WAVs with your own.
- **Open animation:** every app launch plays the same window animation, also when another app is already open (recents, auto-launch).
- **Unlock animation:** the lock screen slides up and fades, revealing the home screen.
- **Control panel + notifications:** one pull-down. Wi-Fi / Bluetooth / Airplane tiles use `rfkill` (util-linux, in the defconfigs) and the brightness slider
  uses `/sys/class/backlight`; tiles show "Unavailable" and the slider is hidden when the device has no such hardware.
- **Browser:** fetches pages with XMLHttpRequest and shows them as rich text (no JavaScript, no images yet: alt text is shown). Address bar, Back/Next/Reload, links,
  search by typing words (DuckDuckGo HTML). HTTPS needs OpenSSL + CA certificates (in the defconfigs). Needs a keyboard (there is no on-screen keyboard yet).
- **Settings → All apps:** lists every installed app package.
- **Console auto-login:** `BR2_TARGET_GENERIC_GETTY_OPTIONS="-n -l /bin/sh"` makes the serial console open a root shell without asking for a login.
- **About phone:** "Firmware Version" (from systemui's manifest) and firmware codename PROJECTNECTAR.

## Boot animation (boot_anim.zip)
`boot_anim.zip` holds `info.xml`, one folder of PNG frames per part (`part0`, `part1`, ...) and optional sounds:

    <bootanimation width="480" height="800" fps="30" background="#000000">
      <part dir="part0" count="1" pause="0">
        <s file="boot.wav"/>          <!-- s = sound: plays ONE time when this part starts -->
      </part>
      <part dir="part1" count="0" pause="0"/>   <!-- count 0 = loop until the system is ready -->
    </bootanimation>

Frames play in natural name order. `pause` = frames to wait after the part. An `<s>` directly under
`<bootanimation>` plays once at the very start. Sound files are looked up in the zip root, then in the part folder;
they must be uncompressed PCM **.wav** (QtMultimedia `SoundEffect`). The animation ends when every finite part has
finished **and** the launcher is up, then fades out.
Search order: `$HELLOOS_BOOTANIM`, `/usr/share/helloos/boot_anim.zip` (`<pkgdir>/../`), `<pkgdir>/boot_anim.zip`.
**No boot_anim.zip found** -> `logo_fallback.png` (from systemui.pkg) is drawn for 2 s / until ready. A zip that exists but is
broken (bad info.xml, missing part folder or sound) raises an error dialog and also falls back.
The shipped animation is a single PNG (`bootanim/part0/0000.png`) held for at least 2 s (`count="60"` at 30 fps). The zip is a
committed file, `bootanim/boot_anim.zip`: nothing is generated at build time and Buildroot just installs it. To change it, edit
`bootanim/` and re-zip it **stored** (`cd bootanim && rm -f boot_anim.zip && zip -0 -r boot_anim.zip info.xml boot.wav part*`).
No audio device? The animation still plays; the sound is skipped.
QEMU x86_64 has an HDA sound card: `HELLOOS_AUDIO=pa ./scripts/run-qemu.sh` to hear it (default is silent).

## Android 2.3.6 look
Dialog frame/buttons/icons, the soft-key bar and its Back/Home/Menu icons, the status bar background, the
notification shade and the app title bar are PNGs from Android 2.3.6 (`scripts/strip9.py` regenerates them).
`SafePatch` is the stretchable-PNG version of `SafeImage` (same missing-file dialog).
Animations (SystemUI `Main.qml`): opening an app shrinks and fades out the home content, an empty window frame grows in
from the middle, then the app loads; closing is the fast reverse. Dialogs use 2.3.6's dialog_enter/exit.
Clearing notifications slides and fades the rows out to the right.

## Error dialogs instead of fake drawings
Nothing is drawn by code as a stand-in. If a resource is missing, its slot stays empty and a dialog appears:
- icon/image missing or not declared (`SafeImage`): "Missing resource"
- call with no modem: "No modem found"; /proc/version unreadable; app/package missing or crashing; bad .pkg
The battery icon is the classic set: `stat_sys_battery_0..100.png` (steps of 5) and, while charging below 100%, the `stat_sys_battery_charge_anim0-5.png` frames
looping every 500 ms from the current level up to full. They are multicolour and not themed (neither is anything else in the status bar). The status bar is fully black.
No battery under `/sys/class/power_supply` is not an error: the status bar shows a plug-with-cable icon
(`stat_sys_battery_plugged_no_battery.png`), meaning "no battery, running on external power".
Any package can raise one: `pkgs.reportError("unique-key", "Title", "Message")`
(same key = shown once per boot; `""` = always show). Dialogs wait for the boot animation to finish.
Clock has no icon yet, so it shows a dialog until you add `packages/clock/icon.png` and `"icon"` in its manifest.

## Build (Linux host, ~20 GB disk, 1-2 h first time)
    sudo apt install build-essential git wget cpio unzip rsync bc libncurses-dev file python3 qemu-system-x86 qemu-system-arm
    ./scripts/fetch-assets.sh     # optional: re-download Android 2.3 icons + Droid Sans
    ./scripts/build.sh            # x86_64 (QEMU)
    ./scripts/run-qemu.sh
    ./scripts/build.sh arm32      # 32-bit ARM (QEMU virt, Cortex-A15)
    ./scripts/run-qemu.sh arm32
After changing packages/ or shell/: `make -C buildroot O=../out-<target> helloos-rebuild` (target = x86_64 or arm32).
QEMU has no battery, so you will see the plug icon there.
The arm32 target is for QEMU's `virt` machine; real boards need their own kernel config + device tree (see `external/board/`).

## Build on GitHub
Push the repo, then Actions -> "Build HelloOS" -> Run workflow (`.github/workflows/build.yml`). The quick `check` job packs
the .pkg files and compiles the shell; the `image` job builds the full image and uploads it as an artifact.

## Try on a desktop first
    sudo apt install qtbase5-dev qtdeclarative5-dev qtmultimedia5-dev qml-module-qtmultimedia libqt5svg5-dev zlib1g-dev cmake g++
    ./scripts/dev.sh

## Troubleshooting
- Black screen: `cat /var/log/helloos.log`.
- Exit code 2 = systemui.pkg missing/invalid; 3 = systemui QML failed to load (check framework.pkg).
- Mouse doesn't move: remove the QT_QPA_EVDEV_MOUSE_PARAMETERS line in S99helloos.

## Assets / licensing
Gingerbread drawables and Droid fonts are Apache-2.0, (c) The Android Open Source Project.
fetch-assets.sh saves the license text into the packages that contain them; ship it with any image you distribute.
