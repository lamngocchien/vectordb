cat > start.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail

export PGDATA="/var/lib/postgresql/data"
export QDRANT_STORAGE="/opt/qdrant/storage"

mkdir -p "$PGDATA" "$QDRANT_STORAGE"
chown -R postgres:postgres /var/lib/postgresql

# Init DB lần đầu
if [ ! -f "$PGDATA/PG_VERSION" ]; then
  echo "[start] initdb..."
  su - postgres -c "/usr/lib/postgresql/16/bin/initdb -D $PGDATA"
fi

# Start postgres tạm để setup
echo "[start] starting postgres (temp)..."
su - postgres -c "/usr/lib/postgresql/16/bin/pg_ctl -D $PGDATA -o '-c listen_addresses=localhost' -w start"

# Create DB app nếu chưa có
echo "[start] ensure database 'app'..."
su - postgres -c "psql -tAc \"SELECT 1 FROM pg_database WHERE datname='app'\" | grep -q 1 || createdb app"

# Migrate
echo "[start] migrate..."
cd /app
python manage.py migrate --noinput

# Create superuser (nếu chưa có)
DJANGO_SUPERUSER_USERNAME="${DJANGO_SUPERUSER_USERNAME:-admin}"
DJANGO_SUPERUSER_PASSWORD="${DJANGO_SUPERUSER_PASSWORD:-admin123}"
DJANGO_SUPERUSER_EMAIL="${DJANGO_SUPERUSER_EMAIL:-admin@example.com}"

echo "[start] ensure superuser: $DJANGO_SUPERUSER_USERNAME"
python manage.py shell - <<PY
import os
from django.contrib.auth import get_user_model
User = get_user_model()
u = os.environ.get("DJANGO_SUPERUSER_USERNAME","admin")
p = os.environ.get("DJANGO_SUPERUSER_PASSWORD","admin123")
e = os.environ.get("DJANGO_SUPERUSER_EMAIL","admin@example.com")
if not User.objects.filter(username=u).exists():
    User.objects.create_superuser(username=u, email=e, password=p)
    print("Created superuser:", u)
else:
    print("Superuser already exists:", u)
PY

# Stop postgres tạm; supervisor sẽ start lại
echo "[start] stopping postgres (temp)..."
su - postgres -c "/usr/lib/postgresql/16/bin/pg_ctl -D $PGDATA -m fast -w stop"

echo "[start] starting supervisord..."
exec /usr/bin/supervisord -c /etc/supervisor/conf.d/supervisord.conf
SH

chmod +x start.sh
