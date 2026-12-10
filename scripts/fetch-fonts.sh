#!/bin/bash
# Optional: download the Orbitron display font (OFL) into assets/fonts for the full MUX look.
# Without it the UI falls back to Roboto. Needs network.
set -euo pipefail
cd "$(dirname "$0")/../assets/fonts"
curl -fL -o Orbitron.zip "https://github.com/theleagueof/orbitron/archive/refs/heads/master.zip"
unzip -o -j Orbitron.zip '*/Orbitron*.otf' -d . || true
rm -f Orbitron.zip
ls
