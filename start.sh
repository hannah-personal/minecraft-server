#!/bin/sh
set -eu
cd /data

TYPE="${TYPE:-VANILLA}"
MEMORY="${MEMORY:-2G}"

# --- EULA: must be accepted explicitly ---
if [ "${EULA:-}" != "TRUE" ]; then
  echo "You must accept the Minecraft EULA (https://aka.ms/MinecraftEULA) by setting EULA=TRUE"
  exit 1
fi
echo "eula=true" > eula.txt

. /scripts/common.sh

# --- Install the chosen server type and set how to launch it ---
case "$TYPE" in
  VANILLA)  . /scripts/vanilla.sh;  install_vanilla;  START_CMD="-jar server.jar" ;;
  FABRIC)   . /scripts/fabric.sh;   install_fabric;   START_CMD="-jar fabric-server.jar" ;;
  NEOFORGE) . /scripts/neoforge.sh; install_neoforge; START_CMD="@user_jvm_args.txt @$(neoforge_args)" ;;
  PAPER)    . /scripts/paper.sh;    install_paper;    START_CMD="-jar paper.jar" ;;
  FORGE)    . /scripts/forge.sh;    install_forge;    START_CMD="@user_jvm_args.txt @$(forge_args)" ;;
  MODRINTH) . /scripts/fabric.sh; . /scripts/modrinth.sh; install_modrinth; START_CMD="-jar fabric-server.jar" ;;
  *) echo "Unknown TYPE: $TYPE (use VANILLA, PAPER, FABRIC, FORGE, NEOFORGE or MODRINTH)"; exit 1 ;;
esac

# --- Launch with the Java picked during install ---
JAVA=$(java_bin)
echo "Starting $TYPE with ${MEMORY} memory ($JAVA)"
exec "$JAVA" -Xms"$MEMORY" -Xmx"$MEMORY" $START_CMD nogui