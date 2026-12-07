#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
env_file="${repo_root}/.env.production"

if [[ "$#" -lt 1 || "$#" -gt 2 ]]; then
  echo "Usage: $0 http://SERVER_PUBLIC_IP [HTTP_PORT]" >&2
  exit 1
fi

public_origin="${1%/}"
http_port="${2:-80}"

if [[ ! "${public_origin}" =~ ^https?://[A-Za-z0-9.-]+(:[0-9]+)?$ ]]; then
  echo "The public origin must look like http://203.0.113.10 or https://example.com." >&2
  exit 1
fi

if [[ ! "${http_port}" =~ ^[0-9]+$ ]] || ((http_port < 1 || http_port > 65535)); then
  echo "HTTP_PORT must be a number between 1 and 65535." >&2
  exit 1
fi

if [[ -e "${env_file}" ]]; then
  echo "${env_file} already exists. Move it aside before generating another file." >&2
  exit 1
fi

if ! command -v openssl >/dev/null 2>&1; then
  echo "openssl is required to generate production secrets." >&2
  exit 1
fi

mysql_root_password="$(openssl rand -hex 24)"
mysql_password="$(openssl rand -hex 24)"
jwt_secret="$(openssl rand -hex 48)"

umask 077
{
  echo "APP_HTTP_PORT=${http_port}"
  echo "CORS_ORIGIN=${public_origin}"
  echo "MYSQL_ROOT_PASSWORD=${mysql_root_password}"
  echo "MYSQL_DATABASE=campus_lost_found"
  echo "MYSQL_USER=lostfound_app"
  echo "MYSQL_PASSWORD=${mysql_password}"
  echo "JWT_SECRET=${jwt_secret}"
} >"${env_file}"

chmod 600 "${env_file}"
echo "Created ${env_file} with mode 600."
