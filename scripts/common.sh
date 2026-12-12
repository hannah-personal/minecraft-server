# Shared helpers, sourced by start.sh

MOJANG_MANIFEST="https://piston-meta.mojang.com/mc/game/version_manifest_v2.json"

# Version recorded for a type in .installed (empty if none, or a different type)
installed_version() {
  sed -n "s/^$1-//p" .installed 2>/dev/null || true
}

# True when VERSION is unset and this type is already installed
keep_installed() {
  [ -z "${VERSION:-}" ] && [ -n "$(installed_version "$1")" ]
}

# Print Mojang's metadata JSON for a Minecraft version
mojang_version_json() {
  VURL=$(curl -fsSL "$MOJANG_MANIFEST" | jq -r --arg v "$1" \
    '.versions[] | select(.id == $v) | .url')
  if [ -z "$VURL" ]; then
    echo "Unknown Minecraft version: $1" >&2
    exit 1
  fi
  curl -fsSL "$VURL"
}

# check_java MC_VERSION VERSION_JSON: stop if this image's Java is too old
check_java() {
  NEEDED=$(echo "$2" | jq -r '.javaVersion.majorVersion')
  if [ "$JAVA_HAVE" -lt "$NEEDED" ]; then
    echo "Minecraft $1 needs Java $NEEDED, image has Java $JAVA_HAVE. Update the base image."
    exit 1
  fi
}

# download URL DEST [HASH]: download, verify SHA-1 or SHA-256 if given, then move into place
download() {
  HASH="${3:-}"
  curl -fsSL -o "$2.tmp" "$1"
  case "${#HASH}" in
    0)  ;;
    40) echo "$HASH  $2.tmp" | sha1sum -c - ;;
    64) echo "$HASH  $2.tmp" | sha256sum -c - ;;
    *)  echo "Unexpected hash for $2: $HASH"; exit 1 ;;
  esac
  mv "$2.tmp" "$2"
}

# Remove server files from a previous install. Worlds and configs are kept.
clean_install() {
  rm -rf server.jar fabric-server.jar paper.jar forge-*-shim.jar \
         .fabric cache libraries versions run.sh run.bat user_jvm_args.txt
}