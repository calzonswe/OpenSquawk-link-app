# OpenSquawk Bridge

Connect your flight simulator to a local backend server. OpenSquawk Bridge reads live telemetry from your sim and streams it to any HTTP endpoint you control.

**Windows & Linux** &bull; MSFS 2020/2024 &bull; X-Plane &bull; FlightGear &bull; Dummy flight

---

## How It Works

```
┌─────────────────────────────────────────────────────────────┐
│                        Your Machine                         │
│                                                             │
│  ┌─────────────┐       ┌──────────────┐    ┌────────────┐  │
│  │   Flight     │       │  OpenSquawk   │──▶│  Backend   │  │
│  │   Simulator  │──▶    │  Bridge       │    │  Server    │  │
│  │  (MSFS/XPl)  │ UDP/  │  (this app)   │ HTTP  :3000    │  │
│  │              │ Named │               │    │            │  │
│  │              │ Pipe  │  SimConnect / │    │  Your API  │  │
│  │              │       │  UDP / HTTP   │    │  endpoint  │  │
│  └─────────────┘       └──────────────┘    └────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

1. The Bridge connects to your flight simulator (SimConnect for MSFS, UDP for X-Plane, HTTP for FlightGear).
2. It reads telemetry (altitude, heading, radios, position, etc.) once per second.
3. It POSTs that telemetry to your configured backend server.
4. Your backend processes the data however it needs to.

The Bridge does **not** contact any external servers. All traffic stays on your local network.

---

## Quick Start

### 1. Start Your Backend

Any HTTP server that accepts the Bridge's API (see [Backend API](#backend-api-reference)):

```bash
# Your server must implement these endpoints:
#   GET  /api/bridge/me       → health check
#   POST /api/bridge/data     → receive telemetry
#   POST /api/bridge/status   → receive sim status
#   POST /api/bridge/ptt      → receive PTT events
```

### 2. Launch the Bridge

```bash
# Default: connects to http://localhost:3000
python bridge_app.py
```

That's it. The Bridge retries automatically if the backend isn't running yet.

---

## Install as a Standalone .exe (Windows)

Build a single double-clickable `.exe` — no Python installation required on the target machine.

### Prerequisites

- Python 3.10+ installed ([download](https://www.python.org/downloads/windows/))
- Git installed ([download](https://git-scm.com/download/win))

### Build Steps

1. **Clone the repository:**

   ```bat
   git clone https://github.com/OpenSquawk/OpenSquawk-Python-Bridge.git
   cd OpenSquawk-Python-Bridge
   ```

2. **Create a virtual environment and install dependencies:**

   ```bat
   python -m venv .venv
   .venv\Scripts\activate
   pip install -r requirements.txt
   ```

3. **Build the .exe:**

   ```bat
   build.bat
   ```

   Or directly:

   ```bat
   python build.py
   ```

4. **Find your .exe:**

   The finished app is at `dist\OpenSquawk Bridge.exe` — a single file you can copy anywhere.

> Windows SmartScreen may warn because the build is unsigned. Choose **More info → Run anyway**.

---

## Install as a Standalone App (Linux)

Build a folder with a binary you can run directly.

### Prerequisites

- Python 3.10+ installed
- Git installed

### Build Steps

1. **Clone the repository:**

   ```bash
   git clone https://github.com/OpenSquawk/OpenSquawk-Python-Bridge.git
   cd OpenSquawk-Python-Bridge
   ```

2. **Create a virtual environment and install dependencies:**

   ```bash
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r requirements.txt
   ```

3. **Build:**

   ```bash
   ./build.sh
   ```

   Or directly:

   ```bash
   python3 build.py
   ```

4. **Find your build:**

   The output is at `dist/OpenSquawk Bridge/` — run the binary inside that folder.

---

## Run From Source

### Linux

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

---

## Pre-Built Installers

### Linux

```bash
chmod +x OpenSquawk-Bridge-linux.sh
./OpenSquawk-Bridge-linux.sh
```

First launch downloads a private Python runtime and dependencies (~1 minute). Adds an app menu entry. Updates automatically from GitHub on every launch.

Installed files: `~/.local/share/OpenSquawk Bridge/`

### Windows

Double-click **OpenSquawk-Bridge-windows.cmd**. SmartScreen may warn — choose **More info → Run anyway**.

First launch sets up a private Python environment (~1 minute). Updates automatically from GitHub on every launch.

Installed files: `%LOCALAPPDATA%\OpenSquawk Bridge\`

---

## Configuring the Server Address

The Bridge resolves the backend URL in this order (first match wins):

| Priority | Source | Example |
|----------|--------|---------|
| 1 (highest) | `--server-ip` CLI argument | `python bridge_app.py --server-ip http://192.168.1.50:3000` |
| 2 | `OPENSQUAWK_BASE_URL` env variable | `OPENSQUAWK_BASE_URL=http://10.0.0.5:4000 python bridge_app.py` |
| 3 | `.env` file next to the script | `OPENSQUAWK_BASE_URL=http://192.168.1.42:8080` |
| 4 (default) | Built-in default | `http://localhost:3000` |

### Quick Test (CLI Argument)

```bash
python bridge_app.py --server-ip http://192.168.1.50:3000
```

Any URL format works:

```bash
python bridge_app.py --server-ip 192.168.1.50:3000       # http:// added automatically
python bridge_app.py --server-ip https://myserver:8443    # HTTPS works too
python bridge_app.py --server-ip localhost:4000           # shorthand
```

