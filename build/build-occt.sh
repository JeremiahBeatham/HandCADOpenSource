#!/usr/bin/env bash
# Build the pinned OCCT release (core/tools/occt.env) as static libraries with a
# minimal module set: FoundationClasses, ModelingData, ModelingAlgorithms,
# DataExchange. No Draw, Tcl/Tk, OpenGL, FreeType, X11 or samples.
#
# Usage: core/tools/build-occt.sh [host|ios-device|ios-simulator|macos]
#   macos: arm64, minimum macOS $HANDCAD_MACOS_DEPLOYMENT_TARGET (default 14.0) — the
#          xcframework's macOS slice for HandCADKit's `swift test`. `host` uses the
#          toolchain default (on a Mac, the running macOS version).
#
# Patches: core/tools/occt-patches/*.patch are applied, in name order, to a copy of the
# pinned checkout (the shared checkout itself stays pristine). OCCT_PATCH_LEVEL in occt.env
# names the build, so patched and unpatched installs sit side by side.
#
# Layout (outside the repo; override the root with HANDCAD_BUILD_ROOT; <id> = <ver>-<level>):
#   $HANDCAD_BUILD_ROOT/occt/src                     pinned source checkout (unmodified)
#   $HANDCAD_BUILD_ROOT/occt/<id>/src                that checkout with the patches applied
#   $HANDCAD_BUILD_ROOT/occt/<id>/build-<platform>   build tree (deleted unless KEEP_OCCT_BUILD=1)
#   $HANDCAD_BUILD_ROOT/occt/<id>/install-<platform> install prefix (find_package(OpenCASCADE)),
#                                                    with the license texts and occt-patches/
set -euo pipefail

PLATFORM="${1:-host}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=occt.env
source "$HERE/occt.env"

ROOT="${HANDCAD_BUILD_ROOT:-$HOME/Developer/.handcad-build}"
PRISTINE="$ROOT/occt/src"
OCCT_ID="$OCCT_VERSION${OCCT_PATCH_LEVEL:+-$OCCT_PATCH_LEVEL}"
BUILD="$ROOT/occt/$OCCT_ID/build-$PLATFORM"
PREFIX="$ROOT/occt/$OCCT_ID/install-$PLATFORM"
JOBS="${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}"

