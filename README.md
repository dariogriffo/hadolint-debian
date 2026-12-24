![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/hadolint-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/hadolint-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/hadolint-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/hadolint-debian)

<h1>
   <p align="center">
     <a href="https://github.com/hadolint/hadolint"><img src="https://github.com/dariogriffo/hadolint-debian/blob/main/hadolint-logo.png" alt="hadolint Logo" width="128" style="margin-right: 20px"></a>
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/hadolint-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>hadolint for Debian
   </p>
</h1>
<p align="center">
 hadolint lints Dockerfiles against best-practice rules and checks the shell in every RUN instruction with ShellCheck.
</p>

# hadolint for Debian

This repository contains build scripts to produce the _unofficial_ Debian packages
(.deb) for [hadolint](https://github.com/hadolint/hadolint), hosted at
[deb.griffo.io](https://deb.griffo.io)

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures:
- amd64 (x86_64) - All distributions
- arm64 (aarch64) - All distributions

Upstream publishes no i386, armel, armhf, ppc64el, riscv64 or loong64 Linux
binaries, so those architectures are not available.

The package installs `/usr/bin/hadolint` with bash, zsh and fish completions
(printed by hadolint itself) and upstream's `ThirdPartyNotices.txt`. The binary
is upstream's release asset byte for byte, checked against upstream's SHA-256
checksums. It is statically linked, so it has no dependencies and runs on every
supported suite.

ShellCheck, which hadolint runs on the shell code in `RUN` instructions (the
`SC` rules), is compiled into the binary as a Haskell library. You don't need
the `shellcheck` package, and the version hadolint uses doesn't depend on the
one you have installed.

Neither Debian nor Ubuntu packages hadolint.

## Usage

```sh
hadolint Dockerfile
hadolint --ignore DL3008 --format json Dockerfile
```

Configuration is read from `.hadolint.yaml` in the current directory, then
`$XDG_CONFIG_HOME/hadolint.yaml` (`~/.config/hadolint.yaml`), and can be
overridden with `--config`. Single lines can be skipped with a
`# hadolint ignore=DL3008,SC2086` comment above the instruction.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the hadolint source code, see
[hadolint/hadolint](https://github.com/hadolint/hadolint).

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-hadolint-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-hadolint-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/hadolint-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y hadolint
```

### Manual Installation

1. Download the .deb package for your architecture from
   the [Releases](https://github.com/dariogriffo/hadolint-debian/releases) page.
2. Install the downloaded .deb package.

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

### Build for single architecture
```sh
./build.sh <hadolint_version> <build_version> <architecture>
# Example: ./build.sh 2.17.0 1 arm64
```

### Build for all architectures
```sh
./build.sh <hadolint_version> <build_version> all
# Example: ./build.sh 2.17.0 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64)

## Disclaimer

- This repo is not open for issues related to hadolint. This repo is only for _unofficial_ Debian packaging.
