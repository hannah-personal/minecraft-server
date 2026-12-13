MODRINTH_API="https://api.modrinth.com/v2"
MODRINTH_AGENT="minecraft-server-image/1.0"

# pack_requires NAME: the version of NAME the pack asks for (empty if not listed)
pack_requires() {
  jq -r --arg n "$1" '.dependencies[$n] // empty' .modpack.json
}

# Install the exact Minecraft and loader versions the pack asks for
install_pack_loader() {
  VERSION=$(pack_requires minecraft)
  LOADER_VERSION=$(pack_requires fabric-loader)
  if [ -z "$LOADER_VERSION" ]; then
    echo "$MODPACK is not a Fabric pack. Only Fabric packs are supported so far."
    exit 1
  fi
  install_fabric
}

# True when MODPACK_INCLUDE is the same as at the last install
include_unchanged() {
  [ "$(cat .modpack-include 2>/dev/null || true)" = "${MODPACK_INCLUDE:-}" ]
}

install_modrinth() {
  if [ -z "${MODPACK:-}" ]; then
    echo "Set MODPACK to the name in the pack's Modrinth URL, e.g. cobbleverse"
    exit 1
  fi

  # .modpack holds what is installed, e.g. cobbleverse/1.8.1
  PACK_INSTALLED=$(cat .modpack 2>/dev/null || true)
  case "$PACK_INSTALLED" in
    ""|"$MODPACK/"*) ;;
    *) echo "This data folder already has $PACK_INSTALLED. Use a separate folder for $MODPACK."
       exit 1 ;;
  esac

  # Same rules as VERSION: unset keeps what is installed
  PACK_WANTED="${MODPACK_VERSION:-}"
  if [ -n "$PACK_INSTALLED" ]; then
    PACK_WANTED="${PACK_WANTED:-${PACK_INSTALLED#*/}}"
    if [ "$PACK_INSTALLED" = "$MODPACK/$PACK_WANTED" ] && include_unchanged; then
      echo "Modpack $PACK_INSTALLED installed (set MODPACK_VERSION to change)"
      install_pack_loader
      return
    fi
  fi

  if ! PACK_LIST=$(curl -fsSL -A "$MODRINTH_AGENT" \
      "$MODRINTH_API/project/$MODPACK/version?include_changelog=false"); then
    echo "Could not get modpack '$MODPACK' from Modrinth. Check the name."
    exit 1
  fi

  if [ -z "$PACK_WANTED" ] || [ "$PACK_WANTED" = "LATEST" ]; then
    PACK=$(printf '%s' "$PACK_LIST" | jq -c \
      '[.[] | select(.version_type == "release")][0] // .[0] // empty')
  else
    PACK=$(printf '%s' "$PACK_LIST" | jq -c --arg v "$PACK_WANTED" \
      '[.[] | select(.version_number == $v)][0] // empty')
  fi
  if [ -z "$PACK" ]; then
    echo "No version ${PACK_WANTED:-LATEST} of modpack $MODPACK"
    exit 1
  fi

  PACK_WANTED=$(printf '%s' "$PACK" | jq -r '.version_number')
  if [ "$PACK_INSTALLED" = "$MODPACK/$PACK_WANTED" ] && include_unchanged; then
    echo "Modpack $PACK_INSTALLED already installed"
    install_pack_loader
    return
  fi

  echo "Installing modpack $MODPACK $PACK_WANTED..."
  PACK_URL=$(printf '%s' "$PACK" | jq -r '.files | (map(select(.primary))[0] // .[0]) | .url')
  PACK_SHA=$(printf '%s' "$PACK" | jq -r '.files | (map(select(.primary))[0] // .[0]) | .hashes.sha1')
  download "$PACK_URL" .modpack.mrpack "$PACK_SHA"

  # From here the old install is being replaced
  rm -f .modpack .installed
  unzip -p .modpack.mrpack modrinth.index.json > .modpack.json
  install_pack_loader

  # Files the server needs, one per line: path, sha1, url (tab-separated).
  # MODPACK_INCLUDE adds mods the pack wrongly marks as client-only.
  jq -r --arg extra "${MODPACK_INCLUDE:-}" '
    ($extra | ascii_downcase | split(",") | map(gsub("\\s"; "")) | map(select(. != ""))) as $names
    | .files[]
    | (.path | split("/") | last | ascii_downcase) as $file
    | select(.env.server != "unsupported" or any($names[]; . as $n | $file | startswith($n)))
    | select(.path | test("^(resourcepacks|shaderpacks)/") | not)
    | [.path, .hashes.sha1, .downloads[0]] | @tsv' .modpack.json > .modpack-downloads
  cut -f1 .modpack-downloads > .modpack-files.new

  # Files bundled inside the pack, minus the ones only players use
  rm -rf .modpack-tmp
  unzip -q .modpack.mrpack -d .modpack-tmp
  for D in overrides server-overrides; do
    if [ -d ".modpack-tmp/$D" ]; then
      rm -rf ".modpack-tmp/$D/resourcepacks" ".modpack-tmp/$D/shaderpacks"
      (cd ".modpack-tmp/$D" && find mods datapacks -type f 2>/dev/null) >> .modpack-files.new || true
    fi
  done

  # Never write outside /data
  if grep -qE '^/|(^|/)\.\.(/|$)|\\' .modpack-files.new; then
    echo "Modpack contains an unsafe file path, refusing to install"
    exit 1
  fi

  # Remove mods and datapacks the previous pack version had but this one doesn't
  if [ -f .modpack-files ]; then
    grep -vxFf .modpack-files.new .modpack-files | while IFS= read -r F; do rm -f "$F"; done
  fi
  mv .modpack-files.new .modpack-files

  echo "Downloading $(wc -l < .modpack-downloads) files..."
  TAB=$(printf '\t')
  while IFS="$TAB" read -r F SHA URL; do
    # Already here from an earlier attempt or pack version
    if [ -f "$F" ] && [ "$(sha1sum "$F" | cut -d' ' -f1)" = "$SHA" ]; then continue; fi
    case "$URL" in
      https://cdn.modrinth.com/*|https://github.com/*|https://raw.githubusercontent.com/*|https://gitlab.com/*) ;;
      *) echo "Refusing to download from $URL"; exit 1 ;;
    esac
    mkdir -p "$(dirname "$F")"
    download "$URL" "$F" "$SHA"
  done < .modpack-downloads

  for D in overrides server-overrides; do
    if [ -d ".modpack-tmp/$D" ]; then cp -R ".modpack-tmp/$D/." .; fi
  done

  rm -rf .modpack-tmp .modpack.mrpack .modpack-downloads
  printf '%s' "${MODPACK_INCLUDE:-}" > .modpack-include
  echo "$MODPACK/$PACK_WANTED" > .modpack
}