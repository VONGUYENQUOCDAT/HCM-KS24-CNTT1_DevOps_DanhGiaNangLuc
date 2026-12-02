#!/bin/sh
# Mục 4.1.3 – chạy PostgreSQL bằng image có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
set -e
docker rm -f pg-csv >/dev/null 2>&1 || true

docker run -d \
  --name pg-csv \
  --restart unless-stopped \
  -p 5435:5432 \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=postgres \
  -e POSTGRES_DB=csv \
  -v pgdata-csv:/var/lib/postgresql/data \
  postgres:15-alpine