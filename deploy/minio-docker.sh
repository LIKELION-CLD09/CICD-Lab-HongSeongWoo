#!/bin/bash

# 1. MinIO 데이터를 보존할 Docker 볼륨 생성
docker volume create minio-data

# 2. MinIO 컨테이너 실행 (9000: S3 API, 9001: 웹 콘솔)
docker run -d \
  --name minio \
  -p 9000:9000 \
  -p 9001:9001 \
  -e "MINIO_ROOT_USER=minioadmin" \
  -e "MINIO_ROOT_PASSWORD=minioadmin123" \
  -v minio-data:/data \
  pgsty/minio:latest server /data --console-address ":9001"
