#!/bin/bash
set -e

IncFile="$(pwd)/nginx/service-env.inc.d/service-env.inc"
NginxContainer="bg-nginx"

if [[ ! -f "$IncFile" ]]; then
    echo "Nginx 설정 파일을 찾을 수 없습니다: $IncFile" >&2
    exit 1
fi

# 1. 현재 활성 슬롯과 이전(복구 대상) 슬롯 판별
CurrentConfig=$(cat $IncFile)
if grep -q "app-blue" "$IncFile"; then
    CurrentSlot="blue"
    PrevSlot="green"
    PrevPort=8082
else
    CurrentSlot="green"
    PrevSlot="blue"
    PrevPort=8081
fi

CurrentContainer="app-$CurrentSlot"
PrevContainer="app-$PrevSlot"

echo "=========================================="
echo " [긴급 롤백 시작]"
echo " - 장애 슬롯 (정지 대상) : $CurrentContainer"
echo " - 복구 슬롯 (전환 대상) : $PrevContainer"
echo "=========================================="

# 2. 이전 슬롯 컨테이너 존재 확인 및 재시작
Exists=$(docker ps -a --filter "name=^/${PrevContainer}$" --format "{{.Names}}")
if [[ ! -n $Exists ]]; then
    echo "[실패] 복구할 이전 컨테이너($PrevContainer)가 존재하지 않습니다."
    exit 1
fi

echo -e "\n[1/3] 이전 정상 컨테이너($PrevContainer) 기동 중..."
docker start $PrevContainer || /dev/null

# 3. 이전 슬롯 헬스체크 확인
echo "[2/3] $PrevContainer 상태 확인 중..."
HealthUrl="http://localhost:${PrevPort}/actuator/health"
IsHealthy="false"

for (( i=1; $i < 15; $i++ )); do
    sleep 1

    Response=$(curl -s --max-time 2 "$HealthUrl" || true)
    if echo "$Response" | grep -q '"status"[[:space:]]*:[[:space:]]*"UP"'; then
        echo "  -> 복구 슬롯 준비 완료 (${i}초 소요, status=UP)"
        IsHealthy="true"
        break
    else
        echo "  -> 대기 중 (${i}초)..."
    fi
done

if [[ $IsHealthy != "true" ]]; then
    echo "[실패] 이전 슬롯($PrevContainer) 헬스체크에 실패해 롤백을 중단합니다."
    exit 1
fi

# 4. Nginx 트래픽 즉시 복원 및 장애 슬롯 정지
echo "[3/3] Nginx 트래픽을 $PrevContainer 로 즉시 되돌리는 중..."
echo "set \$service_url http://${PrevContainer}:8080;" > $IncFile
docker exec $NginxContainer nginx -s reload

docker stop "$CurrentContainer" >/dev/null 2>&1 || true

Verify=$(curl -s --max-time 3 "http://localhost/api/version" || true)
echo -e "\n[롤백 완료] 현재 서비스 응답: $Verify"
