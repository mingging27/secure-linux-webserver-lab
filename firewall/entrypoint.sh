#!/bin/sh
# 방화벽 컨테이너 시작 스크립트
#  1) .env 값 확인  2) admin 계정 비밀번호 설정
#  3) iptables: 기본 DROP → 웹(80)만 내부 web 으로 전달, 관리자 IP만 SSH 허용
#  4) sshd 실행
set -eu

log() { echo "[firewall] $*"; }

# ---- 1. 설정값 확인 ----------------------------------------------------
: "${ADMIN_PASSWORD:?ADMIN_PASSWORD를 설정하세요}"
: "${ADMIN_IPS:?ADMIN_IPS를 설정하세요}"
: "${WEB_IP:=172.21.0.10}"
if [ "${#ADMIN_PASSWORD}" -lt 8 ]; then
  log "ADMIN_PASSWORD는 8자 이상이어야 해요"; exit 1
fi

# ---- 2. 관리자 계정 ----------------------------------------------------
echo "admin:${ADMIN_PASSWORD}" | chpasswd
[ -f /etc/ssh/ssh_host_ed25519_key ] || ssh-keygen -A >/dev/null

# ---- 3. 인터페이스 찾기 -------------------------------------------------
EXT_IF=$(ip route show default | awk '{print $5; exit}')         # 기본 경로 = 외부망
INT_IF=$(ip route get "$WEB_IP" | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
EXT_IP=$(ip -4 -o addr show dev "$EXT_IF" | awk '{split($4,a,"/"); print a[1]}')
INT_IP=$(ip -4 -o addr show dev "$INT_IF" | awk '{split($4,a,"/"); print a[1]}')
log "external=${EXT_IF}(${EXT_IP}) internal=${INT_IF}(${INT_IP}) web=${WEB_IP}"

# ---- 4. iptables 규칙 --------------------------------------------------
iptables -F; iptables -X; iptables -t nat -F; iptables -t nat -X

# 기본 정책: 모두 차단 (최소 권한)
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT DROP

# 루프백과 이미 맺어진 연결의 응답 패킷은 허용
iptables -A INPUT  -i lo -j ACCEPT
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A INPUT   -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A OUTPUT  -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# 웹 서비스: 외부에서 들어온 TCP 80 만 내부 web 컨테이너로 전달 (DNAT)
iptables -t nat -A PREROUTING -i "$EXT_IF" -p tcp --dport 80 -j DNAT --to-destination "${WEB_IP}:80"
iptables -A FORWARD -i "$EXT_IF" -o "$INT_IF" -p tcp -d "$WEB_IP" --dport 80 \
         -m conntrack --ctstate NEW -j ACCEPT
# web 의 응답이 방화벽을 거쳐 돌아오도록 내부망 쪽에서 출발지를 방화벽 주소로 바꾼다
iptables -t nat -A POSTROUTING -o "$INT_IF" -p tcp -d "$WEB_IP" --dport 80 -j MASQUERADE

# 관리자 SSH: .env 의 ADMIN_IPS 에서 오는 접속만 예외로 허용
log "관리자 SSH 허용 IP: ${ADMIN_IPS}"
for ip in $(echo "$ADMIN_IPS" | tr ',' ' '); do
  iptables -A INPUT -i "$EXT_IF" -p tcp -s "$ip" --dport 22 \
           -m conntrack --ctstate NEW -j ACCEPT
done

log "적용된 규칙:"
iptables -S
iptables -t nat -S | grep -E 'DNAT|MASQUERADE'

# ---- 5. sshd ------------------------------------------------------------
exec /usr/sbin/sshd -D -e
