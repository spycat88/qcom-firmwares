#!/bin/sh
# Build every AudioReach topology in this repo from its m4 source, then update its sha256sums.txt row.
#
#   topology/build.sh [<audioreach-topology checkout>]
#
# Needs git, m4 and alsatplg (alsa-utils). The macros are Linaro's audioreach-topology at LINARO_COMMIT
# with topology/patches applied, cloned from LINARO_REPO unless a checkout is given.
set -eu
LINARO_REPO=https://github.com/linux-msm/audioreach-topology.git
LINARO_COMMIT=b4c1510fe6686ab8053715a02c34bec875ca5c6c

T=$(cd "$(dirname "$0")" && pwd)
ROOT=$(dirname "$T")
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

git -c init.defaultBranch=main clone -q --no-checkout "${1:-$LINARO_REPO}" "$W/ar"
git -C "$W/ar" -c advice.detachedHead=false checkout -q "$LINARO_COMMIT"
for p in "$T"/patches/*.patch; do git -C "$W/ar" apply "$p"; done

if command -v sha256sum >/dev/null; then sum() { sha256sum "$1" | cut -d' ' -f1; }
else sum() { shasum -a 256 "$1" | cut -d' ' -f1; }; fi

# <output> <source>: the kernel loads qcom/<card driver name>/<card model>-tplg.bin. A board whose graph
# matches another's still gets its own file.
cat > "$W/list" <<EOF
qcom/sm8450/AnbernicRG55G1-tplg.bin AnbernicRG55G1.m4
qcom/sm8450/RetroidPocketClassic-tplg.bin RetroidPocketClassic.m4
qcom/sm8450/MangmiAirX-tplg.bin MangmiAirX.m4
qcom/sm8450/MangmiAirY-tplg.bin MangmiAirX.m4
qcom/sm8550/AYN-Odin2-tplg.bin AYN-Odin2.m4
qcom/sm8550/AYN-Thor-tplg.bin AYN-Odin2.m4
qcom/sm8550/SM8550-APS-tplg.bin SM8550-APS.m4
qcom/ayaneo-ps2/SM8650-APS2-tplg.bin SM8650-APS2.m4
qcom/sm8750/SM8750-AYN-tplg.bin SM8750-AYN.m4
qcom/sm8750/SM8750-AYN-Portal-tplg.bin SM8750-AYN.m4
qcom/sm8750/SM8750-KONKR-tplg.bin SM8750-KONKR.m4
qcom/eliza/ELIZA-RetroidPocket-I2S-tplg.bin ELIZA-RetroidPocket-I2S.m4
EOF
for f in "$T"/*.m4; do
	awk -v s="${f##*/}" '$2 == s { found = 1 } END { exit !found }' "$W/list" \
		|| { echo "topology/${f##*/} builds nothing: add its output to the list in build.sh" >&2; exit 1; }
done

while read -r out src; do
	m4 -I "$T" -I "$W/ar" "$T/$src" > "$W/tplg.conf"
	mkdir -p "$(dirname "$ROOT/$out")"
	alsatplg -c "$W/tplg.conf" -o "$ROOT/$out" 2> "$W/alsatplg.log" || { cat "$W/alsatplg.log" >&2; exit 1; }
	echo "$(sum "$ROOT/$out")  $out" >> "$W/rows"
	echo "$out"
done < "$W/list"

# Replace each output's row in place; a new output is appended.
awk 'NR == FNR { row[$2] = $0; order[n++] = $2; next } $2 in row { print row[$2]; delete row[$2]; next } { print }
	END { for (i = 0; i < n; i++) if (order[i] in row) print row[order[i]] }' "$W/rows" "$ROOT/sha256sums.txt" > "$W/sums"
cat "$W/sums" > "$ROOT/sha256sums.txt"
