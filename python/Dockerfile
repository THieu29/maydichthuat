FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=7860

RUN apt-get update && apt-get install -y --no-install-recommends \
    libsndfile1 ca-certificates && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app
RUN pip install --no-cache-dir uv

COPY pyproject.toml uv.lock README.md ./
COPY src ./src
COPY tools ./tools
COPY data ./data

RUN uv sync --frozen --no-dev && \
    uv run python tools/download_models.py

EXPOSE 7860
CMD ["sh", "-c", "uv run uvicorn vtrans.main:app_factory --factory --host 0.0.0.0 --port ${PORT:-7860}"]
