# 🚀 ECS 一键部署指南

## 第一步: 上传部署脚本到服务器

### 方法A: 使用 SCP (推荐)

在你的**本地 PowerShell** 中运行:

```powershell
# 进入项目目录
cd C:\project2025\医生沟通话术项目

# 上传部署脚本到服务器
scp deploy-full-app.sh root@47.99.63.44:/opt/medical-record-ai/
```

输入密码后,脚本会上传到服务器。

---

### 方法B: 复制粘贴 (备选)

1. **在本地**打开文件: `deploy-full-app.sh`
2. 复制所有内容 (Ctrl+A, Ctrl+C)
3. **SSH 登录到服务器**:
   ```powershell
   ssh root@47.99.63.44
   ```
4. **在服务器上创建文件**:
   ```bash
   cd /opt/medical-record-ai
   nano deploy-full-app.sh
   ```
5. 粘贴内容 (右键粘贴)
6. 保存: `Ctrl+X`, 然后 `Y`, 然后回车

---

## 第二步: 运行部署脚本

在 SSH 连接的服务器上:

```bash
# 1. 给脚本添加执行权限
chmod +x deploy-full-app.sh

# 2. 运行部署脚本
bash deploy-full-app.sh
```

---

## 第三步: 启动服务

部署完成后,运行启动脚本:

```bash
./start.sh
```

---

## 第四步: 在浏览器访问

打开浏览器访问:

```
http://47.99.63.44:8080
```

你会看到一个漂亮的 Web 界面,可以输入诊断、用药和检验结果,然后点击"开始AI分析"按钮。

---

## 服务说明

部署完成后你会有三个服务:

1. **Web 前端** (端口 8080)
   - 位置: `/opt/medical-record-ai/web/index.html`
   - 访问: `http://47.99.63.44:8080`

2. **API 后端** (端口 3001)
   - 位置: `/opt/medical-record-ai/api/server.js`
   - 访问: `http://localhost:3001/api/health`

3. **Nginx 反向代理** (端口 8080)
   - 配置: `/opt/medical-record-ai/nginx.conf`
   - 代理 `/api/` 请求到 3001 端口

---

## 常用命令

### 查看 API 日志

```bash
cd /opt/medical-record-ai
tail -f logs/api.log
```

### 重启服务

```bash
./stop.sh
./start.sh
```

### 测试 API

```bash
curl http://localhost:3001/api/health
```

---

## 故障排查

### 问题1: 无法访问 8080 端口

检查安全组是否开放 8080 端口:
- 登录阿里云控制台
- 进入 ECS 实例详情
- 点击"安全组"
- 添加入方向规则: 端口 8080, 授权对象 0.0.0.0/0

### 问题2: API 服务未启动

检查日志:
```bash
cat logs/api.log
```

手动启动:
```bash
node api/server.js
```

### 问题3: Nginx 错误

检查 Nginx 状态:
```bash
systemctl status nginx
```

查看 Nginx 错误日志:
```bash
tail /var/log/nginx/error.log
```

---

**准备好了吗?** 让我们开始部署! 🚀
