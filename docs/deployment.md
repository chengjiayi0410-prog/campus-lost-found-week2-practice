# Week 9 云服务器部署

当前部署路线使用一台 Ubuntu 云服务器、Docker Compose 和 Nginx。没有域名时先通过公网 IP 的 HTTP 地址访问；以后购买域名并完成备案后，再增加 HTTPS。

## 推荐服务器配置

```text
系统：Ubuntu 24.04 LTS（没有时选择 22.04 LTS）
CPU：2 核
内存：2 GB 或 4 GB
系统盘：至少 40 GB SSD
网络：独立公网 IPv4
带宽：至少 3 Mbps
```

如果在腾讯云、阿里云或华为云购买，应用防火墙至少需要开放：

```text
22/tcp   SSH
80/tcp   HTTP
443/tcp  HTTPS
```

22 端口应尽量限制为自己的公网 IP。使用大陆地域时，后续给服务器绑定域名并公开提供网站服务通常需要 ICP 备案；当前只使用公网 IP 做 Demo，可以稍后再处理。

## 1. 准备服务器

登录服务器后上传或克隆仓库：

```bash
git clone https://github.com/chengjiayi0410-prog/campus-lost-found-week2-practice.git
cd campus-lost-found-week2-practice
```

安装 Docker Engine 和 Compose 插件：

```bash
chmod +x scripts/*.sh
./scripts/prepare-server.sh
```

如果脚本把你的用户加入了 `docker` 组，先退出 SSH 会话并重新登录。

### 大陆服务器访问 Docker Hub 超时

腾讯云大陆实例访问 Docker Hub 可能超时。确认腾讯云内部镜像站可用后，可以配置：

```bash
curl -I --max-time 10 https://mirror.ccs.tencentyun.com/v2/

echo '{"registry-mirrors":["https://mirror.ccs.tencentyun.com"]}' \
  | sudo tee /etc/docker/daemon.json

sudo systemctl daemon-reload
sudo systemctl restart docker
sudo docker pull nginx:alpine
```

其他云厂商或网络环境应使用对应服务商提供的镜像加速地址，不要使用来源不明的镜像站。

## 2. 生成生产环境变量

将 `http://203.0.113.10` 替换成服务器真实公网 IP：

```bash
./scripts/create-production-env.sh http://203.0.113.10 80
```

脚本会随机生成 MySQL 密码和 JWT 密钥，并把权限设置为 `600`。检查配置时不要把 `.env.production` 的内容发到公开渠道：

```bash
ls -l .env.production
```

## 3. 构建并启动

```bash
./scripts/deploy.sh
```

脚本会：

1. 校验 Compose 配置。
2. 构建前后端镜像。
3. 启动 MySQL、后端、前端和入口 Nginx。
4. 等待健康检查通过。
5. 显示四个容器的状态。

手动查看状态和日志：

```bash
docker compose --env-file .env.production ps
docker compose --env-file .env.production logs -f
```

## 4. 验收

在浏览器访问：

```text
http://服务器公网IP/
http://服务器公网IP/health
http://服务器公网IP/api/health
http://服务器公网IP/api/health/db
```

四个地址应分别返回首页、`ok`、API 状态和数据库连接状态。

演示账号来自初始化 SQL：

```text
普通用户：student1 / TestPass123!
管理员：admin / AdminPass123!
```

正式开放演示前，应确认这些账号只用于演示，且管理员操作不会破坏需要保留的数据。

## 更新版本

```bash
git pull
./scripts/deploy.sh
```

Compose 会复用 `mysql_data` 和 `uploads_data` 卷。正常更新不会删除数据库或上传文件。

## 停止服务

停止容器但保留数据：

```bash
docker compose --env-file .env.production down
```

不要在生产环境随意运行 `down -v`，该命令会删除数据库和上传图片卷。

## 部署故障排查

查看全部容器：

```bash
docker compose --env-file .env.production ps
```

查看最近日志：

```bash
docker compose --env-file .env.production logs --tail=200
```

如果本机 `curl http://127.0.0.1/health` 正常、浏览器却打不开，优先检查云平台防火墙是否开放 `80`，以及服务器内部防火墙是否拦截了该端口。
