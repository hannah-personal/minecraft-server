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
| `TYPE` | No | `VANILLA` (default), `PAPER`, `FABRIC`, `FORGE`, `NEOFORGE` or `MODRINTH` |
| `MEMORY` | No  | Java heap size, e.g. `4G` (default `2G`) |
| `VERSION` | No | Minecraft version, e.g. `26.1`. Unset: install latest once, then stay on it. `LATEST`: update on every restart |
| `MODPACK` | For `MODRINTH` | Name from the pack's Modrinth URL, e.g. `cobbleverse`. Fabric packs only for now |
| `MODPACK_VERSION` | No | Pack version, e.g. `1.8.1`. Unset: install latest once, then stay on it. `LATEST`: update on every restart |
| `MODPACK_INCLUDE` | No | Comma-separated mods to install even though the pack marks them client-only. Matches the start of the file name, e.g. `athena,fusion` |

### Notes

- **Versions:** the installed version stays fixed unless you set `VERSION`. To upgrade, set `VERSION` to the new version (or `LATEST`) and restart. Never set an older version than the world was last played on, and back up `/data` before upgrading.
(For non-vanilla versions, we define latest to be the last stable release for that launcher, which is likely to be behind the vanilla latest version)
- **Console:** attach to the container (Portainer → Container → Attach) to run server commands such as `whitelist add <player>`.
- **Java:** the image includes Java 25, 21 and 17, and picks the right one for the Minecraft version. Minecraft 1.17 and newer is supported.
- **Modpacks:** the pack decides the Minecraft and loader versions, so `VERSION` is ignored. Players need the same pack version. Updating a pack overwrites its config files.
- **Data:** world, configs and logs live in `/data` (the host folder above).

## Development

`main` is protected: changes go through a pull request. Builds use the shared `docker-publish` workflow. Pull requests build the image as a check, and merging to `main` publishes it to GHCR.

## Modrinth Modpack Example:

My friends prefer to run modded via Modrinth as a launcher so I've added support for this, so it's easy to spin up a container based off a modpack. Example as follows:

Runs [COBBLEVERSE](https://modrinth.com/modpack/cobbleverse), a Fabric pack for
Minecraft 1.21.1. Create its own data folder first:

```sh
sudo mkdir -p /opt/minecraft/cobbleverse && sudo chown -R 1000:1000 /opt/minecraft/cobbleverse
```

```yaml
services:
  cobbleverse:
    image: ghcr.io/<your-github-username>/minecraft:latest
    container_name: minecraft-cobbleverse
    ports:
      - "25565:25565"
    environment:
      EULA: "TRUE"
      TYPE: "MODRINTH"
      MODPACK: "cobbleverse"
      MODPACK_VERSION: "1.8.1"
      MODPACK_INCLUDE: "athena,fusion"
      MEMORY: "6G"
    volumes:
      - /opt/minecraft/cobbleverse:/data
    tty: true
    stdin_open: true
    stop_grace_period: 60s
    restart: unless-stopped
```

- Players have to install the same pack version in the Modrinth app.
- `MODPACK_INCLUDE` is needed because the pack marks two mods the server requires as client-only.
- The first start takes a while: it downloads the pack and its mods, then creates the world.
- `MEMORY` is only Java's heap, so give the the host 1-2 GB more than that.