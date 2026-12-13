NEOFORGE_MAVEN="https://maven.neoforged.net"
NEOFORGE_VERSIONS="$NEOFORGE_MAVEN/api/maven/versions/releases/net/neoforged/neoforge"

# NeoForge builds are numbered after Minecraft:
#   26.3 -> 26.3.0.x    26.1.2 -> 26.1.2.x    1.21.1 -> 21.1.x    1.21 -> 21.0.x
neoforge_prefix() {
  case "$1" in
    1.*.*) echo "${1#1.}." ;;
    1.*)   echo "${1#1.}.0." ;;
    *.*.*) echo "$1." ;;
    *)     echo "$1.0." ;;
  esac
}

# Path to the launch arguments file the installer generates
neoforge_args() {
  for f in libraries/net/neoforged/neoforge/*/unix_args.txt; do
    if [ -f "$f" ]; then echo "$f"; return; fi
  done
}

install_neoforge() {
  if keep_installed neoforge && [ -n "$(neoforge_args)" ]; then
    echo "NeoForge $(installed_version neoforge) installed (set VERSION to change)"
    return
  fi

  # Stable builds only: skip anything with a suffix like -beta or -alpha
  STABLE=$(curl -fsSL "$NEOFORGE_VERSIONS" | jq -r '.versions[] | select(contains("-") | not)')

  WANTED="${VERSION:-LATEST}"
  if [ "$WANTED" = "LATEST" ]; then
    NF=$(echo "$STABLE" | tail -n 1)
    WANTED=$(echo "$NF" | cut -d. -f1-3 | sed 's/\.0$//')
  else
    NF=$(echo "$STABLE" | awk -v p="$(neoforge_prefix "$WANTED")" 'index($0, p) == 1' | tail -n 1)
  fi

  if [ -z "$NF" ]; then
    echo "No stable NeoForge release for Minecraft $WANTED yet"
    exit 1
  fi

  if [ "$(installed_version neoforge)" = "$WANTED" ] && [ -n "$(neoforge_args)" ]; then
    echo "NeoForge $WANTED already installed"
    return
  fi

  VJSON=$(mojang_version_json "$WANTED")
  select_java "$WANTED" "$VJSON"

  echo "Installing NeoForge $NF for Minecraft $WANTED..."
  clean_install
  URL="$NEOFORGE_MAVEN/releases/net/neoforged/neoforge/$NF/neoforge-$NF-installer.jar"
  SHA1=$(curl -fsSL "$URL.sha1")
  download "$URL" neoforge-installer.jar "$SHA1"
  "$(java_bin)" -jar neoforge-installer.jar --installServer
  rm -f neoforge-installer.jar neoforge-installer.jar.log installer.log
  echo "neoforge-$WANTED" > .installed
}