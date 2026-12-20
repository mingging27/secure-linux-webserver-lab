#!/bin/sh
# 구성 확인 스크립트: 외부망에 붙인 점검용 컨테이너(nicolaka/netshoot)에서
# 포트 스캔과 접속 시도를 해서 "80만 열리고 나머지는 막히는지" 확인한다.
# 점검용 컨테이너의 IP는 ADMIN_IPS 에 없으므로 '허용되지 않은 IP' 역할을 한다.
set -u
cd "$(dirname "$0")/.."

NET=secure-web_external
FW=172.20.0.2
WEB=172.21.0.10
probe() { docker run --rm --network "$NET" nicolaka/netshoot "$@"; }

echo "[1] 컨테이너 상태"
docker compose ps

echo; echo "[2] 방화벽 포트 스캔 (기대: 80/tcp open, 나머지 filtered)"
probe nmap -Pn -p 22,80,443,8080 "$FW"

echo; echo "[3] 허용되지 않은 IP의 관리자 SSH"
if probe nc -z -w 3 "$FW" 22 >/dev/null 2>&1; then
  echo "    연결됨 (확인 필요)"
else
  echo "    차단됨 (정상)"
fi

echo; echo "[4] 방화벽을 거친 웹 접속"
code=$(probe curl -s -o /dev/null -m 5 -w '%{http_code}' "http://$FW/")
echo "    HTTP $code"
probe curl -sI -m 5 "http://$FW/" | grep -i '^server' || true

echo; echo "[5] 웹 서버 직접 접근 (내부망이라 외부에서는 닿지 않아야 함)"
if probe curl -s -o /dev/null -m 3 "http://$WEB/" >/dev/null 2>&1; then
  echo "    접속됨 (확인 필요)"
else
  echo "    차단됨 (정상)"
fi

echo; echo "[6] 방화벽 기본 정책"
docker exec firewall iptables -S | grep '^-P'
