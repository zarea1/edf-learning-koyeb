#!/bin/sh
set -e
export PATH=/usr/lib/postgresql/15/bin:$PATH
mkdir -p /tmp/pgdata /tmp/pgrun /app/data/audio
if [ ! -s /tmp/pgdata/PG_VERSION ]; then initdb -D /tmp/pgdata -U freelingo --auth=trust >/tmp/initdb.log 2>&1; fi
postgres -D /tmp/pgdata -k /tmp/pgrun -p 5432 -h 127.0.0.1 >/tmp/postgres.log 2>&1 &
for i in $(seq 1 30); do pg_isready -h 127.0.0.1 -U freelingo && break; sleep 1; done
psql -h 127.0.0.1 -U freelingo -d postgres -tc "SELECT 1 FROM pg_database WHERE datname='freelingo'" | grep -q 1 || createdb -h 127.0.0.1 -U freelingo freelingo
psql -h 127.0.0.1 -U freelingo -d postgres -c "ALTER USER freelingo PASSWORD 'freelingo';" >/dev/null
redis-server --daemonize yes --port 6379 --save '' --appendonly no
cd /tmp && PYTHONPATH=/app/backend alembic -c /app/backend/alembic.ini upgrade head
cd /app/backend && uvicorn app.main:app --host 127.0.0.1 --port 8000 --workers 1 &
cd /app/frontend && PORT=7860 HOSTNAME=0.0.0.0 BACKEND_URL=http://localhost:8000 exec node .next/standalone/server.js
