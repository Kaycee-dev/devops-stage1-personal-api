# DevOps Stage 1 - Personal API

A minimal JSON API for HNG14 DevOps Stage 1, by Kelechi Uba. It exposes three routes, runs on a non-public local port (`127.0.0.1:8080`), and is served publicly through an Nginx reverse proxy on a Linux VPS (GCP, Ubuntu 22.04) under `systemd`.

## Stack

- Python 3.12
- FastAPI + Uvicorn
- Nginx (reverse proxy)
- systemd (process manager)

## Live URL

`http://34.76.24.38`

The server is a GCP Ubuntu 22.04 VPS (`europe-west1-b`) reused from Stage 0. Stage 0's TLS site at `https://kelechiuba.duckdns.org` remains untouched; Stage 1 is served over plain HTTP on the IP via a new Nginx `default_server` block on port 80 that reverse-proxies to the FastAPI process on `127.0.0.1:8080`.

## Endpoints

All three endpoints return HTTP `200`, `Content-Type: application/json`, and respond in well under 500 ms.

### `GET /`

```json
{"message": "API is running"}
```

### `GET /health`

```json
{"message": "healthy"}
```

### `GET /me`

```json
{
  "name": "Kelechi Uba",
  "email": "kcsplace20@gmail.com",
  "github": "https://github.com/Kaycee-dev"
}
```

Identity values are read from environment variables (`ME_NAME`, `ME_EMAIL`, `ME_GITHUB`) so they can be injected at deploy time without code changes.

## Run locally

```bash
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env              # edit with real identity values
export $(grep -v '^#' .env | xargs)   # or use a dotenv loader
uvicorn src.app:app --host 127.0.0.1 --port 8080
```

Then:

```bash
curl -i http://127.0.0.1:8080/
curl -i http://127.0.0.1:8080/health
curl -i http://127.0.0.1:8080/me
```

## Deploy to a VPS (Ubuntu)

```bash
# on the VPS
sudo apt update && sudo apt install -y python3-venv nginx
sudo mkdir -p /opt/personal-api
sudo chown -R www-data:www-data /opt/personal-api

# copy this repo into /opt/personal-api, then:
cd /opt/personal-api
sudo -u www-data python3 -m venv .venv
sudo -u www-data .venv/bin/pip install -r requirements.txt
sudo -u www-data cp .env.example .env
sudo -u www-data nano .env        # fill in real identity values

# systemd
sudo cp deploy/personal-api.service /etc/systemd/system/personal-api.service
sudo systemctl daemon-reload
sudo systemctl enable --now personal-api
sudo systemctl status personal-api

# nginx
sudo cp deploy/nginx.personal-api.conf /etc/nginx/sites-available/personal-api
sudo ln -sf /etc/nginx/sites-available/personal-api /etc/nginx/sites-enabled/personal-api
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t && sudo systemctl reload nginx

# firewall: allow only 22/80/443, NOT 8080
sudo ufw allow OpenSSH
sudo ufw allow 'Nginx Full'
sudo ufw enable
```

Verify:

```bash
curl -i http://<public-ip>/
curl -i http://<public-ip>/health
curl -i http://<public-ip>/me
# confirm the app port is NOT publicly reachable:
curl -i http://<public-ip>:8080/   # should fail/timeout
```

## Repo layout

```
devops-stage1-personal-api/
├── README.md
├── requirements.txt
├── .env.example
├── src/
│   └── app.py
├── deploy/
│   ├── personal-api.service
│   └── nginx.personal-api.conf
└── docs/
```
