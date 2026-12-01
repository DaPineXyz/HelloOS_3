#!/usr/bin/env python3
"""Copies the Android 2.3.6 dialog / soft-key bar / shade / title bar art into the packages.
9-patch (.9.png) files get their 1px marker border cut off (HelloOS uses BorderImage with the
margins written in the QML). Needs Pillow:  pip install pillow
usage: strip9.py <platform_frameworks_base checkout> <packages dir>"""
import sys, os
from PIL import Image
FB = os.path.join(sys.argv[1], "core/res/res/drawable-hdpi/")
SU = os.path.join(sys.argv[1], "packages/SystemUI/res/drawable-hdpi/")
P = sys.argv[2]

def strip(src, dst):
    im = Image.open(src).convert("RGBA"); w, h = im.size
    im.crop((1, 1, w - 1, h - 1)).save(dst)
def copy(src, dst): Image.open(src).save(dst)

fw, su = os.path.join(P, "framework/assets/"), os.path.join(P, "systemui/assets/")
os.makedirs(fw, exist_ok=True); os.makedirs(su, exist_ok=True)
for n in ["popup_full_dark", "btn_default_normal", "btn_default_pressed", "dialog_divider_horizontal_light", "divider_horizontal_dark_opaque", "title_bar_tall"]:
    strip(FB + n + ".9.png", fw + n + ".png")
for n in ["ic_dialog_alert", "ic_dialog_info"]: copy(FB + n + ".png", fw + n + ".png")
for n in ["ic_menu_back", "ic_menu_home", "ic_menu_more"]: copy(FB + n + ".png", su + n + ".png")
strip(FB + "keyboard_background.9.png", su + "navbar_background.png")   # darkest bar art in 2.3.6 (it has no on-screen nav bar)
copy(SU + "shade_bg.png", su + "shade_bg.png")
for n in ["statusbar_background", "shade_header_background", "shade_handlebar", "status_bar_item_background_normal",
          "status_bar_item_background_pressed", "btn_default_small_normal", "btn_default_small_pressed"]:
    strip(SU + n + ".9.png", su + n + ".png")
print("2.3.6 UI art ready")
