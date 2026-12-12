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

# --- Java version this image provides ---
JAVA_HAVE=$(java -XshowSettings:properties -version 2>&1 \
  | sed -n 's/.*java.specification.version = //p')

. /scripts/common.sh

case "$TYPE" in
  VANILLA)  . /scripts/vanilla.sh;  install_vanilla;  START_CMD="-jar server.jar" ;;
  FABRIC)   . /scripts/fabric.sh;   install_fabric;   START_CMD="-jar fabric-server.jar" ;;
  NEOFORGE) . /scripts/neoforge.sh; install_neoforge; START_CMD="@user_jvm_args.txt @$(neoforge_args)" ;;
  PAPER)    . /scripts/paper.sh;    install_paper;    START_CMD="-jar paper.jar" ;;
  FORGE)    . /scripts/forge.sh;    install_forge;    START_CMD="@user_jvm_args.txt @$(forge_args)" ;;
  *) echo "Unknown TYPE: $TYPE (use VANILLA, PAPER, FABRIC, FORGE or NEOFORGE)"; exit 1 ;;
esac

echo "Starting $TYPE with ${MEMORY} memory"
exec java -Xms"$MEMORY" -Xmx"$MEMORY" $START_CMD nogui