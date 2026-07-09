#!/usr/bin/env bash
set -euo pipefail

echo "Stopping and removing containers..."
docker compose down

echo "Removing built images (db and webapp)..."
docker rmi train-reservation-mysql:local 2>/dev/null || true
docker rmi train-reservation-webapp:local 2>/dev/null || true

echo "Done. Run ./start.sh to rebuild and start fresh (seeded from init.sql)."
echo "Note: phpMyAdmin's image is not removed since it isn't built locally — only pulled."