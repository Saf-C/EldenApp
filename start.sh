#!/bin/sh
# Container entrypoint: migrate, seed once, then serve.
#
# The fixture is loaded only on first run, guarded by a marker file kept
# beside the database. Loading it on every boot re-imports data.json and
# overwrites any row sharing a primary key with it, which would discard
# saved builds on each restart.
#
# exec keeps gunicorn as PID 1 so `docker stop` shuts it down cleanly.
set -e

DB_PATH="${DJANGO_SQLITE_PATH:-/app/db.sqlite3}"
SEED_MARKER="$(dirname "$DB_PATH")/.seeded"

echo "==> DB: $DB_PATH"
mkdir -p "$(dirname "$DB_PATH")"

echo "==> Applying migrations"
python manage.py migrate --noinput

if [ -f "$SEED_MARKER" ]; then
  echo "==> Seed marker present, skipping loaddata (saved builds are safe)"
else
  echo "==> First run: loading data.json"
  python manage.py loaddata data.json
  touch "$SEED_MARKER"
fi

echo "==> Starting gunicorn on 0.0.0.0:8000"
exec gunicorn myproject.wsgi:application \
  --bind 0.0.0.0:8000 \
  --workers 3 \
  --timeout 60 \
  --access-logfile - \
  --error-logfile -
