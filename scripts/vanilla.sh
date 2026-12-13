install_vanilla() {
  if keep_installed vanilla && [ -f server.jar ]; then
    echo "Vanilla $(installed_version vanilla) installed (set VERSION to change)"
    return
  fi

  WANTED="${VERSION:-LATEST}"
  if [ "$WANTED" = "LATEST" ]; then
    WANTED=$(curl -fsSL "$MOJANG_MANIFEST" | jq -r '.latest.release')
  fi

  if [ "$(installed_version vanilla)" = "$WANTED" ] && [ -f server.jar ]; then
    echo "Vanilla $WANTED already installed"
    return
  fi

  VJSON=$(mojang_version_json "$WANTED")
  select_java "$WANTED" "$VJSON"

  echo "Installing Vanilla $WANTED..."
  clean_install
  URL=$(printf '%s' "$VJSON" | jq -r '.downloads.server.url')
  SHA1=$(printf '%s' "$VJSON" | jq -r '.downloads.server.sha1')
  download "$URL" server.jar "$SHA1"
  echo "vanilla-$WANTED" > .installed
}