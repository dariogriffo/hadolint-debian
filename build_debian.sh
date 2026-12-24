hadolint_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$hadolint_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <hadolint_version> <build_version> [architecture]"
    echo "Example: $0 2.17.0 1 arm64"
    echo "Example: $0 2.17.0 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, all"
    exit 1
fi

# Upstream (hadolint/hadolint) tags carry a "v" prefix (e.g. v2.17.0). The
# Linux builds are bare binaries named hadolint-linux-<arch>, listed in
# checksums.sha256 ("<sha256> *<asset>").
UPSTREAM_URL="https://github.com/hadolint/hadolint/releases/download/v${hadolint_VERSION}"
CHECKSUMS="checksums.sha256"

# Map a Debian architecture to upstream's asset spelling. Both binaries are
# statically linked against musl (no NEEDED libraries, no glibc floor), so
# every suite we target can run them. ShellCheck, which hadolint runs on the
# shell in RUN instructions, is compiled in as a Haskell library: no
# shellcheck executable is needed. Shipped exactly as published, verified
# against upstream's checksums.
get_hadolint_release() {
    local arch=$1
    case "$arch" in
        "amd64") echo "hadolint-linux-x86_64" ;;
        "arm64") echo "hadolint-linux-arm64" ;;
        *)       echo "" ;;
    esac
}

# The asset is the binary itself (no archive). It is downloaded into a
# directory named after the asset as "hadolint" and checked against
# upstream's checksums file.
download_release() {
    local release=$1

    rm -rf "$release" || true
    mkdir -p "$release"

    if ! wget -q -O "$release/$release" "${UPSTREAM_URL}/${release}"; then
        echo "❌ Failed to download ${release}"
        return 1
    fi

    # sha256sum writes "<hash> *<name>" in binary mode, "<hash>  <name>" in text mode
    if ! wget -q -O "${release}.sha256" "${UPSTREAM_URL}/${CHECKSUMS}" \
        || ! grep -E "^[0-9a-f]{64} [ *]${release}\$" "${release}.sha256" | grep -q . \
        || ! grep -E "^[0-9a-f]{64} [ *]${release}\$" "${release}.sha256" | (cd "$release" && sha256sum -c --quiet -); then
        echo "❌ Checksum verification failed for ${release}"
        rm -f "${release}.sha256"
        return 1
    fi
    rm -f "${release}.sha256"

    mv "$release/$release" "$release/hadolint"
    chmod +x "$release/hadolint"
}

# Architecture-independent extras, staged once and shared by every arch:
# - bash, zsh and fish completions, printed by the binary itself
#   (optparse-applicative's --<shell>-completion-script), generated with the
#   amd64 binary because that is what runs on the build host;
# - ThirdPartyNotices.txt from upstream's source at the same tag: the
#   licences of the Haskell libraries compiled into the binary.
SRC_ARCHIVE="hadolint-src-${hadolint_VERSION}.tar.gz"
SRC_DIR="hadolint-${hadolint_VERSION}"
fetch_extras() {
    local host_release
    rm -rf "$SRC_DIR" extras
    if ! wget -q "https://github.com/hadolint/hadolint/archive/refs/tags/v${hadolint_VERSION}.tar.gz" -O "$SRC_ARCHIVE"; then
        echo "❌ Failed to download the hadolint source archive"
        return 1
    fi
    if ! tar -xzf "$SRC_ARCHIVE" "$SRC_DIR/ThirdPartyNotices.txt"; then
        echo "❌ Unexpected source layout: $SRC_DIR/ThirdPartyNotices.txt not found"
        return 1
    fi
    rm -f "$SRC_ARCHIVE"
    install -D -m 644 "$SRC_DIR/ThirdPartyNotices.txt" extras/ThirdPartyNotices.txt
    rm -rf "$SRC_DIR"

    host_release=$(get_hadolint_release amd64)
    if ! download_release "$host_release"; then
        return 1
    fi
    local bin="$host_release/hadolint"
    mkdir -p extras/usr/share/bash-completion/completions \
             extras/usr/share/zsh/vendor-completions \
             extras/usr/share/fish/vendor_completions.d
    if ! "$bin" --bash-completion-script /usr/bin/hadolint > extras/usr/share/bash-completion/completions/hadolint \
        || ! "$bin" --zsh-completion-script /usr/bin/hadolint > extras/usr/share/zsh/vendor-completions/_hadolint \
        || ! "$bin" --fish-completion-script /usr/bin/hadolint > extras/usr/share/fish/vendor_completions.d/hadolint.fish; then
        echo "❌ Failed to generate shell completions"
        return 1
    fi
    for f in extras/usr/share/bash-completion/completions/hadolint \
             extras/usr/share/zsh/vendor-completions/_hadolint \
             extras/usr/share/fish/vendor_completions.d/hadolint.fish; do
        if ! grep -q '/usr/bin/hadolint' "$f"; then
            echo "❌ Unexpected completion script: $f"
            return 1
        fi
    done
    chmod 644 extras/usr/share/*/*/* extras/usr/share/fish/vendor_completions.d/*
    rm -rf "$host_release"
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local hadolint_release

    hadolint_release=$(get_hadolint_release "$build_arch")
    if [ -z "$hadolint_release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64"
        return 1
    fi

    echo "Building for architecture: $build_arch using $hadolint_release"

    if ! download_release "$hadolint_release"; then
        echo "❌ Failed to prepare hadolint binary for $build_arch"
        return 1
    fi

    # One package for every suite: upstream ships one binary per architecture,
    # so only the old ~<suite> version suffix ever differed. The fixed ~griffo
    # keeps it below the distro's own build of the same version.
    FULL_VERSION="$hadolint_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "hadolint-$build_arch" \
        --build-arg hadolint_VERSION="$hadolint_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg hadolint_RELEASE="$hadolint_release"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "hadolint-$build_arch")"
    if ! docker cp "$id:/hadolint_$FULL_VERSION.deb" - > "./hadolint_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./hadolint_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # Clean up the downloaded binary
    rm -rf "$hadolint_release" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

if ! fetch_extras; then
    exit 1
fi

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building hadolint $hadolint_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # Every Linux architecture upstream publishes
    ARCHITECTURES=("amd64" "arm64")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la hadolint_*.deb
else
    # Build for single architecture
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi

rm -rf extras
