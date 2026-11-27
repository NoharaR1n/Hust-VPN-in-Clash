# easyconnect-socks

把 **Sangfor EasyConnect** 放在隔离的 Docker 容器里运行，并暴露为本地
SOCKS5 代理，供 Clash / Mihomo 使用。

这个仓库来自一个已经跑通的 HUST VPN + Clash 方案。核心思路不是把 VPN
装到宿主机，而是：

- 让 EasyConnect 的路由只存在于容器里；
- 容器暴露 `127.0.0.1:1081` 的 SOCKS5；
- Clash 只把校园网域名/CIDR 送进这个 SOCKS；
- 普通 SSH 和其他流量继续走 `DIRECT` 或原来的 Clash 策略。

> 这不是翻墙工具，也不是绕过访问控制的工具。请只访问你有权限访问的资源。

## 架构

```text
宿主机
  Clash / Mihomo
    |-- 校园网域名 / CIDR ----> EASYCONNECT ----> 127.0.0.1:1081
    |                                                   |
    |                                                   v
    |                                             Docker 容器
    |                                               Dante :1080
    |                                                   |
    |                                                   v
    |                                                tun0
    |                                                   |
    |                                                   v
    |                                             EasyConnect VPN
    |
    |-- 22 端口 ------------------------------------> DIRECT
    |-- 其他流量 -----------------------------------> 原有 Clash 策略
```

容器启动脚本还做了两件关键的事：

1. 把 VPN 服务器 IP 固定到 Docker 网关，避免 EasyConnect 把自己也路由进
   `tun0`，导致断线后无法重连；
2. 把 Dante 的出口从 `eth0/lo` 改成 `tun0`，否则 SOCKS 流量不会走 VPN。

## 快速开始

要求：

- Docker Desktop / Docker Engine，Linux 容器模式；
- Docker Compose v2；
- 容器内可用的 `/dev/net/tun`；
- `NET_ADMIN` capability；
- Windows 建议使用 Docker Desktop + WSL2。

```bash
git clone https://github.com/your-name/easyconnect-socks.git
cd easyconnect-socks
cp .env.example .env
```

编辑 `.env`：

```dotenv
VPN_HOST=vpn.hust.edu.cn
VPN_IP=202.114.0.250
VNC_PASSWORD=change-me
SOCKS_HOST_PORT=1081
```

启动：

```bash
docker compose up -d --build
docker compose logs -f easyconnect
```

打开 noVNC：

```text
http://127.0.0.1:8080/vnc.html
```

在浏览器里完成 EasyConnect 登录。登录状态保存在 `easyconnect-data` 卷中。
在登录完成、`tun0` 出现之前，容器 healthcheck 可能显示 `unhealthy`，这是正常的。

验证 SOCKS：

```bash
curl --socks5-hostname 127.0.0.1:1081 -I https://vpn.hust.edu.cn
```

## Clash 配置

Clash Verge Rev 的三个增强片段在 [clash/](clash/)：

- `proxies.yaml`：添加 `EASYCONNECT` SOCKS5；
- `groups.yaml`：添加 `🎓 Campus` 策略组；
- `rules.yaml`：只让校园网资源进入该代理。

规则顺序非常重要：

```text
VPN 服务器自身 -> DIRECT
22 端口        -> DIRECT
校园网 CIDR    -> 🎓 Campus
校园网域名     -> 🎓 Campus
```

如果把 VPN 服务器自身也走 `EASYCONNECT`，会形成回环。

详细说明见 [clash/README.md](clash/README.md)。

## 安全注意

- 所有端口默认只绑定 `127.0.0.1`，不要随便改成 `0.0.0.0`；
- 设置真实 VNC 密码；
- 不要提交 `.env`；
- 不要在 issue 里贴密码、token、私钥或订阅链接；
- 容器需要 `NET_ADMIN` 和 TUN，按特权基础设施对待；
- 只在授权范围内使用。

## 排障

```bash
docker compose ps
docker compose logs --tail=100 easyconnect
docker exec easyconnect-socks ip route get 202.114.0.250
docker exec easyconnect-socks ip -br addr show tun0
docker exec easyconnect-socks tail -n 100 /tmp/danted.log
```

更多见 [docs/troubleshooting.md](docs/troubleshooting.md)。

## 许可

MIT，见 [LICENSE](LICENSE)。
