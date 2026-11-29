# MaranSafe — Parental Control & Multi-Session Kids Desktop

[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)
[![Docker Hub](https://img.shields.io/badge/Docker_Hub-elhajjaji%2Fmaransafe-2496ED?logo=docker&logoColor=white)](https://hub.docker.com/r/elhajjaji/maransafe-bureau)
[![GHCR](https://img.shields.io/badge/GHCR-ghcr.io%2Felhajjaji%2Fmaransafe-181717?logo=github)](https://github.com/elhajjaji/maransafe/pkgs/container/maransafe-bureau)
[![Start guide](https://img.shields.io/badge/Start_in-3_steps-5cb013)](docs/DOCKERHUB.md)

| | Docker Hub | GitHub Container Registry |
|---|---|---|
| Kids desktop | [`elhajjaji/maransafe-bureau`](https://hub.docker.com/r/elhajjaji/maransafe-bureau) | [`ghcr.io/elhajjaji/maransafe-bureau`](https://github.com/elhajjaji/maransafe/pkgs/container/maransafe-bureau) |
| Parents dashboard | [`elhajjaji/maransafe-parents`](https://hub.docker.com/r/elhajjaji/maransafe-parents) | [`ghcr.io/elhajjaji/maransafe-parents`](https://github.com/elhajjaji/maransafe/pkgs/container/maransafe-parents) |

![MaranSafe](app/assets/banniere.jpeg)

**MaranSafe** provides an isolated, multi-user Linux desktop environment (XFCE, Firefox, LibreOffice, GCompris, Tux Paint, Thonny) accessed over **Remote Desktop (RDP)** and managed in real time from an **HTTPS web dashboard** built for parents.

---

## Quick Start (Docker)

Deploy MaranSafe in minutes without creating a virtual machine.

### Published images (no build)

Images are published on GitHub Container Registry (`ghcr.io/elhajjaji/maransafe-bureau`, `ghcr.io/elhajjaji/maransafe-parents`) and on Docker Hub.

```bash
mkdir maransafe && cd maransafe
curl -o docker-compose.yml https://raw.githubusercontent.com/elhajjaji/maransafe/1.0.1/deploy/docker/docker-compose.hub.yml
echo "MARANSAFE_PASSWORD=choose-a-parent-password" > .env
docker compose up -d
```

- **Parents Dashboard**: `https://localhost:8080` (login `parent`)
- **Kids Desktop (RDP)**: `localhost:3390`

Step-by-step instructions and settings: [docs/DOCKERHUB.md](docs/DOCKERHUB.md). The sections below build the images from source instead.

### Windows (Docker Desktop)

```powershell
git clone https://github.com/elhajjaji/maransafe.git
cd maransafe\deploy\docker
copy .env.example .env
# Edit .env to set MARANSAFE_LOGIN and MARANSAFE_PASSWORD
docker compose -f docker-compose.windows.yml up -d --build
```

- **Parents Dashboard**: `https://localhost:8080`
- **Kids Desktop (RDP)**: `127.0.0.1:3390` *(or check the **RDP** tooltip on each child's card)*

### Linux Host (Dedicated LAN IP via `ipvlan` L2)

```bash
git clone https://github.com/elhajjaji/maransafe.git
cd maransafe/deploy/docker
cp .env.example .env
# Edit .env: set MARANSAFE_LAN_IP (e.g. 192.168.1.50), MARANSAFE_LAN_IFACE, MARANSAFE_LOGIN, MARANSAFE_PASSWORD
docker compose up -d --build
```

- **Parents Dashboard**: `https://<MARANSAFE_LAN_IP>:8080`
- **Kids Desktop (RDP)**: `<MARANSAFE_LAN_IP>:3389`

---

## Key Features

- **Per-Child Isolated Sessions**: Dedicated Linux accounts with separate home directories (`noexec` enforced when enabled), per-user `iptables` + `dnsmasq` DNS filtering, and independent screen-time tracking.
- **Minute-Precision Weekly Schedule**:
  - **Green (Full Access)**: Unrestricted desktop and internet access.
  - **Orange (Restricted Access)**: Allowed apps & websites only, with daily per-app/per-site time quotas.
  - **Red (Locked)**: No login allowed; active sessions receive a 1-minute warning before automatic logout.
- **Live Parent Controls**: Instant **Pause** (locks keyboard/mouse without closing open work), **+30 min Bonus**, **Send Message** popup, **Force Logout**, and **RDP connection tooltip** (`host:port` + username) directly on each child's card.
- **Built-in App & Language Management**: Install/remove curated educational or coding apps (e.g., VS Code, Scratch) and set per-child desktop languages (10+ languages supported).
- **3 Flexible Deployment Modes**: Windows Hyper-V VM, 100% Docker (Linux `ipvlan` L2 dedicated LAN IP or Windows Docker Desktop), or Linux KVM/libvirt VM.

---

## How MaranSafe Works

![How MaranSafe Works](docs/maransafe-usage.jpg)

### Architecture

```mermaid
flowchart LR
    P["Parents (Browser / Phone)<br/>HTTPS :8080"] -->|Basic Auth + TLS| MP["maransafe-parents<br/>(Python Web Dashboard)"]
    C["Children (Windows App / RDP)<br/>RDP :3389 or :3390"] -->|XRDP Session| BE["bureau-enfants<br/>(Debian + XFCE + iptables/dnsmasq)"]
    MP -->|Controls via docker.sock<br/>rules, quotas, pause, stats| BE
```

### Daily Usage Workflow

```mermaid
sequenceDiagram
    actor Parent
    participant Dashboard as Parents Dashboard (HTTPS :8080)
    participant Desktop as Kids Desktop (RDP)
    actor Child

    Parent->>Dashboard: 1. Set weekly schedule (Green/Orange/Red), app & site rules
    Parent->>Dashboard: 2. Hover/click the RDP badge on a child's card to get host:port & login
    Child->>Desktop: 3. Connect via Windows App / Remote Desktop (RDP)
    Dashboard-->>Desktop: 4. Enforce rules, DNS filtering & daily quotas every few seconds
    Parent->>Dashboard: 5. Monitor live activity, grant +30 min bonus, Pause, or send a message
```

---

## Quick Start Guide (Using the App)

1. **Open the Parents Dashboard**:
   - Navigate to `https://<HOST_OR_LAN_IP>:8080` in your browser and accept the self-signed certificate (or install it from the **Help** page).
   - Sign in with `MARANSAFE_LOGIN` / `MARANSAFE_PASSWORD` configured in your `.env` (Docker) or `config.env` (VM).
2. **Check Child Credentials & RDP Address**:
   - Go to **Home** or **Accounts** (`Comptes`).
   - Hover or click the **RDP** pill on any child's card to copy the exact **Address (`host:port`)** and **Username**.
   - View or change the child's password from the **Accounts** page (or `•••` menu on Home).
3. **Connect a Child via RDP (Windows App / Remote Desktop)**:
   - Open **Windows App** (or `mstsc.exe`), add a PC with the address shown in the **RDP** tooltip (e.g. `192.168.1.50:3389` on Linux Docker/VM, or `127.0.0.1:3390` on Windows Docker Desktop).
   - Sign in with the child's username (`driss`, `paul`, `carole`, or any account you added) and password.
4. **Configure Rules & Schedules**:
   - **Planning**: Paint 15-minute blocks across the week in **Green**, **Orange**, or **Red**.
   - **Rules**: Choose which websites and applications are blocked or time-limited during **Orange** hours.
   - **Stats**: View daily/weekly screen time per child, top apps, and visited domains.

---

## 3 Deployment Modes

```mermaid
flowchart TD
    M["Choose Your Deployment Mode"] --> M1["Mode 1: Windows VM (Hyper-V)<br/>Dedicated LAN IP via Wi-Fi/Ethernet bridge"]
    M --> M2["Mode 2: 100% Docker<br/>Fastest setup, zero VM overhead"]
    M --> M3["Mode 3: Linux VM (KVM / libvirt)<br/>Dedicated LAN IP via br0 bridge"]
    M2 --> M2L["Linux Host: ipvlan L2<br/>Dedicated LAN IP (e.g. 192.168.1.50)"]
    M2 --> M2W["Windows / macOS Docker Desktop<br/>Bridge mode (localhost:8080 & :3390)"]
```

### Mode 1 — Windows VM (Hyper-V)
1. Copy `deploy/vm-common/config.env.example` to `deploy/vm-common/config.env` and customize if needed.
2. Create the Debian VM (Administrator PowerShell):
   ```powershell
   powershell -ExecutionPolicy Bypass -File deploy\vm-windows\creer_vm.ps1
   ```
3. Deploy MaranSafe (Git Bash):
   ```bash
   bash deploy/vm-common/installer_controle.sh
   ```
- **Parents Dashboard**: `https://<VM_IP>:8080`
- **Kids Desktop (RDP)**: `<VM_IP>:3389`

To bring an existing VM back up (VM no longer registered in Hyper-V, moved to another disk, changed IP address), run `deploy\vm-windows\demarrer_vm.ps1`: it reads `config.env` (`MARANSAFE_VM_DIR`, `MARANSAFE_VM_SWITCH`), repairs what is needed, starts the VM and checks the dashboard and Remote Desktop. Add `-Verifier` to see what it would do without changing anything.

### Mode 2 — 100% Docker

#### Option A: Linux Host (Dedicated LAN IP via `ipvlan` L2)
Gives `bureau-enfants` and `maransafe-parents` their own IP address on your home network, distinct from the host machine:
```bash
cd deploy/docker
cp .env.example .env   # set MARANSAFE_LAN_IP (e.g. 192.168.1.50), MARANSAFE_LAN_IFACE, MARANSAFE_LOGIN, MARANSAFE_PASSWORD
docker compose up -d --build
```
- **Parents Dashboard**: `https://<MARANSAFE_LAN_IP>:8080`
- **Kids Desktop (RDP)**: `<MARANSAFE_LAN_IP>:3389`

#### Option B: Docker Desktop on Windows / macOS (`bridge` + port forwarding)
```powershell
cd deploy/docker
copy .env.example .env
docker compose -f docker-compose.windows.yml up -d --build
```
- **Parents Dashboard**: `https://localhost:8080`
- **Kids Desktop (RDP)**: `127.0.0.1:3390` *(port `3390` is used by default to avoid conflicting with Windows' built-in RDP service on `3389`)*

### Mode 3 — Linux VM (KVM / libvirt)
1. Copy `deploy/vm-common/config.env.example` to `deploy/vm-common/config.env` (set `MARANSAFE_BRIDGE=br0`).
2. Create the Debian 12 VM bridged to your LAN:
   ```bash
   bash deploy/vm-linux/creer_vm_linux.sh
   ```
3. Set `MARANSAFE_VM_IP` in `deploy/vm-common/config.env`, then deploy:
   ```bash
   bash deploy/vm-common/installer_controle.sh
   ```
- **Parents Dashboard**: `https://<VM_IP>:8080`
- **Kids Desktop (RDP)**: `<VM_IP>:3389`

---

## Demo Data & Tests

### Demo data set

A fresh installation has empty statistics. `demo/charger_demo.py` fills the dashboard with 14 days of invented activity (apps, sites, events, resources) for the existing child accounts, plus sample rules (school-week schedule and screen time for the first account, YouTube limited to 30 minutes):

```bash
docker cp demo/charger_demo.py maransafe-parents:/tmp/
docker exec maransafe-parents python3 /tmp/charger_demo.py            # load
docker exec maransafe-parents python3 /tmp/charger_demo.py --effacer  # remove, previous rules restored
```

It refuses to run when real statistics already exist (override with `--force`). To build your own data set, copy the script and change the `APPLIS` and `PAGES` lists, the number of days (`JOURS`) or the rules written by `regles()`.

### Automated tests

- **Translations**: `python app/i18n/verifier.py <language> <keys file>` checks a translation catalogue (every phrase translated, placeholders kept); `tests/i18n_parcours.py` collects the phrases shown by the dashboard pages.
- **End-to-end scenario**: `tests/scenario.py` opens real Remote Desktop sessions and drives the dashboard like a parent would (accounts, schedule, filtering, pause, messages, statistics). In Docker mode it runs in a separate Compose project with its own volumes, never on a real installation; the full procedure is at the top of [`deploy/docker/docker-compose.test.yml`](deploy/docker/docker-compose.test.yml). The report (`rapport.html` with screenshots) is written to the `tests_out` volume.

---

## Project Structure

| Directory | Purpose |
|---|---|
| `app/` | Parents web dashboard source (`tableau.py`, `logique.py`, `style.py`, `i18n/`, `assets/`, `Dockerfile`) |
| `bureau/` | Base OS image for the kids desktop (`Dockerfile`, `entrypoint.sh`, `logiciels.sh`, `firefox-net.c`, `sans-internet*.c`, `xfce/`) |
| `deploy/docker/` | Docker Compose setups (`docker-compose.yml`, `docker-compose.windows.yml`, `docker-compose.hub.yml` for the published images, `docker-compose.test.yml`, `.env.example`) |
| `deploy/vm-windows/` | Hyper-V scripts for Windows hosts (`creer_vm.ps1`, `demarrer_vm.ps1`, `charge_hote.ps1`, diagnostics) |
| `deploy/vm-linux/` | KVM/libvirt script for Linux hosts (`creer_vm_linux.sh`) |
| `deploy/vm-common/` | Shared VM provisioning & maintenance scripts (`installer_controle.sh`, `installer_tableau.sh`, `config.env.example`) |
| `demo/` | Demo data set for the dashboard (`charger_demo.py`) |
| `docs/` | Documentation assets, illustrations, Docker Hub description |
| `tests/` | Automated end-to-end & i18n tests |

---

## Security & Local Secrets

- Secrets (`deploy/vm-common/build/`, `deploy/vm-common/seed/`, `deploy/vm-common/config.env`, `.env`, `deploy/docker/.env`) are excluded via `.gitignore` and never committed.
- Parent credentials in Docker mode are read from `MARANSAFE_LOGIN` and `MARANSAFE_PASSWORD` in `deploy/docker/.env`.

## License

Licensed under the [Apache License 2.0](LICENSE). Copyright 2026 AbdERRAHMAN EL HAJJAJI.

- The **MaranSafe name and logo** are not licensed under Apache 2.0 (Section 6): forks must use a different name and logo. See [NOTICE](NOTICE).
- The **Docker images** also contain third-party software (Debian, Firefox, LibreOffice, GCompris, xrdp…) under their own licenses: see [NOTICE](NOTICE).