### Permanent Setup (.env File)

```bash
cp .env.example .env
# Edit .env and set:
#   OPENSQUAWK_BASE_URL=http://192.168.1.50:3000
```

The `.env` file is git-ignored by default.

### Verify Configuration

On startup, the Bridge prints the resolved address:

```
[config] Backend server: http://localhost:3000
[connect] Connecting to local backend at localhost:3000...
[connect] Backend reachable at localhost:3000
```

If the backend isn't running yet, the Bridge retries every 5 seconds without flooding the console.

---

## Features

- **Simulator support**: MSFS 2020, MSFS 2024 (SimConnect), X-Plane (UDP), FlightGear (HTTP), and a built-in dummy flight for testing.
- **Live telemetry**: IAS, altitude, vertical speed, heading, radios, squawk, GPS position, flight profile.
- **Push-to-talk**: Bind a keyboard key, key combo, or joystick/HOTAS button.
- **QR code PTT**: Open the radio page on your phone or tablet.
- **Flight actions**: Chains of automated steps (key presses, clicks, waits) triggered by sim events, hotkeys, or joystick buttons.
- **Autostart**: Start with the operating system on login.
- **Local speech**: Optional on-device TTS (Piper) and STT (Whisper).
- **Automatic retry**: Backend connectivity is handled gracefully with retry and backoff.

---

## Requirements

### Runtime

- Python 3.10 or newer
- Windows or Linux
- A running backend server (see [Backend API](#backend-api-reference))

### Windows

- Microsoft Edge WebView2 Runtime (usually present on Windows 11; may be missing on Windows 10 — the app shows a download link if needed)

### Linux

```bash
sudo apt install python3-gi gir1.2-webkit2-4.1
```

---

## App Setup (Step by Step)

### 1. Start Your Backend Server

Before launching the Bridge, make sure your backend is running and listening on the configured address (default: `http://localhost:3000`).

### 2. Launch OpenSquawk Bridge

```bash
python bridge_app.py
# or with a custom server:
python bridge_app.py --server-ip http://192.168.1.50:3000
```

The app window opens and immediately tries to connect. If the backend isn't running yet, it retries every 5 seconds.

### 3. Connect a Simulator

Under **Simulator**, click the dropdown and choose your source:

- **Dummy flight** — synthetic telemetry for testing. No simulator needed.
- **MSFS 2024** / **MSFS 2020** — connects via SimConnect. The sim must be running with a flight loaded.
- **X-Plane** / **FlightGear** — developer previews; the Bridge listens on their respective local ports.

When exactly one simulator is detected, the Bridge auto-selects it.

### 4. Verify Telemetry Flow

1. The **Simulator** panel shows the detected aircraft.
2. The status dot turns green with "Streaming live".
3. Expand **Live telemetry** to see real-time values.

### 5. Push-to-Talk (Optional)

Under **Push-to-talk hotkey**:

1. Click **Set key** and press a keyboard key or hold a combo, then release.
2. Or click **Set joystick** and press a joystick/HOTAS button.

### 6. Local Speech Processing (Optional)

Under **Live ATC**, enable local speech processing to use on-device TTS (Piper) and STT (Whisper). The first enable downloads the models (~600 MB).

### 7. Autostart (Optional)

Under **System**, enable **Start with operating system** to have the Bridge launch automatically on login.

### 8. Flight Actions (Optional)

Under **Flight actions**, create chains of automated steps triggered by app start, sim detection, aircraft detection, GPS jumps, hotkeys, or joystick buttons.

---

## Backend API Reference

All endpoints live under `{BASE_URL}/api/bridge/`. The Bridge sends these headers with every request:

```
Content-Type: application/json
x-bridge-token: <6-char alphanumeric code>
```

### `GET /api/bridge/me`

Health check. Polled every 2 seconds.

```json
{ "connected": true, "user": { "name": "Pilot" } }
```

### `POST /api/bridge/data`

Telemetry payload. Sent every 1 second while a simulator is active.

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

Simulator connection status. Sent on connect/disconnect.

```json
{ "simConnected": true, "flightActive": true }
```

### `POST /api/bridge/ptt`

Push-to-talk state. Sent on key/button press and release.

```json
{ "state": "down" }
```

`state` is `"down"` when pressed, `"up"` when released.

---

## Minimal Backend Examples

### Node.js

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

### Python / Flask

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

---

## Error Handling

- **Backend not running on startup**: The Bridge retries every 5 seconds, with console output throttled to once per 30 seconds.
- **Backend goes down mid-session**: Telemetry POSTs fail silently. When it comes back, the Bridge reconnects automatically.
- **Simulator drops**: The Bridge reports `simConnected: false` and waits. Auto-detect picks it up again when the sim returns.

---

## Project Layout

```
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
build.py               PyInstaller build script
build.bat              Windows build shortcut
build.sh               Linux build shortcut
installer/             Self-updating thin launcher (Linux/Windows)
```

---

## Configuration Files

| File | Location | Purpose |
|------|----------|---------|
| `.env` | Same directory as `bridge_app.py` | Server URL and optional settings |
| `config.json` | `~/.opensquawk-bridge/config.json` | Persisted settings (token, PTT trigger, actions, speech preference) |
| `models/` | `~/.opensquawk-bridge/models/` | Downloaded speech models (Piper TTS, Whisper STT) |
| `bridge-error.log` | `~/.opensquawk-bridge/bridge-error.log` | Startup and runtime error log |

---

## Tests

```bash
python -m pytest
```
