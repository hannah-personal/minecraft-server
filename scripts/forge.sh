FORGE_PROMOS="https://files.minecraftforge.net/net/minecraftforge/forge/promotions_slim.json"
FORGE_MAVEN="https://maven.minecraftforge.net/net/minecraftforge/forge"

# Path to the launch arguments file the installer generates
forge_args() {
  for f in libraries/net/minecraftforge/forge/*/unix_args.txt; do
    if [ -f "$f" ]; then echo "$f"; return; fi
  done
}

install_forge() {
  if keep_installed forge && [ -n "$(forge_args)" ]; then
    echo "Forge $(installed_version forge) installed (set VERSION to change)"
    return
  fi

  PROMOS=$(curl -fsSL "$FORGE_PROMOS")
  WANTED="${VERSION:-LATEST}"
  if [ "$WANTED" = "LATEST" ]; then
    # Newest Minecraft version with a recommended Forge build
    WANTED=$(printf '%s' "$PROMOS" | jq -r '.promos | keys[]
      | select(endswith("-recommended")) | rtrimstr("-recommended")' | sort -V | tail -n 1)
  fi

  # Recommended build, or the latest one if that version has no recommended build
  BUILD=$(printf '%s' "$PROMOS" | jq -r --arg v "$WANTED" \
    '.promos[$v + "-recommended"] // .promos[$v + "-latest"] // empty')
  if [ -z "$BUILD" ]; then
    echo "No Forge release for Minecraft $WANTED"
    exit 1
  fi

  if [ "$(installed_version forge)" = "$WANTED" ] && [ -n "$(forge_args)" ]; then
    echo "Forge $WANTED already installed"
    return
  fi

  VJSON=$(mojang_version_json "$WANTED")
  select_java "$WANTED" "$VJSON"

  echo "Installing Forge $BUILD for Minecraft $WANTED..."
  clean_install
  URL="$FORGE_MAVEN/$WANTED-$BUILD/forge-$WANTED-$BUILD-installer.jar"
  SHA1=$(curl -fsSL "$URL.sha1")
  download "$URL" forge-installer.jar "$SHA1"
  "$(java_bin)" -jar forge-installer.jar --installServer
  rm -f forge-installer.jar forge-installer.jar.log installer.log
  echo "forge-$WANTED" > .installed
}