# Student Management System – Docker, CI/CD & Kali Deployment Guide

Flow: **your laptop → GitHub → GitHub Actions (CI) → GHCR image → self-hosted runner on Kali → running container**

```
 git push main
      │
      ▼
 GitHub Actions ─ ci.yml  (lint, schema check, build image, smoke test)
      │
      ├─ cd.yml / publish  (ubuntu-latest): build image → push to ghcr.io/<you>/<repo>:<sha>
      │
      └─ cd.yml / deploy   (self-hosted, label "kali"): docker compose pull + up → health check → rollback on failure
                                   │
                                   ▼
                        http://127.0.0.1:8080/students   (Kali)
```

---------------------------------------------------------------------

## 0. What is in this project

| Path | Purpose |
|------|---------|
| `src/`, `templates/`, `config/routes.php`, `database/schema.sql` | Your original CakePHP app layer (unchanged) |
| `Dockerfile` | PHP 8.3 + Apache. Creates a fresh CakePHP 5 skeleton at build time and overlays your files (same as the manual README steps) |
| `docker/` | `entrypoint.sh` (creates SQLite DB on first start), `app_local.php` (env-driven config), `apache-vhost.conf` |
| `docker-compose.yml` | Runs a prebuilt image (used for deployment) |
| `docker-compose.dev.yml` | Adds `build: .` for local builds |
| `.github/workflows/ci.yml` | Lint + build + smoke test on every PR and push |
| `.github/workflows/cd.yml` | Publish image to GHCR, then deploy on the Kali runner |
| `scripts/setup-kali.sh` | Installs Docker + Compose on Kali |
| `scripts/deploy.sh` | Deploy + health check + automatic rollback |
| `scripts/rollback.sh`, `scripts/backup-db.sh` | Manual rollback, SQLite backup |
| `.env.example` | Variables for local runs |

Your database is **SQLite stored in a Docker volume** (`student_data`), so data survives redeployments.

---------------------------------------------------------------------

## 1. Prepare Kali (once)

```bash
cd Student_Management_System_CakePHP
bash scripts/setup-kali.sh
# log out/in (or: newgrp docker), then verify:
docker run --rm hello-world
docker compose version        # or: docker-compose version
```

Check your CPU architecture – it matters for the image:

```bash
uname -m      # x86_64 = amd64 (default) | aarch64 = arm64 (see section 5, PLATFORMS)
```

## 2. Test locally before touching GitHub

```bash
cp .env.example .env
sed -i "s/^SECURITY_SALT=.*/SECURITY_SALT=$(openssl rand -hex 32)/" .env

docker compose -f docker-compose.yml -f docker-compose.dev.yml up --build -d
docker compose ps                       # wait for "healthy"
curl -I http://127.0.0.1:8080/students  # HTTP/1.1 200 OK
```

Open <http://127.0.0.1:8080/students> – you should see the two sample students. Stop with
`docker compose -f docker-compose.yml -f docker-compose.dev.yml down` (add `-v` to also delete the database).

The first build downloads CakePHP via Composer, so it needs internet access and takes a few minutes.

## 3. Push to GitHub

1. Create an empty repository on GitHub (e.g. `student-management`). **Private is recommended** because a self-hosted runner executes code on your machine.
2. In the project folder:

```bash
git init -b main
git add .
git commit -m "Student Management System with Docker + CI/CD"
git remote add origin https://github.com/<YOUR_USER>/student-management.git
git push -u origin main
```

`.env` and `*.sqlite` are in `.gitignore`, so no secret or database is committed.

> The first push will start CI and CD. CD's *deploy* job will wait until a runner exists (section 5) – that is expected. Do sections 4 and 5 now, or just re-run the workflow afterwards.

## 4. Create the secrets (GitHub → Settings → Secrets and variables → Actions)

Generate the value on Kali: `openssl rand -hex 32`

### Required

| Secret | What for |
|--------|----------|
| `SECURITY_SALT` | CakePHP security salt. Passed to the container at deploy time, never stored in Git or the image |

