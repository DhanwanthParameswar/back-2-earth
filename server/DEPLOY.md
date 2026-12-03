# Deploying the ECHO backend (Google Cloud Run)

`api.back2earth.pp.ua` is this folder's `companion_server.py`, running as a container on
Google Cloud Run (region `us-east1`, inside the free tier). It scales to zero when nobody
is playing, so the first request after a quiet spell waits a second or two while it starts.

- **One instance at most** (`--max-instances 1`): voice lines the server synthesizes are
  kept in memory and fetched by a second request (`/npc/audio/<id>.mp3`), so every request
  must reach the same instance. The cache is lost when it scales to zero; the game's
  pre-recorded lines are unaffected.
- **Visitor IP** comes from the last entry of `X-Forwarded-For`, which Cloud Run's front
  end sets (`CLIENT_IP_HEADER` in the Dockerfile). It drives the per-IP rate limits.
- **Secrets** live in Secret Manager and reach the container as environment variables:

  | Secret | Env var |
  |---|---|
  | `gemini-api-key` | `GEMINI_API_KEY` |
  | `gemini-api-keys` | `GEMINI_API_KEYS` (extra keys, comma-separated) |
  | `elevenlabs-api-key` | `ELEVENLABS_API_KEY` (pinned to version 1; the key is invalid since 2026-12, so live voice fails) |
  | `database-url` | `DATABASE_URL` (Tiger/Timescale Cloud Postgres) |

- **Custom domain**: a Cloud Run domain mapping (`gcloud beta run domain-mappings`, made
  2026-12-03) with a Google-managed certificate. In Cloudflare, `api` is a DNS-only CNAME to
  `ghs.googlehosted.com`; turning on the orange-cloud proxy breaks certificate renewal. The
  domain is verified in Google Search Console (TXT record on the apex).

## Deploy a new version

Pushing to `main` with changes under `server/` deploys automatically
(`.github/workflows/deploy-api.yml`: unit tests, then this same command, signed in to Google
through Workload Identity Federation, no stored keys). By hand, Cloud Build builds the image
from this folder's `Dockerfile` (no local Docker needed):

```bash
gcloud run deploy back2earth-api --source server --region us-east1
```

Settings from the first deploy carry over. The full first-time command, for reference:

```bash
gcloud run deploy back2earth-api --source server --region us-east1 \
  --allow-unauthenticated --min-instances 0 --max-instances 1 \
  --memory 256Mi --cpu 1 --concurrency 40 --timeout 60 \
  --set-secrets GEMINI_API_KEY=gemini-api-key:latest,GEMINI_API_KEYS=gemini-api-keys:latest,ELEVENLABS_API_KEY=elevenlabs-api-key:latest,DATABASE_URL=database-url:latest
```

## Change a key

```bash
printf %s "$NEW_KEY" | gcloud secrets versions add elevenlabs-api-key --data-file=-
gcloud run services update back2earth-api --region us-east1 \
  --update-secrets ELEVENLABS_API_KEY=elevenlabs-api-key:latest   # undo the version-1 pin
```

Then disable the old version (`gcloud secrets versions disable <n> --secret ...`): the
free tier covers 6 active secret versions.

## Check it

```bash
curl -s https://api.back2earth.pp.ua/health
gcloud run services logs read back2earth-api --region us-east1 --limit 50
```

`/health` reports `mode` (live or mock), `npc_voice` and `database`.

## Run it locally

```bash
python3 server/companion_server.py          # 127.0.0.1:8787; COMPANION_MOCK=1 for canned lines
```

Needs `pip install "psycopg[binary]"` for the database, and a Python whose `hashlib` has
`scrypt` (Homebrew or python.org builds; Xcode's does not).
