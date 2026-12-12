# Minecraft Server

Lightweight customisable Minecraft server instance for spinning up in Portainer.

## Usage

Create the data folder on the host (one-off):

```sh
sudo mkdir -p /opt/minecraft/data && sudo chown -R 1000:1000 /opt/minecraft/data
```

Then deploy as a Docker Compose stack (e.g. in Portainer):

```yaml
services:
  minecraft:
    image: ghcr.io/<your-github-username>/minecraft:latest
    container_name: minecraft
    ports:
      - "25565:25565"
    environment:
      EULA: "TRUE"
      TYPE: "VANILLA"
      MEMORY: "4G"
    volumes:
      - /opt/minecraft/data:/data
    tty: true
    stdin_open: true
    stop_grace_period: 60s
    restart: unless-stopped
```

### Environment variables

| Variable | Required | Description |
|----------|----------|-------------|
| `EULA`   | Yes | Must be `TRUE` to accept the [Minecraft EULA](https://aka.ms/MinecraftEULA) |
| `TYPE` | No | `VANILLA` (default), `PAPER`, `FABRIC`, `FORGE` or `NEOFORGE` |
| `MEMORY` | No  | Java heap size, e.g. `4G` (default `2G`) |
| `VERSION` | No | Minecraft version, e.g. `26.1`. Unset: install latest once, then stay on it. `LATEST`: update on every restart |

### Notes

- **Versions:** the installed version stays fixed unless you set `VERSION`. To upgrade, set `VERSION` to the new version (or `LATEST`) and restart. Never set an older version than the world was last played on, and back up `/data` before upgrading.
(For non-vanilla versions, we define latest to be the last stable release for that launcher, which is likely to be behind the vanilla latest version)
- **Console:** attach to the container (Portainer → Container → Attach) to run server commands such as `whitelist add <player>`.
- **Java:** the image ships Java 25. If a future release needs newer Java, the server refuses to start with a clear message until the base image is updated.
- **Data:** world, configs and logs live in `/data` (the host folder above).

## Development

`main` is protected: changes go through a pull request. Pull requests build the image as a check; merging to `main` builds and publishes it to GHCR.

