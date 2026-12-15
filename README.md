# DevOps-Lab-HongSeongWoo

멋쟁이사자처럼 클라우드 9기 **홍성우** 교육생의 DevOps 무중단 배포 및 쿠버네티스 실습 저장소입니다.

## 디렉터리 구조

```text
DevOps-Lab-HongSeongWoo/
├── app/       # 기존 Spring Boot 프로젝트(Proj-Part2-HongSeongWoo) 이식 영역
├── deploy/    # Nginx 설정, 배포 자동화 스크립트, Kubernetes / Argo Rollouts YAML
├── .gitignore
└── README.md
```

## 시작 가이드

1. 이 저장소를 로컬로 `git clone` 합니다.
2. 기존 Spring Boot 프로젝트(`Proj-Part2-HongSeongWoo`)의 소스 코드를 `.git` 폴더를 제외하고 `app/` 폴더 안에 복사합니다.
3. Nginx 설정, Docker Compose, 배포 스크립트, Kubernetes 매니페스트는 `deploy/` 폴더에서 관리합니다.
4. 저장소의 Issues 탭에 등록된 1주차 일일 실습 체크리스트를 진행하며 완료 항목을 체크하고 이슈를 마감합니다.

* Dockerfile build는 backend/Dockerfile에서
```
# 1. Blue 슬롯 실행 (v1, 호스트 8081 -> 컨테이너 8080)
docker run -d \
      --name app-blue \
      --network bg-net \
      -p 8081:8080 \
      -e APP_COLOR=blue \
      -e APP_VERSION=v1 \
      my-app:v1

# 2. Green 슬롯 실행 (v2, 호스트 8082 -> 컨테이너 8080)
docker run -d \
      --name app-green \
      --network bg-net \
      -p 8082:8080 \
      -e APP_COLOR=green \
      -e APP_VERSION=v2 \
      my-app:v2
```
* 3번째 nginx build는 deploy/에서
```
# 3. nginx 리버스 프록시 실행
docker run -d \
      --name bg-nginx \
      --network bg-net \
      -p 80:80 \
      -v "$PWD/nginx/nginx.conf.d:/etc/nginx:rw" \
      -v "$PWD/nginx/service-env.inc.d:/etc/nginx/conf.d:rw" \
      nginx:alpine
```
* rollback, deploy는 deploy/에서
* Bash
```
./day2-deploy-bg.sh v2 my-app
./day2-deploy-bg.sh v3-bad my-app 5 1

./day2-rollback-bg.sh
```
* PowerShell
```
Set-Location C:\workspace\DevOps-Lab-HongSeongWoo
docker build -f .\deploy\Dockerfile.bad -t my-app:v3-bad .
.\deploy\deploy-bg.ps1 -ImageTag v2

.\deploy\rollback-bg.ps1
```
