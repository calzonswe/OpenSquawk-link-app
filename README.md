# OpenSquawk Bridge

OpenSquawk Bridge connects your flight simulator to a local backend server. The
app runs as a small desktop window, reads live telemetry from your simulator
(MSFS 2020/2024, X-Plane, FlightGear, or a built-in dummy flight), and streams
it to a backend you control — typically running on `http://localhost:3000`.

## How It Works

```
┌──────────────────────────────────────────────────────────┐
│                     Your Machine                         │
│                                                          │
│  ┌────────────┐       ┌──────────────┐    ┌───────────┐ │
│  │  Flight     │       │  OpenSquawk   │───▶│  Backend  │ │
│  │  Simulator  │──▶    │  Bridge       │    │  Server   │ │
│  │  (MSFS/XPl) │ UDP/  │  (this app)   │ HTTP│  :3000   │ │
│  │             │ Named │               │    │           │ │
│  │             │ Pipe  │  SimConnect / │    │  Your API │ │
│  │             │       │  UDP / HTTP   │    │  endpoint │ │
│  └────────────┘       └──────────────┘    └───────────┘ │
└──────────────────────────────────────────────────────────┘
```

1. The Bridge connects to your flight simulator using the appropriate protocol
   (SimConnect for MSFS, UDP for X-Plane, HTTP for FlightGear).
2. It reads telemetry data (altitude, heading, radio frequencies, position, etc.)
   once per second.
3. It POSTs that telemetry to your configured backend server.
4. Your backend can then process the data however it needs to — display it, log
   it, relay it, or feed it into ATC tools.

The Bridge does **not** contact any external servers. All network traffic stays
on your local network (or localhost). You have full control over where the data
goes.

## Quick Start

The fastest way to get running — two terminals, one for the backend, one for the
Bridge:

```bash
# Terminal 1: start your backend server (e.g. on port 3000)
# (your server code here — must accept POST /api/bridge/data)

# Terminal 2: start the Bridge (defaults to http://localhost:3000)
python bridge_app.py
```

That's it. The Bridge will try to connect to `localhost:3000` and begin streaming
telemetry as soon as a simulator is detected.

## Configuring the Server Address

The Bridge resolves the backend URL in this order (first match wins):

| Priority | Source | Example |
|----------|--------|---------|
| 1 (highest) | `--server-ip` CLI argument | `python bridge_app.py --server-ip http://192.168.1.50:3000` |
| 2 | `OPENSQUAWK_BASE_URL` env variable | `OPENSQUAWK_BASE_URL=http://10.0.0.5:4000 python bridge_app.py` |
| 3 | `.env` file next to the script | `OPENSQUAWK_BASE_URL=http://192.168.1.42:8080` |
| 4 (default) | Built-in default | `http://localhost:3000` |

### Option A: Command-Line Argument (recommended for quick testing)

```bash
python bridge_app.py --server-ip http://192.168.1.50:3000
```

Any URL format works — with or without `http://`, with or without a port:

```bash
python bridge_app.py --server-ip 192.168.1.50:3000       # http:// added automatically
python bridge_app.py --server-ip https://myserver:8443    # HTTPS works too
python bridge_app.py --server-ip localhost:4000           # shorthand
```

### Option B: Environment Variable

```bash
export OPENSQUAWK_BASE_URL=http://192.168.1.50:3000
python bridge_app.py
```

Or inline for a single run:

```bash
OPENSQUAWK_BASE_URL=http://192.168.1.50:3000 python bridge_app.py
```

### Option C: `.env` File (recommended for permanent setup)

Copy the example file and edit it:

```bash
cp .env.example .env
```

Then open `.env` in any text editor and set the URL:

```
# .env
OPENSQUAWK_BASE_URL=http://192.168.1.50:3000
```

The Bridge reads `.env` from the same directory as `bridge_app.py` (or the
PyInstaller bundle root if packaged). The `.env` file is git-ignored by default
so your local config won't be committed.

### Verifying the Configuration

On startup the Bridge prints the resolved server address:

```
[config] Backend server: http://localhost:3000
```

When it attempts connection:

```
[connect] Connecting to local backend at localhost:3000...
[connect] Backend reachable at localhost:3000
```

If the backend isn't running yet, the Bridge retries automatically every 5
seconds and logs progress without flooding the console:

```
[connect] Connecting to local backend at 192.168.1.50:3000...
[connect] Waiting for backend at 192.168.1.50:3000 (retrying every 5s)
[connect] Backend at 192.168.1.50:3000 unreachable (ConnectionError), retrying...
```

