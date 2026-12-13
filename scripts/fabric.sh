FABRIC_META="https://meta.fabricmc.net/v2/versions"

install_fabric() {
  if keep_installed fabric && [ -f fabric-server.jar ]; then
    echo "Fabric $(installed_version fabric) installed (set VERSION to change)"
    return
  fi

  GAMES=$(curl -fsSL "$FABRIC_META/game")
  WANTED="${VERSION:-LATEST}"
  if [ "$WANTED" = "LATEST" ]; then
    # Newest stable Minecraft version Fabric supports
    WANTED=$(printf '%s' "$GAMES" | jq -r '[.[] | select(.stable)][0].version')
  fi

  if ! printf '%s' "$GAMES" | jq -e --arg v "$WANTED" 'any(.[]; .version == $v)' >/dev/null; then
    echo "Fabric does not support Minecraft $WANTED"
    exit 1
  fi

  if [ "$(installed_version fabric)" = "$WANTED" ] && [ -f fabric-server.jar ]; then
    echo "Fabric $WANTED already installed"
    return
  fi

  VJSON=$(mojang_version_json "$WANTED")
  select_java "$WANTED" "$VJSON"

  # Modpacks set LOADER_VERSION; otherwise use the newest stable loader
  LOADER="${LOADER_VERSION:-}"
  if [ -z "$LOADER" ]; then
    LOADER=$(curl -fsSL "$FABRIC_META/loader" | jq -r '[.[] | select(.stable)][0].version')
  fi
  INSTALLER=$(curl -fsSL "$FABRIC_META/installer" | jq -r '[.[] | select(.stable)][0].version')

  echo "Installing Fabric for Minecraft $WANTED (loader $LOADER)..."
  clean_install
  download "$FABRIC_META/loader/$WANTED/$LOADER/$INSTALLER/server/jar" fabric-server.jar
  echo "fabric-$WANTED" > .installed
}