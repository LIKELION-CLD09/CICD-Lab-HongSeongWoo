#!/bin/bash

Count=100
Url="http://$(minikube ip)/api/version"

v1=0
v2=0
err=0

echo "[$Url] 로 총 $Count 회 요청을 전송합니다..."

for (( i=1; i<=Count; i++ )); do
    resp=$(curl -s --max-time 3 "$Url")
    if [[ "$resp" == *"v2"* ]]; then
        ((v2++))
    elif [[ "$resp" == *"v1"* ]]; then
        ((v1++))
    else
        ((err++))
    fi
done

v1Pct=$(( v1 * 100 / Count ))
v2Pct=$(( v2 * 100 / Count ))

echo "----------------------------------------"
printf "v1 (Stable) : %3d 회 (%s%%)\n" "$v1" "$v1Pct"
printf "v2 (Canary) : %3d 회 (%s%%)\n" "$v2" "$v2Pct"
printf "Error       : %3d 회\n" "$err"
echo "----------------------------------------"
