# ShapeShift

A MobileGestalt editor for iPhone and iPad — edit MobileGestalt on **iOS 27.0 – 27.2.1 & 27.3 beta 1**.

> [!WARNING]
> Some of these tweaks can soft-brick your device or break features (Face ID, display, etc.).
> **Back up your device and export your original MobileGestalt plist before applying anything.** Use at your own risk.

ShapeShift is a renamed, extended fork of **mondL** (by [ISvetUNot](https://github.com/ISvetUNot/mondLocalized)), which is itself a fork of **mond** (by [rooootdev](https://github.com/rooootdev/mond)). The sandbox escapes that make on-device editing possible (`worse_query` / `bad_query`) are the work of [forcequitOS](https://github.com/forcequitOS). All credit for the underlying research and implementation stays with them.

This project is licensed under **GPL-3.0** (see `LICENSE`). As a derivative work, ShapeShift stays open-source under the same license and keeps all upstream credits.

## What ShapeShift adds over mond/mondL

- **Expanded device spoofing** — the eligibility spoof list now covers the full iPhone 12, 13, 14, 15, 16 (incl. 16e), 17 and 18 families, so you can target any model your iOS version allows, not just the newest few.
- **Known Keys library** — the Custom Key (CacheExtra) editor gains a "Known Keys" catalog (the books button in its toolbar). It lists community-verified MobileGestalt keys with readable names, grouped by category and searchable, so you can one-tap a feature instead of pasting obfuscated hashes. Every key in it is one already used as a standalone `CacheExtra` write in this app or in Nugget — no guessed keys. Includes a **Disable / Revert** section that sets the same verified keys back to `0` (e.g. turn AOD off for battery, silence the boot chime).
- **Its own look** — custom ShapeShift app icon (translucent square/circle/triangle on a violet→pink gradient), a violet accent color, and ShapeShift branding throughout the UI.
- **Rebranded** app name, bundle identifier, icon and build output.

Everything else (Dynamic Island, Always-On Display, boot chime, charge limit, Action Button, Stage Manager, Apple Intelligence, internal features, the Custom Key editor, Pocket Poster, file browser, localization) is inherited from mondL unchanged.

> [!NOTE]
> The set of *known, safe, feature-enabling* MobileGestalt keys is small and the community has already mapped it — mondL exposes essentially all of it. ShapeShift does **not** invent new keys: a made-up key either does nothing or corrupts the cache and bootloops the device. To add a key you've discovered yourself, use the built-in **Custom Key** editor.

## Building

Push to `main` and the GitHub Actions workflow (`.github/workflows/ios-release.yml`) builds an unsigned `ShapeShift.ipa` on a macOS runner and publishes it to the `latest-stable` release. Sideload that `.ipa` into LiveContainer (or your sideloader of choice).

**Version Support:**

| iOS version        | Status      |
| ------------------ | ----------- |
| iOS 27.0 – 27.2.1  | Supported   |
| iOS 27.3 beta 1    | Supported   |
| Other versions     | Unsupported |
