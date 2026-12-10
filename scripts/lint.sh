#!/bin/bash
# Static checks that run without building: shell syntax + shellcheck (if installed), XML/JSON sanity.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
rc=0
while IFS= read -r f; do
    bash -n "$f" || rc=1
    command -v shellcheck >/dev/null && { shellcheck -S warning "$f" || rc=1; }
done < <(git ls-files 'scripts/*.sh' 'installer/helper/*' 'distro/auto/*' 'distro/config/hooks/*/*' 'debian/*.preinst' 'debian/*.postinst' 'debian/*.postrm' 'desktop/session/mux-session' 2>/dev/null)
for f in $(git ls-files '*.policy' '*.svg'); do python3 -c "import sys,xml.dom.minidom as m; m.parse(sys.argv[1])" "$f" || { echo "bad XML: $f"; rc=1; }; done
for f in $(git ls-files '*.json'); do python3 -m json.tool "$f" >/dev/null || { echo "bad JSON: $f"; rc=1; }; done
exit $rc
