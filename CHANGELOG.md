# Changelog

All notable changes to Prayer Times are documented in this file.

## [1.1.1] - 2026-12-20

### Changed

- Replaced the fixed dua-interval presets with a fully editable 1–1440 minute SpinBox.

## [1.1.0] - 2026-12-20

### Added

- Random Arabic dua notifications from UmmahAPI.
- Eight dua categories: dhikr, protection, gratitude, guidance, knowledge, parents, forgiveness, and distress.
- In-memory caching of fetched dua categories to avoid repeated API requests.
- Configurable dua popup duration (2–30 seconds, default 5 seconds).
- Automatic dua notifications with a configurable 15–1440 minute interval.
- Random dua action in the widget context menu and popup, with a global Ctrl+Alt+D shortcut.

## [1.0.0] - 2026-12-18

### Added

- Native KDE Plasma 6 System Tray applet registration.
- Offline prayer-time engine for Fajr, Sunrise, Dhuhr, Asr, Maghrib, and Isha.
- Muslim World League, Umm al-Qura, ISNA, Egyptian, and Karachi calculation methods.
- Standard/Shafi'i and Hanafi Asr juristic methods.
- Live next-prayer countdown and tomorrow-Fajr rollover handling.
- Per-prayer minute offsets and configurable UTC offset.
- Optional advance and prayer-time notifications with optional KDE DND bypass.
- Arabic and English prayer labels.
- Automatic or manual 12/24-hour time formatting.
- Curl-friendly checksum-verified installation and complete uninstallation scripts.
- Automated GitHub Actions package validation.

[1.1.0]: https://github.com/nizar2004/kde-plasma-6-prayer-times/releases/tag/v1.1.0
[1.1.1]: https://github.com/nizar2004/kde-plasma-6-prayer-times/releases/tag/v1.1.1
[1.0.0]: https://github.com/nizar2004/kde-plasma-6-prayer-times/releases/tag/v1.0.0
