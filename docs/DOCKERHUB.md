# MaranSafe — Parental Control & Multi-Session Kids Desktop

MaranSafe gives children their own Linux desktop (XFCE, Firefox, LibreOffice, GCompris, Tux Paint, Thonny), reached over **Remote Desktop (RDP)** from any computer at home, and gives parents an **HTTPS dashboard** to decide when, how long and for what it can be used.

It is made of two images that work together:

| Image | Role |
|---|---|
| `maransafe-bureau` | The kids desktop: one Linux account and one isolated session per child |
| `maransafe-parents` | The parents dashboard: schedule, screen time, internet filtering, pause, messages, statistics |

Both images are published in two places, with the same content:

| | Docker Hub | GitHub Container Registry |
|---|---|---|
| Kids desktop | `elhajjaji/maransafe-bureau` | `ghcr.io/elhajjaji/maransafe-bureau` |
| Parents dashboard | `elhajjaji/maransafe-parents` | `ghcr.io/elhajjaji/maransafe-parents` |

Source code, full documentation and other installation modes (Hyper-V or KVM virtual machine, dedicated LAN address): <https://github.com/elhajjaji/maransafe>

## Start in 3 steps

You need Docker with Compose (Docker Desktop on Windows / macOS, or Docker Engine on Linux).

**1. Create an empty folder with two files.**

`docker-compose.yml` — download it:

```
curl -o docker-compose.yml https://raw.githubusercontent.com/elhajjaji/maransafe/1.0.1/deploy/docker/docker-compose.hub.yml
```

`.env` — choose the parent password (required: MaranSafe refuses to start without one):

```
MARANSAFE_PASSWORD=choose-a-parent-password
```

**2. Start.**

```
docker compose up -d
```

The first start downloads the images (about 1.1 GB to download, 2.8 GB on disk) and takes a few minutes.

**3. Open.**

- **Parents dashboard**: <https://localhost:8080> — login `parent` and your password. The certificate is created on your computer at first start, so the browser asks you to accept it once.
- **Kids desktop**: open *Remote Desktop Connection* (Windows), *Windows App* (macOS) or *Remmina* (Linux) on `localhost:3390`. From another computer at home, replace `localhost` with the address of the computer running Docker. Each child's login and password are on the **Accounts** page of the dashboard.

To stop: `docker compose down` (accounts, files and settings are kept in Docker volumes).

## Settings (`.env` file)

| Variable | Default | Meaning |
|---|---|---|
| `MARANSAFE_PASSWORD` | *(none, required)* | Parent password for the dashboard |
| `MARANSAFE_LOGIN` | `parent` | Parent login |
| `MARANSAFE_USERS` | `driss paul carole` | Child accounts created at first start (add or remove others in the dashboard) |
| `MARANSAFE_PORT` | `8080` | Dashboard port |
| `MARANSAFE_RDP_PORT` | `3390` | Remote Desktop port |
| `MARANSAFE_VERSION` | `1.0.1` | Image version |
| `MARANSAFE_REGISTRY` | `ghcr.io/elhajjaji` | Where the images are pulled from: `ghcr.io/elhajjaji` (GitHub Container Registry) or `elhajjaji` (Docker Hub) |

## Try it with demo data

A fresh installation has empty statistics. To see the dashboard filled with 14 days of invented activity:

```
curl -O https://raw.githubusercontent.com/elhajjaji/maransafe/1.0.1/demo/charger_demo.py
docker cp charger_demo.py maransafe-parents:/tmp/
docker exec maransafe-parents python3 /tmp/charger_demo.py
```

Remove it with `docker exec maransafe-parents python3 /tmp/charger_demo.py --effacer`. The script refuses to run on an installation that already has real statistics.

## Good to know

- **The parents image controls the kids desktop through the Docker socket** (`/var/run/docker.sock`), which gives it full control of Docker on that computer. Run it only on a computer you trust.
- The kids desktop needs the `NET_ADMIN` capability for per-child internet filtering.
- Internet filtering uses the CleanBrowsing Family DNS service. MaranSafe sends no telemetry; all data stays in your Docker volumes.
- Images are built for `linux/amd64`.
- MaranSafe is meant for parents and guardians supervising their own minor children.

## License

MaranSafe is licensed under the [Apache License 2.0](https://github.com/elhajjaji/maransafe/blob/main/LICENSE). The MaranSafe name and logo are not licensed under Apache 2.0 (Section 6): forks must use a different name and logo.

The images also contain third-party software (Debian, Firefox, LibreOffice, GCompris, xrdp and others), each under its own license. Inside each image: `/usr/share/doc/maransafe/` (license, notice, exact package list) and `/usr/share/doc/<package>/copyright`. Details and source-code offer: [NOTICE](https://github.com/elhajjaji/maransafe/blob/main/NOTICE).