`GITHUB_TOKEN` is created automatically by GitHub (used to push/pull GHCR) – do **not** create it.

### Optional secrets (already wired in `cd.yml`)

| Secret | What for |
|--------|----------|
| `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` | Deploy success/failure notification (skipped if not set) |

### Recommended extra secrets (for when you grow the project; not used by the current workflows)

| Secret | When you would need it |
|--------|------------------------|
| `SLACK_WEBHOOK_URL` / `DISCORD_WEBHOOK_URL` | Notifications on Slack/Discord instead of Telegram |
| `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` | If you publish to Docker Hub instead of GHCR |
| `DB_HOST`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` | If you move from SQLite to MySQL/PostgreSQL |
| `SSH_HOST`, `SSH_USER`, `SSH_PRIVATE_KEY` | If you later deploy to a *remote* server instead of the self-hosted runner |
| `SNYK_TOKEN` / `CODECOV_TOKEN` | Dependency/security scanning and coverage reports |
| `MAIL_USERNAME`, `MAIL_PASSWORD` | If the app starts sending email (CakePHP mailer) |

### Variables (not secret – "Variables" tab)

| Variable | Default | Meaning |
|----------|---------|---------|
| `APP_PORT` | `8080` | Port on Kali |
| `APP_BIND` | `127.0.0.1` | `127.0.0.1` = this machine only; `0.0.0.0` = reachable from your LAN |
| `PLATFORMS` | `linux/amd64` | Use `linux/amd64,linux/arm64` if Kali is ARM (VM on Apple Silicon, Raspberry Pi) |
| `DEPLOY_DIR` | `~/student-management` | Where the compose file lives on Kali |

Optional hardening: *Settings → Environments → New environment → `production`* and add required reviewers, so every deployment needs your approval. (The workflow already references this environment.)

## 5. Register the self-hosted runner on Kali

1. GitHub repo → **Settings → Actions → Runners → New self-hosted runner** → choose **Linux** and your architecture (x64 or ARM64).
2. GitHub shows the exact commands with a one-time token. Run them **as your normal user, not root**. They look like this (copy the real ones from the page – versions and tokens change):

```bash
mkdir ~/actions-runner && cd ~/actions-runner
curl -o actions-runner-linux-x64-<VERSION>.tar.gz -L <URL shown on GitHub>
tar xzf ./actions-runner-linux-x64-<VERSION>.tar.gz
./config.sh --url https://github.com/<YOUR_USER>/student-management --token <TOKEN_FROM_GITHUB>
```

3. Answer the prompts:
   - Runner group → press Enter
   - Runner name → e.g. `kali-box`
   - **Additional labels → type `kali`** (the workflow uses `runs-on: [self-hosted, linux, kali]`)
   - Work folder → Enter
4. Install as a service so it survives reboots:

```bash
cd ~/actions-runner
sudo ./svc.sh install "$USER"
sudo ./svc.sh start
sudo ./svc.sh status        # should say active (running)
```

5. The runner user must be in the `docker` group (done by `setup-kali.sh`). If you added it after installing the service: `sudo ./svc.sh stop && sudo ./svc.sh start`.
6. GitHub → Settings → Actions → Runners should now show the runner as **Idle**.

If you just want to test without a service: `./run.sh` (stops when you close the terminal).

## 6. Deploy

```bash
git commit --allow-empty -m "Trigger deploy" && git push
```

Watch **GitHub → Actions**: `CI` runs lint + smoke test; `CD` runs *publish* (builds and pushes the image) then *deploy* (on your Kali runner). When it is green:

```bash
docker ps                                   # student-management ... (healthy)
curl -I http://127.0.0.1:8080/students      # 200 OK
```

Open <http://127.0.0.1:8080/students>. You can also start CD manually: **Actions → CD → Run workflow**.

## 7. Day-to-day

| Task | Command |
|------|---------|
| Ship a change | commit + `git push` to `main` |
| Logs | `docker logs -f student-management` |
| Roll back to previous version | `bash scripts/rollback.sh` (or *re-run* an older successful CD run in GitHub – it redeploys that commit's image) |
| Backup database | `bash scripts/backup-db.sh` |
| Restore database | `docker cp backup.sqlite student-management:/var/www/data/student_management.sqlite && docker exec student-management chown www-data:www-data /var/www/data/student_management.sqlite && docker restart student-management` |
| Open a shell in the container | `docker exec -it student-management bash` |
| Reset everything (deletes data!) | `cd ~/student-management && docker compose -p student-management down -v` |

Deployments roll back automatically: if the new container is not "healthy" within about two minutes, `deploy.sh` restarts the previous image and the workflow is marked failed.

## 8. Security notes (important on Kali)

- **Self-hosted runner = remote code execution on your machine** for anyone who can trigger a workflow. Keep the repo private, or if it must be public set *Settings → Actions → General → Fork pull request workflows* to "Require approval for all outside collaborators". The deploy job only runs on pushes to `main` / manual dispatch, never on pull requests, and CI uses GitHub-hosted runners.
- Membership of the `docker` group is effectively root. Use a dedicated low-privilege Kali user for the runner if possible.
- The app binds to `127.0.0.1` by default. Only change `APP_BIND` to `0.0.0.0` if you really want LAN access, and never expose it directly to the internet without HTTPS (put a reverse proxy such as Caddy/Nginx in front).
- Rotate `SECURITY_SALT` only when needed (it invalidates sessions/CSRF tokens); to rotate, update the secret and re-run CD.
- The app has no login system – anyone who can reach the port can edit student records.
- Keep the runner updated (GitHub shows a banner when a new version is available) and run `sudo apt update && sudo apt full-upgrade` regularly.

## 9. Troubleshooting

| Symptom | Fix |
|---------|-----|
| Deploy job stays "Waiting for a runner" | Runner offline or missing label `kali`. Check `sudo ./svc.sh status` and the labels in *Settings → Runners* |
| `permission denied ... /var/run/docker.sock` | Runner user not in `docker` group → `sudo usermod -aG docker $USER`, restart the runner service |
| `SECURITY_SALT is required` | Secret missing/misspelled in GitHub (name must be exactly `SECURITY_SALT`) |
| `exec format error` | Image architecture ≠ Kali architecture → set variable `PLATFORMS=linux/amd64,linux/arm64` and re-run CD |
| `pull access denied` / `unauthorized` for ghcr.io | In the deploy job `packages: read` is already set. If you pull manually, `docker login ghcr.io` with a Personal Access Token having `read:packages` |
| Runner `./config.sh` / `installdependencies.sh` complains about the OS | Install the .NET runtime deps manually: `sudo apt install -y libicu-dev libssl-dev libkrb5-3 zlib1g`; as a last resort export `DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1` |
| Port already in use | Set variable `APP_PORT` to a free port (e.g. 8081) and re-deploy |
| `docker compose` not found | Install the plugin (`scripts/setup-kali.sh` tries `docker-compose-v2`, `docker-compose-plugin`, `docker-compose`); the scripts also work with the old `docker-compose` binary |
| Blank page / error 500 | `docker logs student-management`; also `docker exec student-management ls -la /var/www/data` (must be owned by `www-data`) |
| Want debug output | Build with `--build-arg COMPOSER_FLAGS=""` (keeps DebugKit) and run with `DEBUG=true`. Never in production |

## 10. Things to know / limitations

- SQLite in a single container is fine for a learning/demo/internal tool. For many concurrent users, move to MySQL/PostgreSQL (add a `db` service and the `DB_*` secrets above).
- The image is rebuilt from `cakephp/app:~5.0`, so each build picks up the newest 5.x release. For fully reproducible builds, commit the generated `composer.lock` into your repo and copy it in the Dockerfile.
- Action versions in the workflows are pinned to major versions (`@v4`, `@v3`, `@v6`). Check for newer majors from time to time.
