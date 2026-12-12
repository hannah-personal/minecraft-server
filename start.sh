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

case "$TYPE" in
  VANILLA) . /scripts/vanilla.sh;  install_vanilla;  START_CMD="-jar server.jar" ;;
  *) echo "Unknown TYPE: $TYPE"; exit 1 ;;
esac

echo "Starting $TYPE with ${MEMORY} memory"
exec java -Xms"$MEMORY" -Xmx"$MEMORY" $START_CMD nogui