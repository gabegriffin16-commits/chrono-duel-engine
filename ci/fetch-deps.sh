#!/usr/bin/env bash
# Fetches the pinned sources the engine is built from, into the current folder:
#   src-ext/ygopro-core (with its Lua submodule) -> OCGCORE_DIR
#   deps/json.hpp, deps/miniz/, deps/sqlite/      -> DEPS_DIR
#   src-ext/mimalloc                               -> MIMALLOC_DIR (the combo finder helper in combo/ only)
# Used by .github/workflows/build.yml (Windows and macOS / iOS). Builds elsewhere (the Chrono Duel game's native/
# build) must use the same versions: ygopro-core at OCGCORE_COMMIT below.
set -euo pipefail
OCGCORE_COMMIT=38d04c9feb1a26617407091380634c87262fe3f8
MIMALLOC_TAG=v2.1.7
JSON_URL=https://github.com/nlohmann/json/releases/download/v3.11.3/json.hpp
MINIZ_URL=https://github.com/richgel999/miniz/releases/download/3.0.2/miniz-3.0.2.zip
SQLITE_URL=https://www.sqlite.org/2024/sqlite-amalgamation-3460100.zip

# Zips are unpacked with Python: unzip isn't on every runner (the Windows image's Git Bash has had none since Dec 2026).
PY=""
for c in python3 python py; do   # the first one that really runs (Windows has "python" stubs that only print a hint)
  if "$c" -c "" >/dev/null 2>&1; then PY=$c; break; fi
done
[ -n "$PY" ] || { echo "fetch-deps.sh needs Python 3 (python3 / python / py)" >&2; exit 1; }
unpack() {   # unpack <zip> <dir> [name...]: every file, or only the named files, without their folders
  "$PY" - "$@" <<'EOF'
import os, sys, zipfile
z, out, names = zipfile.ZipFile(sys.argv[1]), sys.argv[2], sys.argv[3:]
if not names:
    z.extractall(out)
for n in z.namelist():
    if os.path.basename(n) in names:
        with open(os.path.join(out, os.path.basename(n)), "wb") as f:
            f.write(z.read(n))
EOF
}

mkdir -p src-ext deps/miniz deps/sqlite
git clone --quiet https://github.com/edo9300/ygopro-core src-ext/ygopro-core
git -C src-ext/ygopro-core checkout --quiet "$OCGCORE_COMMIT"
git -C src-ext/ygopro-core submodule update --init --quiet
git clone --quiet --depth 1 --branch "$MIMALLOC_TAG" https://github.com/microsoft/mimalloc src-ext/mimalloc
curl -fsSL -o deps/json.hpp "$JSON_URL"
curl -fsSL -o miniz.zip "$MINIZ_URL"
unpack miniz.zip deps/miniz
curl -fsSL -o sqlite.zip "$SQLITE_URL"
unpack sqlite.zip deps/sqlite sqlite3.c sqlite3.h