PATCHES=()
for p in "$HERE"/occt-patches/*.patch; do [[ -e "$p" ]] && PATCHES+=("$p"); done
if [[ ${#PATCHES[@]} -gt 0 && -z "${OCCT_PATCH_LEVEL:-}" ]]; then
  echo "error: core/tools/occt-patches has patches but occt.env sets no OCCT_PATCH_LEVEL" >&2
  exit 1
fi
# The install marker names the commit and the exact patch set, so a changed patch rebuilds.
if [[ ${#PATCHES[@]} -gt 0 ]]; then
  PATCH_DIGEST="$(cat "${PATCHES[@]}" | { shasum -a 256 2>/dev/null || sha256sum; } | cut -c1-16)"
else
  PATCH_DIGEST="none"
fi
MARKER="$PREFIX/.handcad-occt-$OCCT_COMMIT-$PATCH_DIGEST"

if [[ -f "$MARKER" ]]; then
  echo "OCCT $OCCT_ID ($PLATFORM) already installed at $PREFIX"
  exit 0
fi

# --- source at the pinned commit -------------------------------------------
if [[ ! -d "$PRISTINE/.git" ]]; then
  git clone --depth 1 --branch "$OCCT_TAG" "$OCCT_REPO" "$PRISTINE"
fi
actual="$(git -C "$PRISTINE" rev-parse HEAD)"
if [[ "$actual" != "$OCCT_COMMIT" ]]; then
  echo "error: $PRISTINE is at $actual, expected $OCCT_COMMIT ($OCCT_TAG)." >&2
  echo "       Delete $PRISTINE or check out $OCCT_TAG." >&2
  exit 1
fi
if ! git -C "$PRISTINE" diff --quiet HEAD; then
  echo "error: $PRISTINE has local changes; HandCAD's patches go in core/tools/occt-patches." >&2
  exit 1
fi

# --- patches: a fresh copy of the checkout, every patch applied -------------
SRC="$PRISTINE"
if [[ ${#PATCHES[@]} -gt 0 ]]; then
  SRC="$ROOT/occt/$OCCT_ID/src"
  stamp="$SRC/.handcad-patched-$OCCT_COMMIT-$PATCH_DIGEST"
  if [[ ! -f "$stamp" ]]; then
    rm -rf "$SRC"
    mkdir -p "$(dirname "$SRC")"
    cp -c -R "$PRISTINE" "$SRC" 2>/dev/null || cp -R "$PRISTINE" "$SRC"  # APFS clone where available
    for p in "${PATCHES[@]}"; do
      git -C "$SRC" apply --whitespace=nowarn "$p"
      echo "applied $(basename "$p")"
    done
    touch "$stamp"
  fi
fi

# --- platform flags ---------------------------------------------------------
platform_args=()
case "$PLATFORM" in
  host) ;;
  ios-device)
    platform_args=(-DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphoneos
                   -DCMAKE_OSX_ARCHITECTURES=arm64
                   -DCMAKE_OSX_DEPLOYMENT_TARGET="$HANDCAD_IOS_DEPLOYMENT_TARGET") ;;
  ios-simulator)
    platform_args=(-DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphonesimulator
                   -DCMAKE_OSX_ARCHITECTURES=arm64
                   -DCMAKE_OSX_DEPLOYMENT_TARGET="$HANDCAD_IOS_DEPLOYMENT_TARGET") ;;
  macos)
    platform_args=(-DCMAKE_OSX_ARCHITECTURES=arm64
                   -DCMAKE_OSX_DEPLOYMENT_TARGET="${HANDCAD_MACOS_DEPLOYMENT_TARGET:-14.0}") ;;
  *) echo "error: unknown platform '$PLATFORM' (host|ios-device|ios-simulator|macos)" >&2; exit 2 ;;
esac

# --- configure / build / install --------------------------------------------
start=$(date +%s)
cmake -S "$SRC" -B "$BUILD" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DINSTALL_DIR="$PREFIX" \
  -DBUILD_LIBRARY_TYPE=Static \
  -DBUILD_CPP_STANDARD=C++17 \
  -DBUILD_MODULE_FoundationClasses=ON \
  -DBUILD_MODULE_ModelingData=ON \
  -DBUILD_MODULE_ModelingAlgorithms=ON \
  -DBUILD_MODULE_DataExchange=ON \
  -DBUILD_MODULE_Visualization=OFF \
  -DBUILD_MODULE_ApplicationFramework=OFF \
  -DBUILD_MODULE_DETools=OFF \
  -DBUILD_MODULE_Draw=OFF \
  -DBUILD_DOC_Overview=OFF \
  -DBUILD_SAMPLES_QT=OFF \
  -DUSE_TK=OFF -DUSE_TCL=OFF -DUSE_FREETYPE=OFF -DUSE_FREEIMAGE=OFF \
  -DUSE_OPENGL=OFF -DUSE_GLES2=OFF -DUSE_XLIB=OFF -DUSE_D3D=OFF \
  -DUSE_VTK=OFF -DUSE_TBB=OFF -DUSE_RAPIDJSON=OFF -DUSE_DRACO=OFF \
  -DUSE_FFMPEG=OFF -DUSE_OPENVR=OFF -DUSE_EIGEN=OFF \
  -DINSTALL_TEST_CASES=OFF -DINSTALL_SAMPLES=OFF \
  ${platform_args[@]+"${platform_args[@]}"}
cmake --build "$BUILD" --parallel "$JOBS"
cmake --install "$BUILD"
end=$(date +%s)

# Licence texts and the applied patches travel with every install (notices screen, relink kit).
cp "$SRC/LICENSE_LGPL_21.txt" "$SRC/OCCT_LGPL_EXCEPTION.txt" "$PREFIX/"
rm -rf "$PREFIX/occt-patches"
if [[ ${#PATCHES[@]} -gt 0 ]]; then
  mkdir -p "$PREFIX/occt-patches"
  cp "${PATCHES[@]}" "$PREFIX/occt-patches/"
fi
rm -f "$PREFIX"/.handcad-occt-*
touch "$MARKER"
echo "OCCT $OCCT_ID ($PLATFORM) built in $((end - start)) s -> $PREFIX"

if [[ "${KEEP_OCCT_BUILD:-0}" != "1" ]]; then
  rm -rf "$BUILD"
fi
