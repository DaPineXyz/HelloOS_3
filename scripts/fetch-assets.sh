#!/bin/bash
# Pulls Android 2.3 (Gingerbread) status-bar icons, app icons and Droid Sans from the AOSP
# mirror on GitHub into the matching packages/ folders:
#   packages/systemui/assets/   status bar + notification icons, fonts
#   packages/<app>/icon.png     each app's launcher icon
# All files are Apache-2.0, (c) The Android Open Source Project; keep the license with them.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
P="$ROOT/packages"; A="$P/systemui/assets"; TMP="$(mktemp -d)"; GH=https://github.com/aosp-mirror
mkdir -p "$A/fonts"

clone() { # repo branch-or-tag [sparse paths...]
  git clone -q --depth 1 --branch "$2" ${3:+--filter=blob:none --sparse} "$GH/$1.git" "$TMP/$1"
  [ -n "$3" ] && ( cd "$TMP/$1" && git sparse-checkout set "${@:3}" ) || true
}
get() { cp "$1" "$2" 2>/dev/null || echo "  (missing: $1)"; }

TAG=android-2.3.7_r1
FBTAG=android-2.3.6_r1     # UI art (dialogs, soft keys, shade) comes from 2.3.6
clone platform_frameworks_base $FBTAG core/res/res/drawable-hdpi data/fonts packages/SystemUI/res
FB="$TMP/platform_frameworks_base"
# signal bars are our own stat_sys_signal_*.svg now; only the Wi-Fi PNGs and the signal null/flightmode PNGs still come from AOSP
cp "$FB"/packages/SystemUI/res/drawable-hdpi/stat_sys_wifi_signal*.png "$FB"/packages/SystemUI/res/drawable-hdpi/stat_sys_signal_{null,flightmode}.png "$A/" 2>/dev/null || true
# battery: no level PNGs - the status bar uses stat_sys_battery_{perimeter,bolt,under_5}.svg (dual-tone, see BatteryIcon.qml)
cp "$FB"/core/res/res/drawable-hdpi/stat_notify_*.png "$A/"
cp "$FB"/data/fonts/DroidSans*.ttf "$A/fonts/"
python3 "$ROOT/scripts/strip9.py" "$FB" "$P"     # dialog frame/buttons, soft-key bar, shade, title bar (needs Pillow)

for r in Phone Contacts Browser Settings Mms; do clone platform_packages_apps_$r $TAG; done
clone platform_packages_apps_Calculator gingerbread-release
S="$TMP/platform_packages_apps_"
get ${S}Phone/res/drawable-hdpi/ic_launcher_phone.png            "$P/phone/icon.png"
get ${S}Contacts/res/drawable-hdpi/ic_launcher_contacts.png      "$P/contacts/icon.png"
get ${S}Browser/res/drawable-hdpi/ic_launcher_browser.png        "$P/browser/icon.png"
get ${S}Settings/res/drawable-hdpi/ic_launcher_settings.png      "$P/settings/icon.png"
get ${S}Mms/res/drawable-hdpi/ic_launcher_smsmms.png             "$P/messaging/icon.png"
get ${S}Mms/res/drawable-hdpi/ic_launcher_gallery.png            "$P/gallery/icon.png"
get ${S}Mms/res/drawable-hdpi/ic_launcher_musicplayer_2.png      "$P/music/icon.png"
get ${S}Calculator/res/drawable-hdpi/icon.png                    "$P/calculator/icon.png"
# Clock: no Gingerbread repo on the mirror -> packages/clock has no icon.png and
# manifest.json declares none, so HelloOS shows an error dialog for it (by design).

curl -sL https://www.apache.org/licenses/LICENSE-2.0.txt -o "$A/LICENSE-APACHE-2.0.txt"
for d in phone contacts browser settings messaging gallery music calculator; do cp "$A/LICENSE-APACHE-2.0.txt" "$P/$d/"; done
rm -rf "$TMP"; echo "Assets ready in $P"
