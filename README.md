<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:0B3D2E,100:1E6F5C&height=190&section=header&text=Secure%20Linux%20Web%20Server&fontSize=46&fontColor=ffffff&desc=%EB%B0%A9%ED%99%94%EB%B2%BD%C2%B7%EC%9B%B9%EC%84%9C%EB%B2%84%20%EC%BB%A8%ED%85%8C%EC%9D%B4%EB%84%88%20%EB%B6%84%EB%A6%AC%2C%20%EA%B8%B0%EB%B3%B8%20%EC%B0%A8%EB%8B%A8%20%2B%20%EC%B5%9C%EC%86%8C%20%ED%97%88%EC%9A%A9&descSize=17&descAlignY=72" width="100%"/>

**네트워크보안 (2026-2) 팀 프로젝트: Docker로 방화벽과 웹 서버를 분리한 안전한 Linux 웹서버 구성**

<br/>

<img src="https://img.shields.io/badge/Docker%20Compose-2496ED?style=flat-square&logo=docker&logoColor=white"/>
<img src="https://img.shields.io/badge/iptables-555555?style=flat-square"/>
<img src="https://img.shields.io/badge/Nginx-009639?style=flat-square&logo=nginx&logoColor=white"/>
<img src="https://img.shields.io/badge/OpenSSH-1F2937?style=flat-square"/>
<img src="https://img.shields.io/badge/Debian-A81D33?style=flat-square&logo=debian&logoColor=white"/>
<img src="https://img.shields.io/badge/nmap-4682B4?style=flat-square"/>

</div>

<br/>

## 📌 프로젝트 개요

| 항목 | 내용 |
| :-- | :-- |
| **과목** | 네트워크보안 (2026년 2학기), 2조 팀 프로젝트 (5명) |
| **기간** | 2026.12 (발표자료 제출 2026.12.06) |
| **주제** | 안전한 Linux 웹서버 구축 |
| **환경** | VirtualBox VM (호스트 전용 어댑터 192.168.56.0/24) 위의 Docker Compose |
| **핵심 원칙** | **기본은 모두 차단하고, 필요한 통신만 허용** |
| **내 역할** | 프로젝트 **발표** 담당. 환경 세팅부터 구성·오류 해결·검증까지는 팀원 모두가 한 컴퓨터에 모여 함께 진행 |

<br/>

## 🤝 진행 방식

- VM 환경 세팅(도커 설치, 네트워크 어댑터)부터 컨테이너 구성, 방화벽 규칙 적용, 시연 검증까지 **팀원 5명이 컴퓨터 한 대에 모여 함께** 진행했어요. 설치 저장소 오류, 파일 전송 주소 오류 같은 문제도 같이 원인을 찾아 해결했어요. ([문제 해결](docs/troubleshooting.md))
- 저는 **발표**를 맡아 구성 원리(컨테이너 분리, 기본 차단 정책, 관리자 접근 통제)와 검증 결과를 설명했어요.

<br/>

## 🗺️ 구성

```mermaid
flowchart LR
    C["💻 클라이언트<br/>브라우저"] -- "TCP 80" --> FW
    A["🧑‍💻 관리자 PC<br/>(ADMIN_IPS)"] -- "SSH 2222 → 22" --> FW
    X["🚫 허용되지 않은 IP"] -. "SSH ✕ DROP" .-> FW

    subgraph EXT["external 네트워크 172.20.0.0/24"]
        FW["🧱 firewall 컨테이너<br/>iptables 기본 DROP<br/>NET_ADMIN · ip_forward"]
    end
    subgraph INT["internal 네트워크 172.21.0.0/24 (외부 경로 없음)"]
        WEB["🌐 web 컨테이너 (nginx)<br/>172.21.0.10 · 포트 미공개"]
    end
    FW -- "DNAT :80" --> WEB
```

- **방화벽과 웹 서버를 별도 컨테이너로 분리**하고, 웹 서버는 `internal` 네트워크에만 연결해 외부에서 직접 접근할 수 없게 했어요.
- `firewall` 만 두 네트워크에 모두 연결되고, `NET_ADMIN` 권한과 IP 포워딩을 가져요. 외부로는 **TCP 80(웹)과 2222(관리자 SSH)만** 열려 있어요.

<br/>

## 🔐 적용한 보안 설정

