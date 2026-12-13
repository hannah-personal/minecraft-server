PAPER_API="https://fill.papermc.io/v3/projects/paper"
PAPER_AGENT="minecraft-server-image/1.0"

# Print "URL SHA256" for the newest stable build of a Minecraft version (empty if none)
paper_build() {
  BUILDS=$(curl -fsSL -A "$PAPER_AGENT" "$PAPER_API/versions/$1/builds?channel=STABLE")
  printf '%s' "$BUILDS" | jq -r '.[0] // empty | .downloads["server:default"]
    | "\(.url) \(.checksums.sha256)"'
}

install_paper() {
  if keep_installed paper && [ -f paper.jar ]; then
    echo "Paper $(installed_version paper) installed (set VERSION to change)"
    return
  fi

  # Release versions only, newest first
  PROJECT=$(curl -fsSL -A "$PAPER_AGENT" "$PAPER_API")
  RELEASES=$(printf '%s' "$PROJECT" | jq -r '.versions[][] | select(contains("-") | not)')

  WANTED="${VERSION:-LATEST}"
  BUILD=""
  if [ "$WANTED" = "LATEST" ]; then
    # Newest Minecraft version that has a stable Paper build
    for V in $RELEASES; do
      BUILD=$(paper_build "$V")
      if [ -n "$BUILD" ]; then WANTED="$V"; break; fi
    done
  elif echo "$RELEASES" | grep -qxF "$WANTED"; then
    BUILD=$(paper_build "$WANTED")
  fi

  if [ -z "$BUILD" ]; then
    echo "No stable Paper build for Minecraft $WANTED"
    exit 1
  fi

  if [ "$(installed_version paper)" = "$WANTED" ] && [ -f paper.jar ]; then
    echo "Paper $WANTED already installed"
    return
  fi

  VJSON=$(mojang_version_json "$WANTED")
  select_java "$WANTED" "$VJSON"

  echo "Installing Paper for Minecraft $WANTED..."
  clean_install
  download "${BUILD% *}" paper.jar "${BUILD#* }"
  echo "paper-$WANTED" > .installed
}