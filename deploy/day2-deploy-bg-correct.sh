#!/bin/bash
set -e

ImageTag=$1
ImageName=${2:-"my-app"}
MaxRetries=${3:-15}
RetryIntervalSec=${4:-2}

if [[ -z "$ImageTag" ]]; then
    echo "사용법: $0 <ImageTag> [ImageName] [MaxRetries] [RetryIntervalSec]" >&2
    exit 1
fi

IncFile="$(pwd)/nginx/service-env.inc.d/service-env.inc"
NetworkName="bg-net"
NginxContainer="bg-nginx"
FullImage="${ImageName}:${ImageTag}"

if [[ ! -f "$IncFile" ]]; then
    echo "Nginx 설정 파일을 찾을 수 없습니다: $IncFile" >&2
    exit 1
fi

# 1. 현재 활성 슬롯 감지
if grep -q "app-blue" "$IncFile"; then
    ActiveSlot="blue"
    IdleSlot="green"
    IdlePort=8082
else
    ActiveSlot="green"
    IdleSlot="blue"
    IdlePort=8081
fi

ActiveContainer="app-$ActiveSlot"
IdleContainer="app-$IdleSlot"

echo "=========================================="
echo " [Blue-Green 자동 무중단 배포 시작]"
echo " - 배포 이미지  : $FullImage"
echo " - 현재 활성    : $ActiveContainer"
echo " - 배포 대상    : $IdleContainer (포트 $IdlePort)"
echo "=========================================="

# 2. 유휴 슬롯에 새 이미지 컨테이너 기동
echo -e "\n[1/4] 기존 유휴 컨테이너 정리 및 새 버전 기동 중..."
docker rm -f "$IdleContainer" >/dev/null 2>&1 || true

if ! docker run -d \
    --name "$IdleContainer" \
    --network "$NetworkName" \
    -p "${IdlePort}:8080" \
    -e "APP_COLOR=$IdleSlot" \
    -e "APP_VERSION=$ImageTag" \
    "$FullImage" >/dev/null; then
    echo "[실패] 컨테이너 실행에 실패했습니다. 기존 서비스($ActiveContainer)를 유지합니다."
    exit 1
fi

# 3. 헬스체크 폴링 (/actuator/health)
echo -e "\n[2/4] $IdleContainer 헬스체크 진행 중 (최대 ${MaxRetries}회)..."
HealthUrl="http://localhost:${IdlePort}/actuator/health"
IsHealthy="false"

for (( i=1; i<=MaxRetries; i++ )); do
    sleep "$RetryIntervalSec"
    Response=$(curl -s --max-time 2 "$HealthUrl" || true)
    if echo "$Response" | grep -q '"status"[[:space:]]*:[[:space:]]*"UP"'; then
        echo "  -> 시도 ${i}/${MaxRetries}: 헬스체크 통과 (status=UP)"
        IsHealthy="true"
        break
    else
        echo "  -> 시도 ${i}/${MaxRetries}: 아직 준비 중..."
    fi
done

# 헬스체크 실패 시 배포 자동 중단 및 실패 컨테이너 정리
if [[ "$IsHealthy" != "true" ]]; then
    echo -e "\n[차단] $IdleContainer 헬스체크 실패! 트래픽을 전환하지 않고 배포를 중단합니다."
    echo "실패 컨테이너 로그 (최근 20줄):"
    docker logs --tail 20 "$IdleContainer"
    docker rm -f "$IdleContainer" >/dev/null 2>&1 || true
    echo "기존 활성 슬롯($ActiveContainer)이 중단 없이 계속 서비스됩니다."
    exit 1
fi

# 4. Nginx 트래픽 전환
echo -e "\n[3/4] Nginx 트래픽을 $IdleContainer 로 전환 중..."
NewDirective="set \$service_url http://${IdleContainer}:8080;"
echo "$NewDirective" > "$IncFile"

if ! docker exec "$NginxContainer" nginx -t; then
    echo "[오류] Nginx 설정 검증 실패! 배포를 중단합니다."
    exit 1
fi

docker exec "$NginxContainer" nginx -s reload
echo "  -> Nginx 무중단 리로드 완료!"

# 5. 전환 검증 및 이전 슬롯 정지
echo -e "\n[4/4] 전환 결과 확인 및 이전 슬롯($ActiveContainer) 정지..."
Verify=$(curl -s --max-time 3 "http://localhost/api/version" || true)
echo "  -> 현재 서비스 응답: $Verify"

docker stop "$ActiveContainer" >/dev/null 2>&1 || true
echo -e "\n[완료] 무중단 배포가 성공적으로 끝났습니다! (활성 슬롯: $IdleContainer)"