## Install (macOS)

Download one file, open it, done — the app installs and updates itself.

1. Download **OpenSquawk-Bridge-macOS.dmg**.
2. Open the `.dmg` and drag **OpenSquawk Bridge** to `Applications`. Then eject
   the disk image and launch the app **from `Applications`** (not from inside
   the `.dmg`).
3. The first launch is blocked because the app is unsigned. On recent macOS
   (Sonoma/Sequoia) you'll see *"Apple could not verify…"* with only a **Done**
   button. Click Done, then open **System Settings → Privacy & Security**, scroll
   to the bottom, and click **Open Anyway** next to *OpenSquawk Bridge*; confirm
   with your password or Touch ID. (Only needed once. On older macOS you can
   instead right-click the app → **Open**.)

On first launch the app sets itself up — this takes about a minute (it downloads
a private Python runtime and the app's dependencies). After that it starts
quickly. On every launch it checks GitHub and updates itself automatically, so
you always run the latest version without reinstalling.

Everything the installer downloads lives under
`~/Library/Application Support/OpenSquawk Bridge/`. Delete that folder to reset
the install; delete `~/.opensquawk-bridge/` to forget saved settings.

### Pointing the macOS Installer at Your Server

When using the packaged `.app`, pass the server address via environment variable:

```bash
OPENSQUAWK_BASE_URL=http://192.168.1.50:3000 open -a "OpenSquawk Bridge"
```

Or create a `.env` file inside the app bundle's resource directory (same folder
as `bridge_app.py` inside `~/Library/Application Support/OpenSquawk Bridge/`).

## Install (Linux)

Same idea: one self-updating file, no `apt install` needed.

1. Download **OpenSquawk-Bridge-linux.sh**.
2. Make it executable and run it:

```bash
chmod +x OpenSquawk-Bridge-linux.sh
./OpenSquawk-Bridge-linux.sh
```

The first launch sets things up (downloads a private Python runtime, the app's
dependencies, and a self-contained Qt webview backend — about a minute and a bit
more download than macOS). It also adds an **OpenSquawk Bridge** entry to your
application menu, so afterwards you can start it like any other app. Every launch
updates itself from GitHub automatically.

Installed files live under `~/.local/share/OpenSquawk Bridge/`. Delete that
folder to reset the install; delete `~/.opensquawk-bridge/` to forget saved
settings.

Qt (via PySide6) needs a graphical desktop; it works out of the box on standard
X11/Wayland desktops. Very minimal installs may still miss common system
libraries (e.g. `libnss3`, `libxkbcommon`) — install those from your distro if
the app fails to open a window.

## Install (Windows)

Same idea: one self-updating file.

1. Download **OpenSquawk-Bridge-windows.cmd**.
2. Double-click it. Windows SmartScreen may warn because it is unsigned —
   choose **More info → Run anyway**.

