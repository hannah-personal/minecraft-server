# Shared helpers, sourced by start.sh

MOJANG_MANIFEST="https://piston-meta.mojang.com/mc/game/version_manifest_v2.json"

# Version recorded for a type in .installed (empty if none, or a different type)
installed_version() {
  sed -n "s/^$1-//p" .installed 2>/dev/null || true
}

# True when this type is installed and VERSION is unset or already matches
keep_installed() {
  CURRENT=$(installed_version "$1")
  [ -n "$CURRENT" ] && { [ -z "${VERSION:-}" ] || [ "$VERSION" = "$CURRENT" ]; }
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

# select_java MC_VERSION VERSION_JSON: pick the Java this Minecraft version needs
select_java() {
  NEEDED=$(printf '%s' "$2" | jq -r '.javaVersion.majorVersion // 8')
  if [ "$NEEDED" -lt 16 ]; then
    echo "Minecraft $1 is too old. This image supports 1.17 and newer."
    exit 1
  elif [ "$NEEDED" -le 17 ]; then JAVA_VERSION=17
  elif [ "$NEEDED" -le 21 ]; then JAVA_VERSION=21
  elif [ "$NEEDED" -le 25 ]; then JAVA_VERSION=25
  else
    echo "Minecraft $1 needs Java $NEEDED, which this image doesn't have. Update the image."
    exit 1
  fi
}

# Path to the Java chosen at install time (25 if nothing was recorded)
java_bin() {
  echo "/opt/java/$(cat .java 2>/dev/null || echo 25)/bin/java"
}

# download URL DEST [HASH]: download, verify SHA-1 or SHA-256 if given, then move into place
download() {
  HASH="${3:-}"
  curl -fsSL -g --retry 3 -o "$2.tmp" "$1"
  case "${#HASH}" in
    0)  ;;
    40) echo "$HASH  $2.tmp" | sha1sum -c - ;;
    64) echo "$HASH  $2.tmp" | sha256sum -c - ;;
    *)  echo "Unexpected hash for $2: $HASH"; exit 1 ;;
  esac
  mv "$2.tmp" "$2"
}

# Remove server files from a previous install and record the Java for the new one.
# Worlds and configs are kept.
clean_install() {
  rm -rf server.jar fabric-server.jar paper.jar forge-*-shim.jar \
         .fabric cache libraries versions run.sh run.bat user_jvm_args.txt
  echo "$JAVA_VERSION" > .java
}