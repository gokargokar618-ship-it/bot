# Multi-stage production Dockerfile
FROM python:3.11-slim AS builder

WORKDIR /app

# Install system build dependencies and FFmpeg for audio processing
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    gcc \
    g++ \
    make \
    cmake \
    libpq-dev \
    libopus-dev \
    libssl-dev \
    python3-dev \
    ffmpeg \
    libopus0 \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir --user -r requirements.txt

# Final Runtime Image
FROM python:3.11-slim

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg \
    libpq5 \
    postgresql-client \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy installed wheels from builder
COPY --from=builder /root/.local /root/.local
ENV PATH=/root/.local/bin:$PATH

# Copy project files explicitly to guarantee /app/migrations is present
COPY alembic.ini .
COPY migrations/ migrations/
COPY src/ src/
COPY requirements.txt .

# Environment Defaults
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    ENVIRONMENT=production

EXPOSE 8000

# Run database migrations and start bot
CMD ["sh", "-c", "cd /app && alembic upgrade head && python src/main.py"]
