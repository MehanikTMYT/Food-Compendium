#!/usr/bin/env bash
# build.sh [version] — builds food_compendium-<version>+26.1.2.jar from modules/<version>.list with merge-modjars.py,
# then adds NOTICE and LICENSES/. Same layout as Colonial-Compendium/build.sh.
set -euo pipefail
cd "$(dirname "$0")"
V=${1:-0.1.0}; LIST=modules/$V.list; OUT=food_compendium-$V+26.1.2.jar
[ -f "$LIST" ] || { echo "no $LIST" >&2; exit 2; }
mapfile -t JARS < <(grep -v '^\s*[#!]' "$LIST" | grep . | sed 's#^#../#')
LIC="MIT (Farmer's Delight); LGPL-2.1 (Fruits Delight, with its embedded L2Core, L2Serial, L2Harvester); MPL-2.0 (embedded Registrate)"
OVR=$({ grep "^\s*!override " "$LIST" || true; } | sed "s/^\s*!override //" | paste -sd:)
MERGE_OVERRIDE="$OVR" python3 ../.port-tools/merge-modjars.py "$OUT" "Food Compendium $V+26.1.2" "$LIC" "${JARS[@]}"
python3 - "$OUT" <<'PY'
import sys, zipfile, glob, os, tomllib
def zi(n):
    i = zipfile.ZipInfo(n, date_time=(1980, 2, 1, 0, 0, 0)); i.compress_type = zipfile.ZIP_DEFLATED; i.external_attr = 0o644 << 16; return i
with zipfile.ZipFile(sys.argv[1]) as z: ids = {m["modId"] for m in tomllib.loads(z.read("META-INF/neoforge.mods.toml").decode())["mods"]}
lic = [f for f in sorted(glob.glob("LICENSES/*.txt")) if os.path.basename(f)[:-4] in ids]
with zipfile.ZipFile(sys.argv[1], "a", zipfile.ZIP_DEFLATED) as z:
    z.writestr(zi("NOTICE"), open("NOTICE", "rb").read())
    for f in lic: z.writestr(zi(f), open(f, "rb").read())
print("licences:", " ".join(os.path.basename(f) for f in lic), "| mods:", " ".join(sorted(ids)))
PY
sha256sum "$OUT"
