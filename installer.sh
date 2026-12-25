#!/usr/bin/env bash

set -Eeuo pipefail

SIBE_VERSION="0.1.1"
WHISKER_VERSION="0.1.1"

SIBE_REPO="sibe-lang/sibe"
WHISKER_REPO="sibe-lang/whisker-ls"

INSTALL_DIR="$HOME/.local/bin"
TEMP_DIR="$(mktemp -d)"

trap 'rm -rf "$TEMP_DIR"' EXIT

PURPLE='\033[38;2;140;82;255m'
GREEN='\033[38;2;34;197;94m'
RED='\033[38;2;239;68;68m'
GRAY='\033[90m'
RESET='\033[0m'

info() {
    printf "  ${PURPLE}→${RESET} %s\n" "$1"
}

success() {
    printf "  ${GREEN}✓${RESET} %s\n" "$1"
}

warning() {
    printf "  ${GRAY}!${RESET} %s\n" "$1"
}

error() {
    printf "  ${RED}✗${RESET} %s\n" "$1" >&2
    exit 1
}

printf "\n  Sibe Installer\n"
printf "  Sibe %s · Whisker-LS %s\n\n" \
    "$SIBE_VERSION" "$WHISKER_VERSION"

for cmd in curl uname install awk grep; do
    command -v "$cmd" >/dev/null 2>&1 ||
        error "Required command not found: $cmd"
done

if command -v sha256sum >/dev/null 2>&1; then
    HASH_COMMAND="sha256sum"
elif command -v shasum >/dev/null 2>&1; then
    HASH_COMMAND="shasum"
else
    error "sha256sum or shasum is required."
fi

OS="$(uname -s)"
ARCH="$(uname -m)"

case "$OS" in
    Linux) PLATFORM="linux" ;;
    Darwin) PLATFORM="macos" ;;
    *) error "Unsupported operating system: $OS" ;;
esac

case "$ARCH" in
    x86_64|amd64) ARCH="x86_64" ;;
    aarch64|arm64) ARCH="aarch64" ;;
    i386|i486|i586|i686|x86) ARCH="x86" ;;
    *) error "Unsupported architecture: $ARCH" ;;
esac

if [[ "${PREFIX:-}" == *com.termux* ]]; then
    error "Termux is not supported."
fi

info "Platform: ${PLATFORM}/${ARCH}"

get_hash() {
    local platform="$1"
    local arch="$2"
    local component="$3"

    case "$platform-$arch" in
        linux-aarch64)
            if [[ "$component" == "sibe" ]]; then
                echo "e1f76f21af9fbda74b320bb5017ba375270f04af58f841c3b31349f2631f6b85"
            else
                echo "f6d7a0d2a1daab41d4272ec9701df63e6498cbca887fed445e63de7c620d1a24"
            fi
            ;;

        linux-x86)
            if [[ "$component" == "sibe" ]]; then
                echo "8867bacf09703ff19015bcde83b48baf2f942885c64e07e12d2cac1196b6073c"
            else
                echo "26a2732cbbf72a616192667c0ff6307d8b3ecbbb2ce6ac511304b74469842174"
            fi
            ;;

        linux-x86_64)
            if [[ "$component" == "sibe" ]]; then
                echo "f83b04aa1d25801ee9d680e880d864943ad5934334a9c7287bca7678cef2a3ad"
            else
                echo "edfe6b6d799f8d7a8885bf4324d218995d987b68cfc13d89e513e5e1a6bf1f0c"
            fi
            ;;

        macos-aarch64)
            if [[ "$component" == "sibe" ]]; then
                echo "1f9c90436a66e85a6a070bed383b0987a237d9fa4e4dab4216257ef1bc8683946"
            else
                echo "a15bcbd6e66a85a6a070bed383b0987a237d9fa4e4dab4216257ef1bc8683946"
            fi
            ;;

        macos-x86_64)
            if [[ "$component" == "sibe" ]]; then
                echo "eafe7c9db49a44aeb831e74285a588afa604e5a9db4457da1a586f9fef97586e"
            else
                echo "15d4084977c4a2a80492b1c89b767c74b72ee758addf346d03e414018447d2f0"
            fi
            ;;

        *)
            error "No release available for ${platform}/${arch}."
            ;;
    esac
}