A setup window appears on the first launch (it downloads a private Python
runtime and the app's dependencies — about a minute). When setup finishes the
window closes and the app opens; on later launches it starts quickly. Every
launch updates itself from GitHub automatically.

Installed files live under `%LOCALAPPDATA%\OpenSquawk Bridge\`. Delete that
folder to reset the install; delete `%USERPROFILE%\.opensquawk-bridge\` to forget
saved settings.

## Features

- Connects directly to a configurable local backend — no cloud account or
  external authentication required.
- Choose a simulator source:
  - `Dummy flight` for testing without a simulator.
  - `MSFS 2024`, when the simulator is running.
  - `MSFS 2020`, when the simulator is running.
  - `X-Plane` and `FlightGear` are prepared, but not active yet.
- Show live status and telemetry, including flight phase, radio frequencies,
  squawk, position, speed, and altitude.
- Bind a global push-to-talk trigger: keyboard key, key combo, or joystick/HOTAS
  button.
- Open the push-to-talk radio page on this PC, or scan a QR code to use it on a
  phone or tablet.
- Create flight actions: chains of waits, key presses, and clicks triggered by
  app start, sim detection, aircraft detection, GPS jump, hotkey, or joystick
  button.
- Optionally start with the operating system, so the Bridge is ready after
  login.
- Clear console logging for connection status with automatic retry if the
  backend starts after the Bridge.
- Optionally process speech locally via Piper TTS / Whisper STT.

## Requirements

- Python 3.10 or newer.
- Git, if you want to clone the repository.
- Windows, macOS, or Linux.
- A running backend server that accepts the Bridge's HTTP API (see
  [Backend API Reference](#backend-api-reference) below).

The UI also needs a webview runtime:

- Windows: Microsoft Edge WebView2 Runtime. It is usually present on Windows 11.
  It may be missing on Windows 10; the app shows a startup message and opens the
  download if needed.
- macOS: WKWebView is built into the system.
- Linux: WebKitGTK/PyGObject, for example on Debian/Ubuntu:

```bash
sudo apt install python3-gi gir1.2-webkit2-4.1
```

### Installing Requirements On Windows

Windows users do not use `apt install`. Install the required tools like this:

1. Install Python from [python.org/downloads/windows](https://www.python.org/downloads/windows/).
   During setup, enable `Add python.exe to PATH`.
2. Install Git for Windows from [git-scm.com/download/win](https://git-scm.com/download/win).
   The default installer options are fine.
3. Open `Command Prompt` or `PowerShell` and check both tools:

```bat
python --version
git --version
```

If `python` is not found, close and reopen the terminal. If it still is not
found, reinstall Python and make sure `Add python.exe to PATH` is enabled.

If the app says Microsoft Edge WebView2 Runtime is missing, install the
`Evergreen Bootstrapper` from Microsoft:
[Download WebView2 Runtime](https://go.microsoft.com/fwlink/p/?LinkId=2124703).

## Run From Source

### macOS / Linux

```bash
git clone https://github.com/OpenSquawk/OpenSquawk-Python-Bridge.git
cd OpenSquawk-Python-Bridge
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python bridge_app.py
```

### Windows

```bat
git clone https://github.com/OpenSquawk/OpenSquawk-Python-Bridge.git
cd OpenSquawk-Python-Bridge
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
python bridge_app.py
```

### With a Custom Server Address

```bash
# CLI argument (highest priority)
python bridge_app.py --server-ip http://192.168.1.50:3000

# Environment variable
OPENSQUAWK_BASE_URL=http://192.168.1.50:3000 python bridge_app.py

# Or create a .env file
cp .env.example .env
# edit .env to set OPENSQUAWK_BASE_URL=http://192.168.1.50:3000
python bridge_app.py
```

## App Setup (Step by Step)

### 1. Start Your Backend Server

Before launching the Bridge, make sure your backend server is running and
listening on the configured address. The default is `http://localhost:3000`.

The backend must implement the following HTTP endpoints (all relative to the
base URL):

| Method | Path | Purpose |
|--------|------|---------|
| `GET` | `/api/bridge/me` | Health check / connection status. Return JSON with `{"connected": true/false, "user": {...}}` |
| `POST` | `/api/bridge/data` | Receive telemetry payload (JSON body with flight data) |
| `POST` | `/api/bridge/status` | Receive sim connection status (`{"simConnected": bool, "flightActive": bool}`) |
| `POST` | `/api/bridge/ptt` | Receive push-to-talk state changes (`{"state": "down"/"up"}`) |

The Bridge sends an `x-bridge-token` header with every request for optional
request identification.

**Minimal backend example (Node.js):**

```javascript
const express = require('express');
const app = express();
app.use(express.json());

app.get('/api/bridge/me', (req, res) => {
  res.json({ connected: true, user: { name: 'Pilot' } });
});

app.post('/api/bridge/data', (req, res) => {
  console.log('Telemetry:', req.body);
  res.json({ ok: true });
});

app.post('/api/bridge/status', (req, res) => {
  console.log('Status:', req.body);
  res.json({ ok: true });
});

app.post('/api/bridge/ptt', (req, res) => {
  console.log('PTT:', req.body);
  res.json({ ok: true });
});

app.listen(3000, () => console.log('Backend listening on :3000'));
```

**Minimal backend example (Python/Flask):**

```python
from flask import Flask, request, jsonify

app = Flask(__name__)

@app.route('/api/bridge/me', methods=['GET'])
def me():
    return jsonify(connected=True, user={'name': 'Pilot'})

@app.route('/api/bridge/data', methods=['POST'])
def data():
    print('Telemetry:', request.get_json())
    return jsonify(ok=True)

@app.route('/api/bridge/status', methods=['POST'])
def status():
    print('Status:', request.get_json())
    return jsonify(ok=True)

@app.route('/api/bridge/ptt', methods=['POST'])
def ptt():
    print('PTT:', request.get_json())
    return jsonify(ok=True)

if __name__ == '__main__':
    app.run(port=3000)
```

### 2. Launch OpenSquawk Bridge

```bash
python bridge_app.py
# or with a custom server:
python bridge_app.py --server-ip http://192.168.1.50:3000
```

The app window opens and immediately tries to connect. Watch the console for:

```
[config] Backend server: http://localhost:3000
[connect] Connecting to local backend at localhost:3000...
[connect] Backend reachable at localhost:3000
```

If the backend isn't running yet, the Bridge waits patiently and retries every
5 seconds. You can start the backend at any time — the Bridge will pick it up
automatically.

### 3. Connect a Simulator

Under the **Simulator** section, click the dropdown and choose your source:

- **Dummy flight** — generates synthetic telemetry for testing. No simulator
  needed.
- **MSFS 2024** / **MSFS 2020** — connects via SimConnect (Windows only).
  The simulator must be running with a flight loaded.
- **X-Plane** / **FlightGear** — developer previews; the Bridge listens on
  their respective local ports.

When exactly one simulator is detected, the Bridge auto-selects it for
convenience. The auto-detect stops once you manually pick a source.

### 4. Verify Telemetry Flow

Once a source is connected:

1. The **Simulator** panel shows the detected aircraft.
2. The status dot turns green with "Streaming live".
3. Expand **Live telemetry** to see real-time values: IAS, altitude, vertical
   speed, heading, radio frequencies, squawk code, GPS position, and a visual
   flight profile.

### 5. Optional: Push-to-Talk

Under **Push-to-talk hotkey**:

1. Click **Set key** and press a keyboard key or hold a combo, then release.
2. Or click **Set joystick** and press a joystick/HOTAS button.
3. Hold the bound key/button while flying — the Bridge records and transmits
   to your backend via `POST /api/bridge/ptt` with `{"state": "down"}` /
   `{"state": "up"}`.

### 6. Optional: Local Speech Processing

Under **Live ATC**, enable **Sprache lokal verarbeiten** (process speech
locally) to use on-device TTS (Piper) and STT (Whisper). The first enable
downloads the models (~600 MB). This is optional — your backend can handle
speech processing however it wants.

### 7. Optional: Autostart

Under **System**, enable **Start with operating system** to have the Bridge
launch automatically on login.

### 8. Optional: Flight Actions

Under **Flight actions**, create chains of automated steps (key presses, clicks,
waits, save/load aircraft state) triggered by events like app start, sim
detection, aircraft detection, GPS jumps, hotkeys, or joystick buttons.

## Connection Error Handling

The Bridge handles backend connectivity gracefully:

- **Backend not running on startup**: The Bridge logs a message and retries
  every 5 seconds. Console output is throttled to once per 30 seconds after the
  initial message to avoid log spam.

- **Backend goes down mid-session**: Telemetry POSTs fail silently (with
  periodic error messages). The poll loop detects the outage and logs it. When
  the backend comes back, the Bridge reconnects automatically.

- **Backend returns errors**: HTTP error codes are logged. The Bridge continues
  retrying on the next poll interval.

- **Simulator drops**: The Bridge reports `simConnected: false` to the backend,
  stops streaming, and waits. If a simulator comes back, auto-detect picks it
  up (unless you've manually selected a source).

## Backend API Reference

All endpoints live under `{BASE_URL}/api/bridge/`. The Bridge sends these
headers with every request:

```
Content-Type: application/json
x-bridge-token: <6-char alphanumeric code>
```

### `GET /api/bridge/me`

Health check and account link status. The Bridge polls this every 2 seconds.

**Response:**

```json
{
  "connected": true,
  "user": {
    "name": "Pilot"
  }
}
```

- `connected`: Whether the backend considers this Bridge linked/active. If
  `false`, the Bridge UI shows "Not linked".
- `user`: Optional user info displayed in the UI header.

### `POST /api/bridge/data`

Telemetry payload. Sent every 1 second while a simulator is active.

**Request body** (varies by simulator, common fields):

```json
{
  "latitude_deg": 47.26,
  "longitude_deg": 11.38,
  "altitude_ft_indicated": 35000,
  "ias_kt": 250,
  "heading_deg": 90,
  "vertical_speed_fpm": 0,
  "n1_pct": 85,
  "gear_handle": false,
  "flaps_index": 0,
  "com_active_frequency": 121.500,
  "com_standby_frequency": 124.350,
  "transponder_code": 2000
}
```

### `POST /api/bridge/status`

Simulator connection status. Sent when the simulator connects or disconnects.

**Request body:**

```json
{
  "simConnected": true,
  "flightActive": true
}
```

### `POST /api/bridge/ptt`

Push-to-talk state changes. Sent on key/button press and release.

**Request body:**

```json
{
  "state": "down"
}
```

`state` is `"down"` when the trigger is pressed, `"up"` when released.

## Project Layout

```text
bridge_app.py          Desktop app, API, autostart, HTTP, background threads
actions.py             Flight-action chains, triggers, and execution
simulator.py           Dummy flight for testing without a simulator
msfs_source.py         MSFS 2020/2024 detection and SimConnect telemetry
xplane_source.py       X-Plane telemetry (UDP/RREF protocol)
flightgear_source.py   FlightGear telemetry (HTTP/JSON property server)
local_speech.py        Local TTS/STT HTTP server (Piper + Whisper)
sim_detect.py          Simulator process detection
.env.example           Template for .env configuration
web/index.html         UI
web/style.css          Styling
web/app.js             Frontend logic
build.py               PyInstaller build for standalone .exe/.app/Linux bundle
build.bat              Windows build
build.sh               macOS/Linux build
installer/             Self-updating thin launcher (macOS/Linux/Windows)
tests/                 Tests
```

## Build The macOS Installer (maintainers)

The macOS download is a small **thin launcher** — an unsigned `.app` that
carries no Python and no app code. It downloads the latest source from GitHub at
runtime, builds an isolated environment with [uv](https://astral.sh/uv), and
runs the app (see `installer/mac/bootstrap.py`).

Because of this, you do **not** rebuild the launcher for every app change — just
push to `main` (or publish a GitHub Release) and users get it on their next
launch. Rebuild the launcher only when the launcher/bootstrap itself changes:

```bash
python3 installer/build_launcher.py            # everything this host can build
python3 installer/build_launcher.py --linux    # only the Linux .sh
python3 installer/build_launcher.py --windows  # only the Windows .cmd
python3 installer/build_launcher.py --mac       # only the macOS .app + .dmg
```

Outputs in `dist/`:

- `OpenSquawk-Bridge-macOS.dmg` + `OpenSquawk Bridge.app` — macOS only (needs
  `sips`/`iconutil`/`hdiutil`).
- `OpenSquawk-Bridge-linux.sh` — single self-updating file; builds on any host.
- `OpenSquawk-Bridge-windows.cmd` — single self-updating file; builds on any
  host.

The Linux/Windows files embed `bootstrap.py` at build time, so there is one
source of truth (`installer/bootstrap.py`). Link the `.dmg` / `.sh` / `.cmd` on
the website. No signing.

The update channel is: latest GitHub **Release** if any exists, otherwise the
tip of `main`. So publishing a release (`gh release create vX.Y.Z --notes …`)
gates updates once you want that; until then every push to `main` ships.

## Build A Standalone App (PyInstaller)

The build is created for the operating system you run it on. Build the Windows
`.exe` on Windows and the macOS `.app` on macOS.

### macOS Or Linux

```bash
./build.sh
```

Or directly:

```bash
python3 build.py
```

### Windows

Double-click `build.bat`, or run it from Command Prompt:

```bat
build.bat
```

Or directly:

```bat
python build.py
```

The build script installs the required build tools, bundles the files from
`web/`, creates the correct icon format, and runs PyInstaller.

## Where To Find The Finished App

After the build, the output is in `dist/`:

| Operating system | File/folder | How to start |
| --- | --- | --- |
| Windows | `dist\OpenSquawk Bridge.exe` | Double-click the file |
| macOS | `dist/OpenSquawk Bridge.app` | Double-click the app, or drag it to Applications |
| Linux | `dist/OpenSquawk Bridge/` | Run the binary inside the folder |

The builds are currently not signed:

- Windows may show SmartScreen. Choose `More info`, then `Run anyway`.
- macOS may block the first launch. On recent macOS, open `System Settings →
  Privacy & Security` and click `Open Anyway`; on older macOS, right-click the
  `.app` and choose `Open`.

## Configuration Files

| File | Location | Purpose |
|------|----------|---------|
| `.env` | Same directory as `bridge_app.py` | Server URL and optional settings |
| `config.json` | `~/.opensquawk-bridge/config.json` | Persisted app settings (token, PTT trigger, action chains, local speech preference) |
| `models/` | `~/.opensquawk-bridge/models/` | Downloaded speech models (Piper TTS, Whisper STT) |
| `bridge-error.log` | `~/.opensquawk-bridge/bridge-error.log` | Startup and runtime error log (for diagnostics) |

## Tests

```bash
python -m pytest
```
