<img src="metadata/android/en-US/images/icon.png" alt="decisioninja app icon" align="right" width="96">

# decisioninja

[![Release](https://img.shields.io/github/v/release/Giuig/decisioninja)](https://github.com/Giuig/decisioninja/releases/latest)

Decision-making app built with Flutter. Roll dice, use the pointer, or flip a coin — let the ninja decide.


<br clear="all">

## Screenshots

<p align="center">
<img src="metadata/android/en-US/images/phoneScreenshots/01_choice.png" alt="Left or right" title="Left or right" width="200">
<img src="metadata/android/en-US/images/phoneScreenshots/02_dice.png" alt="Roll dice, D4 to D20" title="Roll dice, D4 to D20" width="200">
<img src="metadata/android/en-US/images/phoneScreenshots/03_pointer.png" alt="Let the arrow decide" title="Let the arrow decide" width="200">
<img src="metadata/android/en-US/images/phoneScreenshots/04_ninja.png" alt="Pick from your own list" title="Pick from your own list" width="200">
</p>

## Features

- **Binary Decisions** — choose between Left/Right, Yes/No, or Heads/Tails
- **Dice Roller** — roll dice with various sides (D4, D6, D8, D10, D12, D20)
- **Pointer** — spin an arrow and go whichever way it points
- **Ninja** — add your own options, or paste a comma-separated list, and let the ninja choose
- **Stats** — a chart of how many decisions you've made in each mode
- **Material You** — dynamic color theming, light and dark mode
- **Google-Free** — no Google Play Services required, fully FOSS

## Try it Online

[![Launch decisioninja](https://img.shields.io/badge/Launch%20decisioninja-AD4567?style=for-the-badge&logo=pwa)](https://giuig.github.io/decisioninja/)


## Download

Get the latest APK from the [Releases page](https://github.com/Giuig/decisioninja/releases/latest).

| APK | Notes |
|---|---|
| `decisioninja-X.X.X.apk` | Universal — works on any device |
| `decisioninja-X.X.X-arm64-v8a.apk` | Most modern Android phones |
| `decisioninja-X.X.X-armeabi-v7a.apk` | Older 32-bit devices |
| `decisioninja-X.X.X-x86_64.apk` | Emulators |

### Install via Obtainium

Add `https://github.com/Giuig/decisioninja` in [Obtainium](https://github.com/ImranR98/Obtainium) to receive automatic updates. Use the APK filter `decisioninja-\d` to select the universal build.



## Support

I make FOSS apps in my free time, a coffee would help me keep them going! ☕

[![Ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/giuig)

## Build

```bash
# Prerequisites: Flutter SDK 3.41.5+
flutter pub get
flutter build apk --release --split-per-abi --no-tree-shake-icons --split-debug-info=build/debug-info
flutter build web --base-href=/decisioninja/ --release
```

## Part of the ninja apps family

| App | Description |
|---|---|
| [tvninja](https://github.com/Giuig/tvninja) | IPTV / M3U8 player |
| [auraninja](https://github.com/Giuig/auraninja) | Ambient sound mixer and focus app |
| [ninja_material](https://github.com/Giuig/ninja_material) | Shared Flutter library powering all ninja apps |

## License

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](./LICENSE)

This project is licensed under the [GNU General Public License v3.0](./LICENSE).