install_binary() {
    local name="$1"
    local repo="$2"
    local version="$3"
    local asset="$4"
    local expected_hash="$5"

    local file="$TEMP_DIR/$name"
    local url="https://github.com/$repo/releases/download/$version/$asset"
    local actual_hash

    info "Downloading $name..."

    curl -fL --progress-bar "$url" -o "$file" ||
        error "Failed to download $name."

    if [[ "$HASH_COMMAND" == "sha256sum" ]]; then
        actual_hash="$(sha256sum "$file" | awk '{print $1}')"
    else
        actual_hash="$(shasum -a 256 "$file" | awk '{print $1}')"
    fi

    if [[ "$actual_hash" != "$expected_hash" ]]; then
        error "Checksum mismatch for $name."
    fi

    install -m 755 "$file" "$INSTALL_DIR/$name"

    success "$name installed."
}

mkdir -p "$INSTALL_DIR"

printf "\n  Installing Sibe\n"

install_binary \
    "sibe" \
    "$SIBE_REPO" \
    "$SIBE_VERSION" \
    "sibe-${PLATFORM}-${ARCH}" \
    "$(get_hash "$PLATFORM" "$ARCH" sibe)"

printf "\n  Whisker-LS\n"
printf "  Language Server for Sibe\n\n"

ANSWER="n"

if [[ -r /dev/tty ]]; then
    read -r -p "  Install Whisker-LS? [y/N] " ANSWER </dev/tty || true
fi

if [[ "$ANSWER" =~ ^[Yy]([Ee][Ss])?$ ]]; then
    install_binary \
        "whisker-ls" \
        "$WHISKER_REPO" \
        "$WHISKER_VERSION" \
        "whisker-ls-${PLATFORM}-${ARCH}" \
        "$(get_hash "$PLATFORM" "$ARCH" whisker)"
fi

add_to_path() {
    local shell_name
    local config
    local line

    shell_name="$(basename "${SHELL:-bash}")"

    case "$shell_name" in
        fish)
            config="$HOME/.config/fish/config.fish"
            line='fish_add_path "$HOME/.local/bin"'

            mkdir -p "$(dirname "$config")"
            ;;

        zsh)
            config="$HOME/.zshrc"
            line='export PATH="$HOME/.local/bin:$PATH"'
            ;;

        bash)
            if [[ -f "$HOME/.bashrc" ]]; then
                config="$HOME/.bashrc"
            elif [[ -f "$HOME/.bash_profile" ]]; then
                config="$HOME/.bash_profile"
            else
                config="$HOME/.bashrc"
            fi

            line='export PATH="$HOME/.local/bin:$PATH"'
            ;;

        *)
            warning "Unknown shell: $shell_name"
            warning "Add ~/.local/bin to PATH manually."
            return
            ;;
    esac

    if [[ -f "$config" ]] && grep -Fq '.local/bin' "$config"; then
        info "PATH already configured."
    else
        printf '\n%s\n' "$line" >> "$config"
        success "Updated $(basename "$config")."
    fi

    export PATH="$INSTALL_DIR:$PATH"
}

printf "\n  Configuring PATH\n"

add_to_path

printf "\n"
success "Installation complete."

printf "\n  Installed binaries:\n"
printf "  ${PURPLE}%s${RESET}\n" "$INSTALL_DIR/sibe"

if [[ "$ANSWER" =~ ^[Yy]([Ee][Ss])?$ ]]; then
    printf "  ${PURPLE}%s${RESET}\n" "$INSTALL_DIR/whisker-ls"
fi

printf "\n  Run 'sibe --help' to get started.\n\n"
