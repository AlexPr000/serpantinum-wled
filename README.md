# WLED

Compact control for your [WLED](https://kno.wled.ge) lights from the bar and desktop of [Serpantinum](https://github.com/ilyamiro/serpantinum).

- Bar module with configurable dots, average brightness and animated hover popout
- Popup panel with master toggle, master brightness, per-lamp controls, Hue picker and real WLED presets
- Three desktop widget variants: **Lamp List**, **Mini Button** (bindable to a single lamp) and **Color Panel**
- Built-in sleep timer (`15m` / `30m` / `60m`) with pause and reset
- Manual `IP` / `IP:Name` setup plus optional mDNS (`_wled._tcp`) auto-discovery

![WLED](preview.png)

## Install

```sh
serpantinum plugin install AlexPr000/serpantinum-wled
```

Add **WLED** to your bar in **Settings → Bar → Modules**, or place any of its widgets from the desktop widget editor.

For local development:

```sh
serpantinum plugin link /path/to/serpantinum-wled
serpantinum plugin validate /path/to/serpantinum-wled
```

## Controls

| Action | Behavior |
| --- | --- |
| Hover bar module | Opens the animated status popout (automatically hides while a popup or menu is open) |
| Left click bar module | Toggle the WLED popup panel |
| Right click bar module | Toggle all lamps on/off |
| Middle click bar module | Refresh lamp states |
| Scroll on bar module | Adjust brightness of active lamps |
| Click lamp name in list | Expand Hue slider, quick swatches and real presets from `/presets.json` |
| Click badge on Mini Button | Cycle target (`All` → each lamp); saved across reloads |

## Desktop Widgets

| Variant | Description |
| --- | --- |
| **Compact** (`compact`) | Full lamp list with toggles, sliders, expandable color/presets and sleep timer |
| **Mini Button** (`mini`) | Smart-home tile that fills with the theme accent when on, shows the lamp color dot, toggles on click and includes an interactive brightness slider |
| **Color Panel** (`mood`) | Master brightness, Hue strip, 6 quick color swatches and sleep timer |

## How it talks to WLED

The plugin talks directly to each lamp's local HTTP JSON API:

- `GET /json/state` — power, brightness, RGB color and active preset
- `GET /json/info` — device name and online check
- `GET /presets.json` — real preset names and IDs stored on the lamp
- `POST /json/state` — sends changes with `"v": true` (and `pal: 2` / **Color 1** when setting color)

Dragging sliders uses an `80 ms` throttle so ESP8266/ESP32 controllers update smoothly without dropping frames.

## Commands

```sh
serpantinum plugin popup dofus.wled wled toggle
serpantinum plugin logs dofus.wled -f
serpantinum plugin remove dofus.wled
```

## Permissions

- **`network`** — makes local HTTP requests to your WLED lamps.
- **`exec`** — optionally runs `avahi-browse -r -p -t _wled._tcp` when mDNS auto-discovery is enabled.

## License

[MIT](LICENSE)
