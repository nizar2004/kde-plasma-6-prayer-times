<div align="center">

<img src="./docs/images/prayer-times-icon.png" width="128" height="128" alt="Prayer Times icon" />

# Prayer Times for KDE Plasma 6

**A native, offline Islamic prayer-time widget for the KDE Plasma System Tray.**

[![Plasma 6](https://img.shields.io/badge/Plasma-6-1c71d8?logo=kde&logoColor=white)](https://kde.org/plasma-desktop/)
[![QML](https://img.shields.io/badge/QML-Qt%206-44b3f2?logo=qt&logoColor=white)](https://doc.qt.io/qt-6/qtqml-index.html)
[![Offline](https://img.shields.io/badge/privacy-100%25%20offline-238636?logo=shield&logoColor=white)](#privacy)
[![License](https://img.shields.io/badge/license-GPL--3.0--or--later-8e5bd2?logo=open-source-initiative&logoColor=white)](./LICENSE)
[![Release](https://img.shields.io/github/v/release/nizar2004/kde-plasma-6-prayer-times?label=release&color=38b48b)](https://github.com/nizar2004/kde-plasma-6-prayer-times/releases)

Elegant Fajr, Sunrise, Dhuhr, Asr, Maghrib, and Isha times—calculated entirely on your machine.

</div>

---

## Preview

<div align="center">

<img src="./docs/images/prayer-times-popup-live.png" width="430" alt="Prayer Times Plasma System Tray popup" />

<br /><br />

<table>
  <tr>
    <td align="center"><img src="./docs/images/prayer-times-popup-showcase.png" width="390" alt="Prayer Times popup with Isha as the next prayer" /></td>
    <td align="center"><img src="./docs/images/prayer-times-icon.png" width="240" alt="Prayer Times golden mosque and crescent icon" /></td>
  </tr>
  <tr>
    <td align="center"><strong>Next-prayer countdown</strong></td>
    <td align="center"><strong>Original vector artwork</strong></td>
  </tr>
</table>

<br /><br />

<img src="./docs/images/system-tray-preview.png" width="760" alt="Prayer Times icon and tooltip in the KDE Plasma System Tray" />

</div>

## Highlights

<div align="center">

| ✨ Native Plasma 6 | 🌍 Fully offline | ⏱️ Live countdown |
|:---:|:---:|:---:|
| Registers as a real **System Tray** applet—not a desktop widget. | Astronomical calculations run locally with no API, account, or network request. | Countdown, active prayer, and rollover update every minute. |

| 🕌 Calculation methods | 🔔 Smart alerts | 🌍 Arabic + English |
|:---:|:---:|:---:|
| MWL, Umm al-Qura, ISNA, Egyptian, and Karachi. | Optional pre-prayer and prayer-time notifications with optional DND bypass. | English prayer names with elegant Arabic labels. |

| 🤲 Random duas | ⏱️ Configurable popup | ⌨️ Quick action |
|:---:|:---:|:---:|
| A random Arabic dua from eight UmmahAPI categories. | Dua popup stays visible for a configurable 2–30 seconds. | Trigger it from the popup, context menu, or **Ctrl+Alt+D**. |

| 🔁 Automatic duas | ⏳ Flexible interval | 💾 Cached requests |
|:---:|:---:|:---:|
| Show a dua automatically on a repeating timer. | Choose any 15–1440 minute interval (15/30/60/120 are one click away). | Fetched categories are cached in memory to avoid repeated API calls. |

</div>

### More features

- System Tray registration with automatic Plasma layout integration.
- Five standard Fajr and Isha calculation methods.
- Umm al-Qura's 90-minute Isha interval.
- Standard/Shafi'i and Hanafi Asr juristic methods.
- Per-prayer adjustments from **−30 to +30 minutes**.
- Automatic locale time format or an explicit **12/24-hour** preference.
- Live next-prayer countdown, including tomorrow's Fajr rollover.
- Passed, active, and upcoming prayer states.
- Configurable city, coordinates, and UTC offset.
- Optional notifications with normal or critical urgency.
- Random Arabic dua notifications from eight UmmahAPI categories.
- Automatic dua notifications with a configurable repeating interval.
- Configurable dua popup duration and in-memory dua caching.
- Lightweight pure-QML/JavaScript implementation.

## Requirements

- KDE Plasma **6.0 or newer**
- Qt 6 / QML runtime
- `curl`, `tar`, `sha256sum`, and Python 3 (all standard on Arch Linux)
- No root or `sudo` access is required

Developed and tested on **Arch Linux**.

## Install

Copy and run the installer:

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/kde-plasma-6-prayer-times/v1.1.0/install.sh | bash
```

The installer:

1. Downloads the release archive over HTTPS.
2. Verifies its SHA-256 checksum.
3. Installs the plasmoid into `~/.local/share/plasma/plasmoids/`.
4. Adds it to the Plasma System Tray layout.
5. Restarts Plasma and leaves a backup of any previous installation.

If the icon is hidden, open the **System Tray overflow menu** (`^`) and select **Prayer Times**.

<details>
<summary>Installer options</summary>

```bash
# Install a specific release
curl -fsSL https://raw.githubusercontent.com/nizar2004/kde-plasma-6-prayer-times/v1.1.0/install.sh | bash -s -- --version v1.1.0

# Install files without changing the Plasma layout
curl -fsSL https://raw.githubusercontent.com/nizar2004/kde-plasma-6-prayer-times/v1.1.0/install.sh | bash -s -- --no-register

# Do not restart Plasma
curl -fsSL https://raw.githubusercontent.com/nizar2004/kde-plasma-6-prayer-times/v1.1.0/install.sh | bash -s -- --no-restart
```

</details>

## Uninstall

Remove the widget completely with one command:

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/kde-plasma-6-prayer-times/v1.1.0/uninstall.sh | bash
```

This removes the package, installer-created update backups, its System Tray entry, and its saved settings. A backup of the Plasma layout is kept automatically.

To keep your personal settings, use:

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/kde-plasma-6-prayer-times/v1.1.0/uninstall.sh | bash -s -- --keep-config
```

## Manual installation

```bash
mkdir -p ~/.local/share/plasma/plasmoids
cp -a org.nizar.prayertimes ~/.local/share/plasma/plasmoids/

kquitapp6 plasmashell && kstart6 plasmashell
```

Then open **System Settings → Desktop → Widgets → Add Widget**, search for **Prayer Times**, and add it to the System Tray.

You can also preview the package without installing it:

```bash
plasmoidviewer -a ~/.local/share/plasma/plasmoids/org.nizar.prayertimes
```

## Configuration

Open the widget's configuration dialog from the popup or **System Settings → Desktop → Widgets**.

| Setting | Options |
|---|---|
| **Location** | City name, latitude, longitude, UTC offset |
| **Time format** | Follow the system locale or force 12/24-hour time |
| **Calculation method** | MWL, Umm al-Qura, ISNA, Egyptian, Karachi |
| **Asr method** | Standard/Shafi'i or Hanafi |
| **Prayer offsets** | Individual −30 to +30 minute adjustments |
| **Alerts** | Enable/mute, advance lead time, prayer-time alert, DND bypass |
| **Dua popup duration** | 2–30 seconds (default: 5 seconds) |
| **Automatic duas** | Enable/disable and repeat every 15–1440 minutes (default: 60 minutes) |

### Supported calculation methods

| Method | Fajr | Isha |
|---|---:|---:|
| Muslim World League (MWL) | 18° | 17° |
| Umm al-Qura | 18.5° | 90 min after Maghrib |
| Islamic Society of North America | 15° | 15° |
| Egyptian General Authority of Survey | 19.5° | 17.5° |
| University of Islamic Sciences, Karachi | 18° | 18° |

## Privacy

Prayer Times does not send location, prayer times, or usage data anywhere. All calculations are performed locally by `prayerCalc.js`; the project has no analytics, telemetry, account system, or advertising.

The optional dua feature fetches public dua text from [UmmahAPI](https://ummahapi.com/api/duas/category/dhikr). It sends no personal data, and fetched categories are cached in memory. Only the installer contacts GitHub to download the verified release package.

## Troubleshooting

<details>
<summary>The widget is not visible in the System Tray</summary>

Open the System Tray overflow menu. If it is still missing, use **System Settings → Desktop → Widgets → Add Widgets**, search for **Prayer Times**, and add it to the System Tray.

</details>

<details>
<summary>Notifications are not appearing</summary>

Open the widget configuration and confirm **Prayer alerts** is enabled. For notifications that appear over KDE's Do Not Disturb mode, enable **Notify even in Do Not Disturb / Silent Mode**. KDE's notification settings can also block individual applications.

</details>

<details>
<summary>The times do not match my local mosque</summary>

Use the configuration dialog to select the correct calculation method, Asr rule, UTC offset, and per-prayer minute adjustments. These controls make it easy to fine-tune the schedule for a specific mosque or local authority.

</details>

<details>
<summary>Plasma did not refresh after installation</summary>

Run:

```bash
kquitapp6 plasmashell && kstart6 plasmashell
```

On systems exposing the Plasma user service, this also works:

```bash
systemctl --user restart plasma-plasmashell.service
```

</details>

## Project structure

```text
kde-plasma-6-prayer-times/
├── install.sh                 # Curl-friendly installer
├── uninstall.sh               # Curl-friendly uninstaller
├── org.nizar.prayertimes/     # Installable Plasma 6 package
│   ├── metadata.json
│   └── contents/
│       ├── config/
│       ├── icons/
│       └── ui/
├── docs/images/               # README artwork and screenshots
└── .github/workflows/         # Automated validation
```

## Development

```bash
git clone https://github.com/nizar2004/kde-plasma-6-prayer-times.git
cd kde-plasma-6-prayer-times
plasmoidviewer -a ./org.nizar.prayertimes
```

After editing the widget:

```bash
rsync -a --delete ./org.nizar.prayertimes/ \
  ~/.local/share/plasma/plasmoids/org.nizar.prayertimes/
kquitapp6 plasmashell && kstart6 plasmashell
```

## Contributing

Issues and pull requests are welcome. Please keep changes Plasma 6-native, offline-first, and compatible with existing user configurations.

## License

Copyright © 2026 Nizar

This project is licensed under the **GNU General Public License v3.0 or later**. See [LICENSE](./LICENSE) for the full text.

---

<div align="center">

**Prayer Times for KDE Plasma 6**  
Made for calm, focused, native Linux desktops.

</div>
