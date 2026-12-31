#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Static inventory of Finder/Dock lookup API imports and string occurrences.
set -euo pipefail
export LC_ALL=C

if [[ $# -gt 4 ]]; then
    echo "usage: $0 [stage-root] [output-dir] [repository-AppKit-dylib] [include-root]" >&2
    exit 2
fi

stage=${1:-${PEAROS_DARWIN_STAGE:-${PEAROS_ROOT:-}/build/darwin/stage}}
out=${2:-${APPKIT_DESKTOP_LOOKUP_OUTPUT:-}}
repo_appkit=${3:-${APPKIT_REPOSITORY_DYLIB:-}}
include_root=${4:-${APPKIT_INCLUDE_ROOT:-}}
if [[ -z $out ]]; then
    echo "set output-dir or APPKIT_DESKTOP_LOOKUP_OUTPUT (use a fresh directory)" >&2
    exit 2
fi
if [[ ! -d $stage ]]; then
    echo "stage root not found: $stage" >&2
    exit 1
fi
if [[ -e $out ]]; then
    echo "output path already exists: $out" >&2
    exit 1
fi
mkdir -p "$out"
out=$(cd "$out" && pwd)

command -v ipsw >/dev/null || { echo "ipsw is required" >&2; exit 1; }
command -v rizin >/dev/null || { echo "rizin is required" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 is required" >&2; exit 1; }
if command -v sha256sum >/dev/null 2>&1; then
    hash_file() { sha256sum "$1" | awk '{print $1}'; }
elif command -v shasum >/dev/null 2>&1; then
    hash_file() { shasum -a 256 "$1" | awk '{print $1}'; }
else
    echo "sha256sum or shasum is required" >&2
    exit 1
fi

printf 'app\tkind\tname\taddress_or_detail\n' > "$out/evidence.tsv"
printf 'app\tbinary\tsha256\n' > "$out/provenance.tsv"

# This is deliberately a bounded list of APIs that can support dynamic
# Objective-C class/selector lookup. Mere import presence is not a call.
lookup_re='NSClassFromString|NSProtocolFromString|NSSelectorFromString|sel_registerName|objc_getClass|objc_lookUpClass|objc_getMetaClass'
appkit="$stage/System/Library/Frameworks/AppKit.framework/Versions/A/AppKit"
if [[ ! -f $appkit ]]; then
    appkit="$stage/System/Library/Frameworks/AppKit.framework/AppKit"
fi
if [[ ! -f $appkit ]]; then
    echo "staged AppKit binary not found below $stage" >&2
    exit 1
fi
printf 'AppKit\tbinary\tsha256\n' > "$out/appkit-provenance.tsv"
printf 'AppKit\t%s\t%s\n' "$appkit" "$(hash_file "$appkit")" >> "$out/appkit-provenance.tsv"

for app in Finder Dock; do
    binary="$stage/System/Library/CoreServices/$app.app/Contents/MacOS/$app"
    if [[ ! -f $binary ]]; then
        echo "missing desktop binary: $binary" >&2
        exit 1
    fi
    printf '%s\t%s\t%s\n' "$app" "$binary" "$(hash_file "$binary")" >> "$out/provenance.tsv"

    # Pin Mach-O structure with ipsw; Rizin supplies import-stub and literal
    # inventories for the lookup-specific classification below.
    ipsw --no-color macho info "$binary" > "$out/$app.ipsw-info.txt" 2>&1 || {
        echo "ipsw could not inspect $binary (see $app.ipsw-info.txt)" >&2
        exit 1
    }
    rizin -q -e bin.strings=false -e scr.color=0 \
        -c 'ii' "$binary" 2>/dev/null > "$out/$app.rizin-imports.txt"
    rizin -q -e bin.strings=false -e scr.color=0 \
        -c 'izz' "$binary" 2>/dev/null > "$out/$app.rizin-strings.txt"

    awk -v app="$app" -v re="$lookup_re" '
        $0 ~ re {
            line=$0
            sub(/^[[:space:]]*/, "", line)
            print app "\timport-candidate\t" line "\timport inventory only"
        }
    ' "$out/$app.rizin-imports.txt" >> "$out/evidence.tsv"

    # Literal hits remain independent candidates. An API name and a literal
    # appearing in one binary do not establish that the literal is passed to
    # that API; the raw records below are retained for manual review.
    awk -v app="$app" -v re="$lookup_re" '
        $0 ~ re { print app "\tliteral-candidate\t" $0 "\tstring occurrence only" }
    ' "$out/$app.rizin-strings.txt" >> "$out/evidence.tsv"

    python3 "$(dirname "$0")/desktop-lookup-sites.py" "$app" "$binary" "$appkit" \
        >> "$out/evidence.tsv"
done

if [[ -n $repo_appkit || -n $include_root ]]; then
    if [[ -z $repo_appkit || ! -f $repo_appkit ]]; then
        echo "repository AppKit dylib not found (pass argument 3 or APPKIT_REPOSITORY_DYLIB)" >&2
        exit 1
    fi
    python3 "$(dirname "$0")/audit-desktop-resolution.py" \
        "$out/evidence.tsv" "$repo_appkit" "${include_root:-}" "$out/resolution-summary.txt"
    printf 'Repository AppKit\t%s\t%s\n' "$repo_appkit" \
        "$(hash_file "$repo_appkit")" > "$out/repository-appkit-provenance.tsv"
fi

cat > "$out/README.txt" <<'EOF'
Static Finder/Dock dynamic-lookup evidence

evidence.tsv retains import-candidate and literal-candidate records and adds
call-site-resolved or call-site-unresolved records. Resolved names are decoded
from in-file 64-bit CFString objects; classification uses staged AppKit exports
and header declarations. No row
proves a successful runtime lookup, loaded implementation, coverage, or runtime
completeness. Inspect the saved ipsw/Rizin outputs before making any stronger
claim. provenance.tsv and appkit-provenance.tsv pin analyzed binaries by path
and SHA-256.
EOF
if [[ -f $out/resolution-summary.txt ]]; then
    cat >> "$out/README.txt" <<'EOF'

resolution-summary.txt classifies distinct resolved names against the supplied
repository AppKit dylib and include root. evidence.tsv is unchanged.
EOF
fi

printf 'Wrote static evidence to %s\n' "$out"
printf '%s\n' 'This audit does not establish confirmed literal calls or runtime completeness.'
