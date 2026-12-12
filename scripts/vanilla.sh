install_vanilla() {
  INSTALLED=$(sed -n 's/^vanilla-//p' .installed 2>/dev/null || true)
  WANTED="${VERSION:-}"

  # No version requested and one already installed: keep it, don't touch the network
  if [ -z "$WANTED" ] && [ -n "$INSTALLED" ] && [ -f server.jar ]; then
    echo "Vanilla $INSTALLED installed (set VERSION to change)"
    return
  fi

  MANIFEST=$(curl -fsSL https://piston-meta.mojang.com/mc/game/version_manifest_v2.json)
  if [ -z "$WANTED" ] || [ "$WANTED" = "LATEST" ]; then
    WANTED=$(echo "$MANIFEST" | jq -r '.latest.release')
  fi

  if [ -f server.jar ] && [ "$INSTALLED" = "$WANTED" ]; then
    echo "Vanilla $WANTED already installed"
    return
  fi

  VURL=$(echo "$MANIFEST" | jq -r --arg v "$WANTED" \
    '.versions[] | select(.id == $v) | .url')
  if [ -z "$VURL" ]; then
    echo "Unknown Minecraft version: $WANTED"
    exit 1
  fi
  VJSON=$(curl -fsSL "$VURL")

  JAVA_NEEDED=$(echo "$VJSON" | jq -r '.javaVersion.majorVersion')
  if [ "$JAVA_HAVE" -lt "$JAVA_NEEDED" ]; then
    echo "Minecraft $WANTED needs Java $JAVA_NEEDED, image has Java $JAVA_HAVE. Update the base image."
    exit 1
  fi

  echo "Downloading Vanilla $WANTED..."
  URL=$(echo "$VJSON" | jq -r '.downloads.server.url')
  SHA1=$(echo "$VJSON" | jq -r '.downloads.server.sha1')
  curl -fsSL -o server.jar.tmp "$URL"
  echo "$SHA1  server.jar.tmp" | sha1sum -c -
  mv server.jar.tmp server.jar
  echo "vanilla-$WANTED" > .installed
}