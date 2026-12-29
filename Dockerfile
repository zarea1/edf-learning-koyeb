FROM node:22-bookworm-slim AS node
FROM python:3.13-slim-bookworm
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx && apt-get update && apt-get install -y --no-install-recommends curl unzip ca-certificates postgresql redis-server gcc libpq-dev && rm -rf /var/lib/apt/lists/*
WORKDIR /app
ARG SOURCE_URL=https://muse.ai/files/1488226891035824/3267036510158636/z42z5i4cjaf3ov4iyl3on5cx/EDF-Learning-FreeLingo.zip
RUN curl -L -o /tmp/src.zip "$SOURCE_URL" && unzip -q /tmp/src.zip -d /tmp/src && cp -a /tmp/src/freelingo-src/. /app/ && rm -rf /tmp/src /tmp/src.zip && ls /app
RUN cd /app/frontend && npm ci --no-audit --no-fund
ENV NEXT_TELEMETRY_DISABLED=1 NEXT_PUBLIC_API_URL= BACKEND_URL=http://localhost:8000
RUN cd /app/frontend && node scripts/copy-vad-models.js || true; npm run build
RUN pip install --no-cache-dir -r /app/backend/requirements.txt
COPY start.sh /app/start.sh
RUN chmod +x /app/start.sh && useradd -m -u 1000 app && mkdir -p /app/data/audio /app/backend/avatars && chown -R app:app /app
USER app
ENV NODE_ENV=production PORT=7860 HOSTNAME=0.0.0.0 DATABASE_URL=postgresql+asyncpg://freelingo:freelingo@localhost:5432/freelingo REDIS_URL=redis://localhost:6379/0 SECRET_KEY=change-me-in-space-secrets-0123456789abcdef CORS_ORIGINS=["https://edf-learning-edf-learning.hf.space","http://localhost:7860"] COOKIE_SECURE=true APP_BASE_URL=https://edf-learning-edf-learning.hf.space AUDIO_STORAGE_PATH=/app/data/audio LLM_PROVIDER=ollama OLLAMA_BASE_URL=http://localhost:11434 OLLAMA_MODEL=llama3.1 TTS_PROVIDER=local STT_PROVIDER=local EMAIL_ENABLED=false ALLOW_REGISTRATION=true FIRST_USER_IS_ADMIN=true
EXPOSE 7860
CMD ["/app/start.sh"]
