#!/usr/bin/env bash
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
# Build the IDX ESPHome firmware using the official Docker image.
# Output: output/firmware.factory.bin (full image, first install via web.esphome.io)
#         output/firmware.ota.bin     (app only, OTA / IDX web UI)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Ensure secrets.yaml exists
if [ ! -f "$SCRIPT_DIR/secrets.yaml" ]; then
  echo "Error: esphome/secrets.yaml not found."
  echo "Copy esphome/secrets.example.yaml to esphome/secrets.yaml and fill in your credentials."
  exit 1
fi

echo "Building ESPHome firmware with Docker..."
# Build — .esphome artifacts stay in a named Docker volume (Linux fs) for fast incremental rebuilds.
docker run --rm \
  -v "$SCRIPT_DIR:/config" \
  -v "esphome-cache:/cache" \
  -v "esphome-build:/config/.esphome" \
  ghcr.io/esphome/esphome \
  compile idx.yaml

mkdir -p "$SCRIPT_DIR/output"

# Extract binaries from the named volume via a minimal container
docker run --rm \
  -v "esphome-build:/build" \
  -v "$SCRIPT_DIR/output:/output" \
  alpine \
  cp /build/build/idx/build/firmware.factory.bin /build/build/idx/build/firmware.ota.bin /output/

FACTORY_SIZE=$(wc -c < "$SCRIPT_DIR/output/firmware.factory.bin")
OTA_SIZE=$(wc -c < "$SCRIPT_DIR/output/firmware.ota.bin")
echo ""
echo "Build complete!"
echo "Factory : $SCRIPT_DIR/output/firmware.factory.bin ($((FACTORY_SIZE / 1024)) KB)"
echo "OTA     : $SCRIPT_DIR/output/firmware.ota.bin ($((OTA_SIZE / 1024)) KB)"
echo ""
echo "First install via https://web.esphome.io:"
echo "  Select esphome/output/firmware.factory.bin"
echo "Updates via OTA:"
echo "  Use esphome/output/firmware.ota.bin"
