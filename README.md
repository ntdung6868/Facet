<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Facet" width="112" height="112">
</p>

<h1 align="center">Facet</h1>

<p align="center">
  <a href="https://github.com/huami1314/Facet/releases/latest"><img src="https://img.shields.io/badge/version-0.1.5-blue" alt="Version"></a>
  <a href="#download"><img src="https://img.shields.io/badge/iOS-16.0%E2%80%9327.3%20RC-black?logo=apple" alt="Platform"></a>
  <a href="https://github.com/huami1314/Facet"><img src="https://img.shields.io/badge/Swift-SwiftUI-orange?logo=swift" alt="SwiftUI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-blue" alt="License"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_ZH-CN.md">简体中文</a>
</p>

An iOS customization utility for Wallet card artwork, status bar overrides, global preferences, and call recording tones. Developed by [huamidev](https://github.com/huami1314).

## Features

| Category | Tools |
| --- | --- |
| Wallet Card Face | Browse Wallet passes, card detail page, interactive drag & pinch-to-zoom crop (`1536×969`), automatic backup, backup history & one-tap restore |
| Lock Screen | Wallpaper editor, saved designs, message profiles for supervised devices, and system keypad artwork import, backup and restore |
| Custom App Icons | Replace Home Screen app icons with square drag/zoom crop, auto-hide original apps in place, single or full layout restore |
| Status Bar | Carrier name (dual-SIM), cellular bars, clock text, battery percentage, Wi-Fi bars, restore original |
| Global Preferences | Status bar build version, freeze Clock icon second hand, Metal performance HUD, accessory developer mode |
| Call Recording Tones | Silence call recording start/stop disclosure tones, automatic backup & restore |
| Refresh SpringBoard | Built-in NeoSpring respring |
| Diagnostics & Languages | Built-in log viewer; English, Simplified Chinese, Traditional Chinese, plus Vietnamese for the Lock Screen editor |

### Lock Screen

Open **Tools → Lock Screen**. **Keypad artwork** opens first, with a theme preview and the import, check and apply actions together. **Wallpaper** remains a separate mode.

#### Wallpaper text and the system Footnote

**Direct editing of the system Lock Screen Footnote is unavailable with the current access method.** Its known `SharedDeviceConfiguration.plist` target is under `/var/containers/Shared/SystemGroup`, outside [hotd0g's documented supported mobile roots](https://github.com/lostfnm/hotd0g). Finding the file in another file manager does not grant Facet access to it. The [path used by Nugget](https://github.com/leminlimez/Nugget/blob/main/src/tweaks/basic_plist_locations.py) is a reference for investigation, not a verified writable target on iOS 27.3 RC.

In **Wallpaper**, choose a color palette or photo, enter an optional public message, adjust its position, and export a PNG. The message is drawn into that image. Save the image and select it in **Settings → Wallpaper**. Preview clocks and keypad buttons are excluded from the PNG. To remove the image text, switch wallpapers or export a new image with an empty message.

For supervised devices, **Export footnote profile** creates an unsigned, text-only [Apple Lock Screen Message profile](https://developer.apple.com/documentation/devicemanagement/lockscreenmessage). This route requires device supervision. Review the profile with the device administrator before installation; iOS permits one such payload. Exporting a profile does not install it, and resetting the editor does not remove an installed profile.

#### System keypad artwork

**Import keypad theme** accepts ZIP or ZIP-based `.passthm` archives containing a complete 0–9 image set, including TelephonyUI filenames such as `en-2-A B C--white.png`. The importer checks the archive contents after selection. You can preview the artwork and save it in the local theme library. The preview does not accept passcodes.

The selected file is handed directly to a persistent import session. Reading, validation, the ten-key result and errors remain visible after Files closes. The editor shows the selected theme and the app version/build, so an imported theme is distinguishable from a system apply operation. Native cache inspection uses filesystem metadata; Foundation shortening `/private/var` to `/var` does not by itself mark a real directory as a symbolic link. Access and file-type failures retain their diagnostic details.

To try the artwork on the system keypad:

1. Import a complete theme, then select **Check system keypad**. Facet examines existing PNG caches in `TelephonyUI-8`, `TelephonyUI-9` and `TelephonyUI-10` under `/private/var/mobile/Library/Caches`. A successful check must find a complete supported 0–9 set before Apply is enabled.
2. Select **Apply imported key artwork**. Facet prepares artwork at the existing images' native sizes, saves persistent copies of the originals, writes the replacement images, and reads the files back to verify them. It attempts to roll back failed writes and reports any rollback failure.
3. Check the actual Lock Screen appearance. **File readback verifies the written bytes; appearance and cache reload behavior still require on-device validation, including on iOS 27.3 RC.** Facet does not automatically respring or reboot.
4. Use **Restore saved key artwork** to restore and verify the saved images. The first backup contains the artwork already on the phone before Facet changed it, including artwork installed by another app; it is not necessarily Apple's factory artwork.

Cache discovery, file access or unsupported image layouts can prevent Apply from becoming available. The implementation targets detected existing files; it does not assume that every iOS version uses the same cache folder or filenames. Palette, photo, text position and Small keys controls affect the preview or wallpaper; applying keypad artwork uses the imported digit images and the system images' native dimensions.

To check the editor and renderer on macOS 13 or later, run `scripts/test-lock-screen.sh` with a Swift 5.9+ toolchain. The first run fetches the pinned ZIPFoundation dependency. These tests do not establish that system cache writes or their visual effect work on an iPhone.

`scripts/test-keypad-artwork.sh` also tests the live path-classification helper against real isolated macOS directories, `/var` aliases, symbolic links and permission failures, alongside synthetic backup/write/rollback checks. `scripts/test-lock-screen.sh` exercises the observable import session, result delivery, cancellation, errors and stale callbacks in addition to archive validation.

With Xcode, an iOS Simulator runtime and XcodeGen installed, `scripts/test-keypad-ui.sh` tests the unchanged production editor and importer in an isolated simulator host. It selects synthetic `.passthm` and ZIP files through Apple's Files picker, checks cancellation/reopening and preservation of the current theme after a malformed import, and captures English/Vietnamese light/dark screenshots. Native access is unavailable in this host. Full-app startup, physical-device cache changes, iCloud and third-party file providers remain outside this UI test's scope. The script retains its logs, source hashes and result bundle in `KEYPAD_UI_RESULT_DIR`, defaulting to `$RUNNER_TEMP/facet-keypad-ui-results` in CI, and fails explicitly if its prerequisites are missing.

## Screenshots

<p align="center">
  <img src="docs/facet-tools.png" alt="Tools" width="22%">
  <img src="docs/app-card-list.png" alt="Wallet Cards" width="22%">
  <img src="docs/statusbar-page.png" alt="Status Bar" width="22%">
  <img src="docs/facet-about.png" alt="About" width="22%">
</p>

## Download

Download the IPA from [Releases](https://github.com/huami1314/Facet/releases/latest). No App Group or pairing file required.

When self-signing, make sure the app's Bundle ID matches your provisioning profile's App ID (or use a wildcard profile), or install via SideStore, AltStore, or LiveContainer.

## Credits

- [lostfnm / Simon Münch — hotd0g](https://github.com/lostfnm/hotd0g)
- [rooootdev — NeoSpring](https://github.com/rooootdev/neospring)
- [LinkPass888 — AirBeep](https://github.com/LinkPass888/AirBeep)
- [leminlimez — Nugget](https://github.com/leminlimez/Nugget)
