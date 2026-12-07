#!/usr/bin/env bash

set -euo pipefail

if [[ "${EUID}" -eq 0 ]]; then
  sudo_cmd=()
else
  sudo_cmd=(sudo)
fi

if [[ ! -r /etc/os-release ]]; then
  echo "Cannot read /etc/os-release." >&2
  exit 1
fi

# shellcheck disable=SC1091
source /etc/os-release

if [[ "${ID:-}" != "ubuntu" ]]; then
  echo "This script supports Ubuntu only. Detected: ${PRETTY_NAME:-unknown}." >&2
  exit 1
fi

echo "Preparing ${PRETTY_NAME} for Docker deployment..."

"${sudo_cmd[@]}" apt-get update
"${sudo_cmd[@]}" apt-get install -y ca-certificates curl git openssl

"${sudo_cmd[@]}" install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | "${sudo_cmd[@]}" tee /etc/apt/keyrings/docker.asc >/dev/null
"${sudo_cmd[@]}" chmod a+r /etc/apt/keyrings/docker.asc

architecture="$(dpkg --print-architecture)"
codename="${UBUNTU_CODENAME:-${VERSION_CODENAME}}"

echo \
  "deb [arch=${architecture} signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${codename} stable" \
  | "${sudo_cmd[@]}" tee /etc/apt/sources.list.d/docker.list >/dev/null

"${sudo_cmd[@]}" apt-get update
"${sudo_cmd[@]}" apt-get install -y \
  containerd.io \
  docker-buildx-plugin \
  docker-ce \
  docker-ce-cli \
  docker-compose-plugin

"${sudo_cmd[@]}" systemctl enable --now docker

if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
  "${sudo_cmd[@]}" usermod -aG docker "${SUDO_USER}"
  echo "Added ${SUDO_USER} to the docker group. Sign out and back in before deploying."
fi

docker --version
docker compose version
