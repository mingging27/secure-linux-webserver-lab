# 실행 가이드 (VirtualBox VM + Docker)

시연 때 팀원들이 같은 환경을 만들 수 있게 정리한 순서예요. `계정이름`, `192.168.56.x`는 각자 VM 값으로 바꿔요.

## 1. VM 접속

1. VM에서 `ip -br a` 로 호스트 전용 어댑터 주소(192.168.56.x)를 확인해요.
2. 내 PC 터미널(Windows는 PowerShell)에서 `ssh 계정이름@192.168.56.x` 로 접속해요.

## 2. 도커 설치 (Debian bookworm 기준)

```bash
ping -c 2 google.com          # 인터넷 확인 (안 되면 어댑터 1이 NAT인지 확인)
sudo apt update
sudo apt install -y ca-certificates curl gnupg unzip
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian bookworm stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
sudo usermod -aG docker $USER
exit                          # 다시 로그인해야 docker 그룹이 적용돼요
docker --version
docker compose version
docker run --rm hello-world   # "Hello from Docker!" 가 나오면 성공
```

**Ubuntu VM이라면:** Debian 저장소로는 설치가 안 돼요. 실제로 이 문제를 겪고 Ubuntu 저장소로 바꿨어요.

```bash
sudo rm -f /etc/apt/sources.list.d/docker.list
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list
```

Ubuntu 24.04라면 `sudo apt update && sudo apt install -y docker.io docker-compose-v2 unzip` 한 줄로도 돼요.

## 3. 프로젝트 옮기기 (내 PC → VM)

```bash
cd ~/Downloads                         # Windows: cd ~\Downloads
scp secure-web.zip 계정이름@192.168.56.x:~
# 폴더째 보낼 때는 -r
scp -r secure-web 계정이름@192.168.56.x:~
```

처음에 VM 주소가 아닌 값(127.0.0.1 등)으로 보내서 실패했어요. VM에서 `echo $SSH_CLIENT`, PC에서 `ipconfig`로 실제 주소를 확인한 뒤 성공했어요.

## 4. 설정과 실행 (VM)

```bash
unzip secure-web.zip && cd secure-web
ls -A                      # .env.example README.md docker-compose.yml firewall scripts web
cp .env.example .env
nano .env                  # ADMIN_PASSWORD(8자 이상, $ 금지), ADMIN_IPS(관리자 PC IP)
echo $SSH_CLIENT           # 맨 앞 값이 지금 접속한 PC의 IP → ADMIN_IPS에 적어요
docker compose up -d --build
docker compose ps          # firewall: Up / web: Up (healthy)
docker logs firewall       # "-P INPUT DROP" 같은 줄이 보이면 기본 차단 적용
```

`docker logs firewall` 의 정상 출력 예시:

```
[firewall] external=eth0(172.20.0.2) internal=eth1(172.21.0.2) web=172.21.0.10
[firewall] 관리자 SSH 허용 IP: 192.168.56.1
[firewall] 적용된 규칙:
-P INPUT DROP
-P FORWARD DROP
-P OUTPUT DROP
...
```

설정을 바꾼 뒤에는 `docker compose up -d --force-recreate firewall`, 끝낼 때는 `docker compose down`.
