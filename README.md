# HelloOS 0.1

A from-scratch mobile OS: **mainline Linux kernel + Buildroot userspace + a Qt/QML shell**,
styled after Android 2.3. Every part of the UI is its own **.pkg**.

    packages/     one folder per package (becomes <name>.pkg)
      framework   library  HelloOS.UI  (Dialog, SafeImage, TitleBar)
      systemui    the UI: window, status bar, notification shade, soft keys, boot animation, error dialogs
      launcher    home screen + app drawer
      phone contacts messaging browser calculator clock gallery music settings   (apps)
    shell/        helloos-shell: tiny C++ host that unpacks .pkg files and loads systemui
    scripts/      pack.sh, dev.sh, build.sh, run-qemu.sh, fetch-assets.sh
    external/     Buildroot external tree (defconfig, kernel fragment, init script, package)

## The .pkg format
A `.pkg` is a plain tar archive. `manifest.json` must be at its root:

    { "id": "phone", "name": "Phone", "version": "0.1", "type": "app",
      "order": 10, "entry": "Phone.qml", "icon": "icon.png" }

`type`: `systemui` (exactly one), `launcher`, `app`, or `library` (needs `"module": "HelloOS.UI"`).
Apps show up in the launcher automatically. Add an app = add a folder in `packages/`.
Packs are unpacked to `/tmp/helloos` at boot (`HELLOOS_RUNTIME`).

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
    sudo apt install qtbase5-dev qtdeclarative5-dev cmake g++
    ./scripts/dev.sh

## Troubleshooting
- Black screen: `cat /var/log/helloos.log`.
- Exit code 2 = systemui.pkg missing/invalid; 3 = systemui QML failed to load (check framework.pkg).
- Mouse doesn't move: remove the QT_QPA_EVDEV_MOUSE_PARAMETERS line in S99helloos.

## Assets / licensing
Gingerbread drawables and Droid fonts are Apache-2.0, (c) The Android Open Source Project.
fetch-assets.sh saves the license text into the packages that contain them; ship it with any image you distribute.
