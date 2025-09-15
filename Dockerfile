# ===== Builder =====
FROM python:3.12 AS builder

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /app

RUN pip install poetry && \
    poetry config virtualenvs.in-project true

COPY pyproject.toml poetry.lock ./
RUN poetry install --no-interaction --no-ansi

# ===== Base =====
FROM python:3.12-slim AS base

ENV DATA_DIR=/var/lib/data \
    PYTHONPATH=/app \
    PATH="/app/.venv/bin:$PATH"

WORKDIR /app

# System deps needed by your app
#RUN apt-get update && \
#    apt-get install -y --no-install-recommends \
#        chromium-driver \
#        tesseract-ocr \
#        tesseract-ocr-eng \
#        tesseract-ocr-deu \
#        libtesseract-dev \
#    && rm -rf /var/lib/apt/lists/*

# App + venv
COPY --from=builder /app/.venv .venv/
COPY . .

EXPOSE 8000

# ===== Dev =====
FROM base AS dev
ENV DEBUG=true \
    CALL_DEBUG=true \
    PYTHONPATH=/app
# Uses reload; expects your FastAPI app at /app/app/main.py with `app = FastAPI()`
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]

# ===== Prod =====
FROM base AS prod
ENV DEBUG=false \
    CALL_DEBUG=false \
    PYTHONPATH=/app \
    UVICORN_HOST=0.0.0.0 \
    UVICORN_PORT=8000 \
    UVICORN_WORKERS=1
# No reload in prod; scale workers via UVICORN_WORKERS
CMD ["sh", "-c", "uvicorn", "app.main:app", "--host", "$UVICORN_HOST", "--port", "$UVICORN_PORT", "--workers", "$UVICORN_WORKERS"]
