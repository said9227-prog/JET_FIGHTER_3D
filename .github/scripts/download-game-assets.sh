#!/usr/bin/env bash
set -euo pipefail
mkdir -p assets/aircraft assets/environment assets/sky build-logs

download() {
  local url="$1" out="$2" min_bytes="$3"
  curl --fail --location --retry 4 --retry-delay 2 --connect-timeout 20 "$url" -o "$out"
  test -s "$out"
  local bytes
  bytes="$(stat -c%s "$out")"
  if [ "$bytes" -lt "$min_bytes" ]; then
    echo "Asset too small: $out ($bytes bytes)" >&2
    exit 1
  fi
  if [ "$(head -c 4 "$out")" != "glTF" ]; then
    echo "Invalid GLB magic header: $out" >&2
    exit 1
  fi
  echo "$out $bytes bytes" | tee -a build-logs/assets-verified.txt
}

# Existing aircraft and airfield models.
download "https://cdn.mint.gg/owned-artifacts/b1118d7598fa1ae9e0efc1c536c7e445b45b3a75d99dc096c9ba54124fae0941" "assets/aircraft/military-surveillance-drone.glb" 500000
download "https://cdn.mint.gg/owned-artifacts/de467885e3fe0aa6d8104ffaf3320e2b98f4e52384bda0920c424300a565399c" "assets/aircraft/modern-fighter-jet.glb" 500000
download "https://cdn.mint.gg/owned-artifacts/c9c9b1b9a43743bdd6a8a2b709f1251912cc5521fe824a6c489f9c107366b5d4" "assets/environment/airport-control-tower.glb" 500000
download "https://cdn.mint.gg/owned-artifacts/3ff748b22f7e8c63afecdd97421bcf81c8d9490cd3100fcbd8b06037a730db85" "assets/environment/airport-terminal.glb" 500000

# Tevy CC0 LOD2 models. Tevy uses meshopt + KHR quantization, so decode them
# to standard glTF buffers for Godot 4.5 compatibility before importing.
download "https://tevy.dev/models/norway-spruce/v1/lod2.glb" "/tmp/norway-spruce-compressed.glb" 100000
node .github/scripts/convert-tevy-glb.mjs /tmp/norway-spruce-compressed.glb assets/environment/norway-spruce-lod2.glb
download "https://tevy.dev/models/mountain-ridge/v1/lod2.glb" "/tmp/mountain-ridge-compressed.glb" 20000
node .github/scripts/convert-tevy-glb.mjs /tmp/mountain-ridge-compressed.glb assets/environment/mountain-ridge-lod2.glb
download "https://tevy.dev/models/mossy-rocks/v1/lod2.glb" "/tmp/mossy-rocks-compressed.glb" 10000
node .github/scripts/convert-tevy-glb.mjs /tmp/mossy-rocks-compressed.glb assets/environment/mossy-rocks-lod2.glb
download "https://tevy.dev/models/meadow-grass-patch/v1/lod2.glb" "/tmp/meadow-grass-compressed.glb" 10000
node .github/scripts/convert-tevy-glb.mjs /tmp/meadow-grass-compressed.glb assets/environment/meadow-grass-lod2.glb

for model in assets/environment/*-lod2.glb; do
  test -s "$model"
  test "$(head -c 4 "$model")" = "glTF"
  echo "Godot-compatible GLB: $model $(stat -c%s "$model") bytes" | tee -a build-logs/assets-verified.txt
done

# Poly Haven CC0 2K sky HDRI.
python3 - <<'PY'
import json, urllib.request
api = "https://api.polyhaven.com/files/kloppenheim_06_puresky"
req = urllib.request.Request(api, headers={"User-Agent":"JET-FIGHTER-3D-asset-pipeline/1.0"})
with urllib.request.urlopen(req, timeout=40) as response:
    data = json.load(response)
url = data["hdri"]["2k"]["hdr"]["url"]
req = urllib.request.Request(url, headers={"User-Agent":"JET-FIGHTER-3D-asset-pipeline/1.0"})
with urllib.request.urlopen(req, timeout=90) as response, open("assets/sky/clear_sky_2k.hdr","wb") as output:
    output.write(response.read())
PY
test -s assets/sky/clear_sky_2k.hdr
file assets/sky/clear_sky_2k.hdr | tee build-logs/sky-asset.txt
