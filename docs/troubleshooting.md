# 자주 막힌 곳

## 도커 설치

| 에러 | 원인과 해결 |
| :-- | :-- |
| `Temporary failure resolving` | 인터넷 안 됨. VirtualBox 어댑터 1을 NAT로 바꾸고 재부팅 |
| `Unable to locate package docker-ce` | 저장소 등록 줄이 잘못 들어감. `/etc/apt/sources.list.d/docker.list` 확인 후 다시 등록 (Ubuntu VM이면 ubuntu 저장소로) |
| `permission denied ... docker.sock` | docker 그룹 추가 후 다시 로그인하지 않음. 재로그인 또는 `newgrp docker` |
| `Could not get lock` | 다른 설치가 진행 중. 1~2분 뒤 다시 |

## 실행·시연

| 증상 | 해결 |
| :-- | :-- |
| `ADMIN_PASSWORD를 설정하세요` | `.env` 파일이 없거나 비어 있음 |
| `port is already allocated` (80) | VM에 다른 웹서버가 떠 있음. `sudo systemctl stop apache2 nginx` |
| firewall 컨테이너가 계속 Restarting | `docker logs firewall` 확인. 비밀번호가 8자 미만이거나 iptables 에러 |
| 브라우저 접속 안 됨 | VM IP와 호스트 전용 어댑터(어댑터 2)가 켜져 있는지 확인 |
| 관리자 SSH가 멈춤(timeout) | 접속한 PC의 IP가 `ADMIN_IPS`와 다름. `echo $SSH_CLIENT` 로 다시 확인 |
