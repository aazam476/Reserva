#!/usr/bin/env bash
set -euo pipefail

echo "Building images and starting containers (MySQL, phpMyAdmin, Tomcat)..."
docker compose up --build -d

echo "Waiting for MySQL to be ready..."
until docker exec train_reservation_db sh -c '
  if command -v mysqladmin >/dev/null 2>&1; then
    mysqladmin ping -h 127.0.0.1 --silent
  elif [ -x /usr/bin/mysqladmin ]; then
    /usr/bin/mysqladmin ping -h 127.0.0.1 --silent
  else
    mysql -h 127.0.0.1 -uroot -prootpassword -e "SELECT 1" >/dev/null 2>&1
  fi
' >/dev/null 2>&1; do
  sleep 2
done

echo "All services are up:"
echo "  MySQL:      127.0.0.1:3306  (user: root / pass: rootpassword)"
echo "  phpMyAdmin: http://localhost:8081"
echo "  Tomcat app: http://localhost:8080"