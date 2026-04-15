#!/usr/bin/env bash
# Run as: sudo bash /home/hngdevops/personal-api-stage/deploy/vps_deploy.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo: sudo bash $0" >&2
  exit 1
fi

APP_DIR=/opt/personal-api
STAGE_DIR=/home/hngdevops/personal-api-stage
SERVICE_NAME=personal-api
APP_PORT=8080

echo "[1/9] apt packages"
apt-get update -y
apt-get install -y python3-venv python3-pip

echo "[2/9] prepare $APP_DIR"
mkdir -p "$APP_DIR"

echo "[3/9] copy app files"
rm -rf "$APP_DIR/src" "$APP_DIR/deploy"
mkdir -p "$APP_DIR/src" "$APP_DIR/deploy"
cp "$STAGE_DIR/src/app.py"                     "$APP_DIR/src/app.py"
cp "$STAGE_DIR/requirements.txt"               "$APP_DIR/requirements.txt"
cp "$STAGE_DIR/deploy/personal-api.service"    "$APP_DIR/deploy/personal-api.service"
cp "$STAGE_DIR/deploy/nginx.personal-api.conf" "$APP_DIR/deploy/nginx.personal-api.conf"

cat > "$APP_DIR/.env" <<'EOF'
ME_NAME=Kelechi Uba
ME_EMAIL=kcsplace20@gmail.com
ME_GITHUB=https://github.com/Kaycee-dev
EOF
chmod 640 "$APP_DIR/.env"

echo "[4/9] venv + deps"
python3 -m venv "$APP_DIR/.venv"
"$APP_DIR/.venv/bin/pip" install --quiet --upgrade pip
"$APP_DIR/.venv/bin/pip" install --quiet -r "$APP_DIR/requirements.txt"

echo "[5/9] hand ownership to www-data"
chown -R www-data:www-data "$APP_DIR"
chmod 640 "$APP_DIR/.env"

echo "[6/9] install systemd unit"
install -m 644 "$APP_DIR/deploy/personal-api.service" /etc/systemd/system/${SERVICE_NAME}.service
systemctl daemon-reload
systemctl enable --now ${SERVICE_NAME}
sleep 1
systemctl --no-pager --full status ${SERVICE_NAME} | head -15 || true

echo "[7/9] local smoke test on 127.0.0.1:${APP_PORT}"
curl -s -o /dev/null -w "GET /       %{http_code} %{content_type}\n" http://127.0.0.1:${APP_PORT}/
curl -s -o /dev/null -w "GET /health %{http_code} %{content_type}\n" http://127.0.0.1:${APP_PORT}/health
curl -s -o /dev/null -w "GET /me     %{http_code} %{content_type}\n" http://127.0.0.1:${APP_PORT}/me

echo "[8/9] nginx: drop default_server from stage0 block and install stage1 site"
sed -i 's/listen 80 default_server;/listen 80;/' /etc/nginx/sites-enabled/default
sed -i 's/listen \[::\]:80 default_server;/listen [::]:80;/' /etc/nginx/sites-enabled/default

install -m 644 "$APP_DIR/deploy/nginx.personal-api.conf" /etc/nginx/sites-available/${SERVICE_NAME}
ln -sf /etc/nginx/sites-available/${SERVICE_NAME} /etc/nginx/sites-enabled/${SERVICE_NAME}
nginx -t
systemctl reload nginx

echo "[9/9] public smoke test on 34.76.24.38"
curl -s -o /dev/null -w "GET /       %{http_code} %{content_type}\n" http://34.76.24.38/
curl -s -o /dev/null -w "GET /health %{http_code} %{content_type}\n" http://34.76.24.38/health
curl -s -o /dev/null -w "GET /me     %{http_code} %{content_type}\n" http://34.76.24.38/me

echo "done."
