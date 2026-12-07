#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
env_file="${ENV_FILE:-${repo_root}/.env.production}"
compose=(docker compose --env-file "${env_file}" -f "${repo_root}/docker-compose.yml")

cd "${repo_root}"

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is not installed. Run scripts/prepare-server.sh first." >&2
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "Docker Compose v2 is not available." >&2
  exit 1
fi

if [[ ! -f "${env_file}" ]]; then
  echo "Missing ${env_file}. Run scripts/create-production-env.sh first." >&2
  exit 1
fi

if grep -Eq "YOUR_SERVER_PUBLIC_IP|replace_with|^change_" "${env_file}"; then
  echo "${env_file} still contains example values." >&2
  exit 1
fi

"${compose[@]}" config --quiet
"${compose[@]}" up -d --build

app_port="$(
  sed -n 's/^APP_HTTP_PORT=//p' "${env_file}" \
    | tail -n 1
)"
app_port="${app_port:-80}"

echo "Waiting for the application health endpoint..."
for _ in $(seq 1 30); do
  if curl -fsS "http://127.0.0.1:${app_port}/health" >/dev/null; then
    echo "Application is healthy at port ${app_port}."
    "${compose[@]}" ps
    exit 0
  fi
  sleep 2
done

echo "The application did not become healthy within 60 seconds." >&2
"${compose[@]}" ps >&2
"${compose[@]}" logs --tail=100 >&2
exit 1
