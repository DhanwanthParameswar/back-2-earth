# The ECHO companion backend (api.back2earth.pp.ua), as run on Google Cloud Run.
# Build from the server/ folder:  docker build -t back2earth-api server
# Settings come from the environment (see the top of companion_server.py); the secrets
# (GEMINI_API_KEY(S), ELEVENLABS_API_KEY, DATABASE_URL) come from Secret Manager.
FROM python:3.14-slim

RUN pip install --no-cache-dir "psycopg[binary]==3.3.2"

WORKDIR /app
COPY companion_server.py escape_dialogue.py game_db.py save_games.py ./

# Cloud Run sends traffic to $PORT (8080) and puts the visitor's IP last in X-Forwarded-For.
# Gemini flash-lite NPC replies take up to ~7 s; the code default of 6 s timed most out.
ENV COMPANION_HOST=0.0.0.0 \
    PORT=8080 \
    CLIENT_IP_HEADER=X-Forwarded-For \
    NPC_MODEL_TIMEOUT=12 \
    PYTHONUNBUFFERED=1
USER nobody
EXPOSE 8080
CMD ["python", "-B", "companion_server.py"]