| 영역 | 설정 | 이유 |
| :-- | :-- | :-- |
| **기본 정책** | `INPUT` · `FORWARD` · `OUTPUT` 모두 `DROP` | 허용하지 않은 통신은 원천 차단 (최소 권한) |
| **웹 트래픽** | 외부 TCP 80만 `DNAT`로 web 컨테이너에 전달 | 웹 서비스에 필요한 포트 하나만 노출. HTTPS(443) 등 나머지는 filtered |
| **관리자 접근** | `.env`의 `ADMIN_IPS`에서 오는 SSH만 예외 허용 | 관리 포트를 지정한 관리자 PC에서만 쓸 수 있게 |
| **SSH 강화** | `PermitRootLogin no`, `AllowUsers admin`, `MaxAuthTries 3`, `LoginGraceTime 20` | root 직접 로그인 금지, 계정 제한, 무차별 대입 시도 줄이기 |
| **비밀 분리** | 관리자 비밀번호·허용 IP를 `.env`로 분리, 저장소에는 `.env.example`만 | 비밀번호를 코드에 쓰지 않기. 8자 미만이면 방화벽이 시작되지 않음 |
| **웹 컨테이너** | 공개 이미지 `nginx:1.27-alpine`, 읽기 전용 파일 시스템, `no-new-privileges`, `server_tokens off` | 권한 상승 방지, 서버 버전 정보 숨기기 |
| **상태 감시** | 5초마다 healthcheck | 웹 서버가 정상인지 `docker compose ps`에서 바로 확인 |

<br/>

## 📁 구성 파일

```
secure-web/
├── docker-compose.yml        # 컨테이너 2개, 네트워크 2개
├── .env.example              # 관리자 비밀번호·허용 IP 예시 (.env로 복사해서 사용)
├── firewall/
│   ├── Dockerfile            # debian + iptables + openssh
│   ├── entrypoint.sh         # iptables 규칙 적용 후 sshd 실행
│   └── sshd_hardening.conf   # 관리자 SSH 설정
├── web/
│   ├── nginx.conf
│   └── html/index.html
├── scripts/verify.sh         # 포트 스캔·차단 확인
└── docs/                     # 실행 가이드, 문제 해결
```

<br/>

## ▶️ 실행 방법

```bash
cp .env.example .env          # ADMIN_PASSWORD(8자 이상), ADMIN_IPS(관리자 PC IP) 수정
docker compose up -d --build
docker compose ps             # firewall: Up / web: Up (healthy)
docker logs firewall          # 적용된 iptables 규칙 확인
./scripts/verify.sh           # 포트 스캔과 차단 확인
```

- 웹: 브라우저에서 `http://<VM IP>`
- 관리자: `ssh -p 2222 admin@<VM IP>` → `sudo iptables -L -n -v`

VM에 도커를 설치하는 과정부터는 [실행 가이드](docs/setup-guide.md), 막혔을 때는 [문제 해결](docs/troubleshooting.md)에 정리했어요.

<br/>

## ✅ 검증 결과

`scripts/verify.sh`는 외부 네트워크에 점검용 컨테이너(`nicolaka/netshoot`)를 붙여 확인해요. 이 컨테이너의 IP는 허용 목록에 없어서 '허용되지 않은 IP' 역할을 해요.

| # | 확인 항목 | 결과 |
| :--: | :-- | :-- |
| 1 | 컨테이너 상태 | `firewall` Up, `web` Up (healthy) |
| 2 | 방화벽 포트 스캔 (22, 80, 443, 8080) | **80/tcp open**, 나머지 **filtered** |
| 3 | 허용되지 않은 IP의 관리자 SSH | 차단됨 |
| 4 | 방화벽을 거친 웹 접속 | HTTP 200, `Server: nginx` (버전 숨김) |
| 5 | 웹 서버(172.21.0.10) 직접 접근 | 차단됨 (내부망) |
| 6 | 기본 정책 | `-P INPUT DROP` · `-P FORWARD DROP` · `-P OUTPUT DROP` |
| + | 허용 IP에서 admin SSH / root SSH | admin 로그인 성공 / root는 `Permission denied` |

<br/>

## 🧭 한계와 다음에 개선할 점

- **HTTPS 미적용:** 지금은 HTTP(80)만 받아요. 인증서를 붙여 443으로 옮기고 80은 리다이렉트만 하는 게 다음 단계예요.
- **비밀번호 인증:** 관리자 SSH가 비밀번호 방식이에요. 키 인증으로 바꾸고 `PasswordAuthentication no`로 닫으면 더 안전해요.
- **차단 기록 없음:** DROP된 패킷을 따로 기록하지 않아서, 누가 어디로 접근을 시도했는지 추적하기 어려워요. 차단 로그와 fail2ban 같은 자동 차단을 붙일 수 있어요.
- **단일 호스트:** 방화벽도 같은 VM의 컨테이너라, 호스트 자체가 침해되면 함께 뚫려요. 실제 서비스라면 호스트 방화벽과 네트워크 장비 단에서도 막아야 해요.
