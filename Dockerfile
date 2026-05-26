FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt /app/requirements.txt
RUN pip install --no-cache-dir -r requirements.txt

COPY crypto_alpha /app/crypto_alpha
COPY accounts.txt /app/accounts.txt
COPY .env.example /app/.env.example

RUN mkdir -p /app/logs

CMD ["python", "-m", "crypto_alpha.scheduler"]
