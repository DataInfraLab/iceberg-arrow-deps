#!/usr/bin/env bash
set -euo pipefail

# Build Apache Arrow C++ 24.0.0 from source and install it into
# $DATAINFRA_HOME/arrow_install (where DATAINFRA_HOME is the parent of this
# repository).
#
# The source tarball can be provided in two ways:
#   1. Place apache-arrow-24.0.0.tar.gz in this directory (iceberg-arrow-deps/)
#      before running the script.  This avoids network access.
#   2. Let the script download it from archive.apache.org.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATAINFRA_HOME="$(cd "$SCRIPT_DIR/.." && pwd)"

ARROW_VERSION="24.0.0"
ARROW_TARBALL="apache-arrow-${ARROW_VERSION}.tar.gz"
ARROW_URL="https://archive.apache.org/dist/arrow/arrow-${ARROW_VERSION}/${ARROW_TARBALL}"
TARBALL_PATH="$SCRIPT_DIR/$ARROW_TARBALL"
ARROW_SRC_DIR="$DATAINFRA_HOME/arrow_build/arrow-apache-arrow-${ARROW_VERSION}"
ARROW_BUILD_DIR="$DATAINFRA_HOME/arrow_build/build-${ARROW_VERSION}"
ARROW_INSTALL_DIR="$DATAINFRA_HOME/arrow_install"

echo "========================================="
echo "  Build Apache Arrow C++ ${ARROW_VERSION}"
echo "  Source:  ${ARROW_SRC_DIR}"
echo "  Build:   ${ARROW_BUILD_DIR}"
echo "  Install: ${ARROW_INSTALL_DIR}"
echo "========================================="

mkdir -p "$DATAINFRA_HOME/arrow_build"

# Use a local tarball if present, otherwise download one.
if [ ! -f "$TARBALL_PATH" ]; then
    echo "Downloading ${ARROW_TARBALL} ..."
    if command -v curl >/dev/null 2>&1; then
        curl -L -o "$TARBALL_PATH" "$ARROW_URL"
    elif command -v wget >/dev/null 2>&1; then
        wget -O "$TARBALL_PATH" "$ARROW_URL"
    else
        echo "ERROR: curl or wget is required to download Arrow source" >&2
        exit 1
    fi
else
    echo "Using local tarball: ${TARBALL_PATH}"
fi

# Extract source if not already present.
if [ ! -d "$ARROW_SRC_DIR" ]; then
    echo "Extracting ${ARROW_TARBALL} ..."
    tar -xzf "$TARBALL_PATH" -C "$DATAINFRA_HOME/arrow_build"
fi

# Clean previous build/install to avoid stale artifacts.
rm -rf "$ARROW_BUILD_DIR" "$ARROW_INSTALL_DIR"
mkdir -p "$ARROW_BUILD_DIR" "$ARROW_INSTALL_DIR"

cd "$ARROW_BUILD_DIR"

echo "Configuring Arrow C++ ..."
cmake "$ARROW_SRC_DIR/cpp" \
    -DCMAKE_INSTALL_PREFIX="$ARROW_INSTALL_DIR" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_CXX_STANDARD=20 \
    -DARROW_BUILD_STATIC=OFF \
    -DARROW_BUILD_SHARED=ON \
    -DARROW_COMPUTE=ON \
    -DARROW_CSV=OFF \
    -DARROW_DATASET=OFF \
    -DARROW_FILESYSTEM=OFF \
    -DARROW_FLIGHT=OFF \
    -DARROW_GANDIVA=OFF \
    -DARROW_HDFS=OFF \
    -DARROW_IPC=ON \
    -DARROW_JSON=OFF \
    -DARROW_ORC=OFF \
    -DARROW_PARQUET=OFF \
    -DARROW_PLASMA=OFF \
    -DARROW_PYTHON=OFF \
    -DARROW_S3=OFF \
    -DARROW_BUILD_TESTS=OFF \
    -DARROW_BUILD_BENCHMARKS=OFF \
    -DARROW_BUILD_EXAMPLES=OFF \
    -DARROW_BUILD_UTILITIES=OFF

echo "Building Arrow C++ with $(nproc) jobs ..."
cmake --build . --parallel "$(nproc)"

echo "Installing Arrow C++ to ${ARROW_INSTALL_DIR} ..."
cmake --install .

echo ""
echo "========================================="
echo "  Apache Arrow C++ ${ARROW_VERSION} installed"
echo "  ARROW_HOME=${ARROW_INSTALL_DIR}"
echo "========================================="
