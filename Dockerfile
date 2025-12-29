FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV HF_HOME=/opt/hf
ENV HF_HUB_DISABLE_TELEMETRY=1

# 1) System deps
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip python3-venv \
    postgresql postgresql-contrib \
    curl ca-certificates \
    supervisor \
 && rm -rf /var/lib/apt/lists/*

# 2) Python venv (fix PEP 668)
ENV VENV_PATH=/opt/venv
RUN python3 -m venv ${VENV_PATH}
ENV PATH="${VENV_PATH}/bin:${PATH}"

RUN pip install --no-cache-dir -U pip setuptools wheel

# 3) Python packages
RUN pip install --no-cache-dir \
    django==4.2 \
    psycopg2-binary \
    qdrant-client \
    sentence-transformers \
    transformers \
    huggingface_hub

# 4) Qdrant binary (amd64)
RUN curl -L https://github.com/qdrant/qdrant/releases/download/v1.12.1/qdrant-linux-x86_64 \
      -o /usr/local/bin/qdrant && chmod +x /usr/local/bin/qdrant

# 5) Download embedding model at BUILD TIME (ONLINE)
#    IMPORTANT: ensure offline flags are NOT enabled here
RUN HF_HUB_OFFLINE=0 TRANSFORMERS_OFFLINE=0 python - <<'PY'
from huggingface_hub import snapshot_download

snapshot_download(
    repo_id="BAAI/bge-base-en-v1.5",
    local_dir="/opt/models/bge-base-en-v1.5",
    local_dir_use_symlinks=False
)
print("Downloaded /opt/models/bge-base-en-v1.5")
PY

# 6) Enable offline mode by default (RUNTIME)
ENV HF_HUB_OFFLINE=1
ENV TRANSFORMERS_OFFLINE=1

# 7) Copy Django app
WORKDIR /app
COPY app /app

# 8) Supervisor + entrypoint
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf
COPY start.sh /start.sh
RUN chmod +x /start.sh

EXPOSE 8000 6333
CMD ["/start.sh"]
