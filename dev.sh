#!/usr/bin/env bash
# Optional: development tools for machines that build code locally: .NET 10, EF Core tools and Azure.
# Run it any time after 3-config.sh.
# Node.js is Omarchy's own (the nodejs package), so it isn't here. Safe to run again any time.
set -euo pipefail

die() { echo "$*" >&2; exit 1; }

[[ $EUID -ne 0 ]] || die "Run this as your normal user, not root."
command -v omarchy >/dev/null || die "Omarchy isn't installed."

# Arch's packages, so pacman updates the SDK with the .NET runtime Omarchy already installed.
# The ASP.NET packages are separate on Arch; without them, web projects fail with NETSDK1226.
echo "==> Installing .NET 10 and the Azure CLI"
omarchy pkg add dotnet-sdk-10.0 aspnet-targeting-pack-10.0 aspnet-runtime-10.0 azure-cli

echo "==> Installing Azure Functions Core Tools"
omarchy pkg aur add azure-functions-core-tools-bin

# A global tool, in ~/.dotnet/tools. config/home/.bashrc (3-config.sh) puts that on PATH
echo "==> Installing the EF Core tools (dotnet ef)"
[[ -x $HOME/.dotnet/tools/dotnet-ef ]] || dotnet tool install --global dotnet-ef

echo
echo "Done. Open a new terminal to use dotnet ef."
