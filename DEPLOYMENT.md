# 阿里云部署指南

本文档介绍如何将医疗记录AI体检系统部署到阿里云ACK(容器服务 Kubernetes)。

## 前置要求

### 阿里云资源

1. **ACK 托管集群**
   - 2-3 个工作节点 (推荐 4C/8G)
   - VPC 网络
   - SLB (负载均衡)
   - Nginx Ingress Controller

2. **RDS PostgreSQL**
   - 规格: 2核4G 起步
   - 开启 SSL 连接
   - 白名单配置(允许 ACK 访问)

3. **OSS 对象存储**
   - Bucket: medical-records-prod
   - 访问权限: 私有
   - 跨域配置(CORS)

4. **容器镜像服务 ACR**
   - 命名空间: your-namespace
   - 仓库: medical-web, medical-api

5. **可选服务**
   - KMS (密钥管理)
   - SLS (日志服务)
   - ARMS (应用监控)

### 本地工具

- kubectl
- docker
- 阿里云 CLI (可选)

## 部署步骤

### 1. 创建命名空间

```bash
kubectl apply -f k8s/namespace.yaml
```

### 2. 配置 Secrets

**方法 A: 使用 kubectl 创建**

```bash
kubectl create secret generic medical-secrets \
  --from-literal=database-url='postgresql://user:password@rds-xxx.cn-hangzhou.rds.aliyuncs.com:5432/medical_db' \
  --from-literal=qwen-api-key='sk-xxxxxxxxxxxxxxxx' \
  --from-literal=oss-access-key='LTAI5txxxxxxxxxx' \
  --from-literal=oss-secret-key='xxxxxxxxxxxxxxxx' \
  --from-literal=kms-key-id='xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' \
  --namespace=medical-record-ai
```

**方法 B: 使用 ACK 控制台**

1. 登录阿里云容器服务控制台
2. 选择集群 → 配置管理 → 保密字典
3. 创建保密字典,输入上述键值对

### 3. 配置 ConfigMap

```bash
# 编辑 k8s/configmap.yaml,修改实际值
kubectl apply -f k8s/configmap.yaml
```

### 4. 构建并推送 Docker 镜像

**API 镜像:**

```bash
cd apps/api
docker build -t registry.cn-hangzhou.aliyuncs.com/your-namespace/medical-api:v1.0.0 .
docker push registry.cn-hangzhou.aliyuncs.com/your-namespace/medical-api:v1.0.0
```

**Web 镜像:**

```bash
cd apps/web
docker build -t registry.cn-hangzhou.aliyuncs.com/your-namespace/medical-web:v1.0.0 .
docker push registry.cn-hangzhou.aliyuncs.com/your-namespace/medical-web:v1.0.0
```

### 5. 部署应用

```bash
# 部署 API
kubectl apply -f k8s/deployment-api.yaml

# 部署 Web
kubectl apply -f k8s/deployment-web.yaml

# 配置 Ingress
kubectl apply -f k8s/ingress.yaml
```

### 6. 验证部署

```bash
# 检查 Pod 状态
kubectl get pods -n medical-record-ai

# 检查 Service
kubectl get svc -n medical-record-ai

# 检查 Ingress
kubectl get ingress -n medical-record-ai

# 查看日志
kubectl logs -f deployment/medical-api -n medical-record-ai
kubectl logs -f deployment/medical-web -n medical-record-ai
```

### 7. 数据库迁移

```bash
# 进入 API Pod
kubectl exec -it deployment/medical-api -n medical-record-ai -- sh

# 运行 Prisma 迁移
npx prisma migrate deploy
```

## OSS 配置

### 创建 Bucket

```bash
# 使用阿里云 CLI
aliyun oss mb oss://medical-records-prod --region cn-hangzhou
```

### 配置 CORS

在 OSS 控制台 → Bucket → 权限管理 → 跨域设置:

```json
{
  "AllowedOrigins": ["https://medical-ai.example.com"],
  "AllowedMethods": ["GET", "POST", "PUT"],
  "AllowedHeaders": ["*"],
  "ExposeHeaders": ["ETag"],
  "MaxAgeSeconds": 3600
}
```

### 配置生命周期规则

自动删除 30 天前的临时文件:

- 前缀: temp/
- 操作: 删除
- 天数: 30

## SSL/TLS 证书

### 使用 cert-manager (推荐)

```bash
# 安装 cert-manager
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml

# 创建 ClusterIssuer
kubectl apply -f - <<EOF
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
EOF
```

### 手动上传证书

```bash
kubectl create secret tls medical-tls-cert \
  --cert=path/to/cert.pem \
  --key=path/to/key.pem \
  --namespace=medical-record-ai
```

## 监控与日志

### 配置 SLS 日志采集

1. 在 ACK 集群中启用日志服务组件
2. 创建 Logstore: medical-app-logs
3. 配置采集规则:

```yaml
apiVersion: log.alibabacloud.com/v1alpha1
kind: AliyunLogConfig
metadata:
  name: medical-logs
  namespace: medical-record-ai
spec:
  project: your-sls-project
  logstore: medical-app-logs
  logtailConfig:
    inputType: plugin
    configName: medical-container-logs
    inputDetail:
      plugin:
        type: service_docker_stdout
        detail:
          IncludeLabel:
            app: medical-api
          ExcludeLabel: {}
```

### 配置告警规则

在 SLS 控制台设置告警:

- **API 错误率**: 5xx 错误 > 5% / 5分钟
- **响应时间**: P95 > 3s / 5分钟
- **Pod 重启**: 任何 Pod 重启次数 > 3 / 10分钟

## 性能优化

### HPA (水平自动扩缩容)

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: medical-api-hpa
  namespace: medical-record-ai
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: medical-api
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80
```

### 数据库连接池

在 Prisma 配置中设置合理的连接池:

```env
DATABASE_URL="postgresql://user:password@host:5432/db?schema=public&connection_limit=10&pool_timeout=10"
```

## 安全加固

### 1. 网络策略

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: medical-api-netpol
  namespace: medical-record-ai
spec:
  podSelector:
    matchLabels:
      app: medical-api
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: medical-web
    ports:
    - protocol: TCP
      port: 3001
```

### 2. Pod Security Policy

启用 Pod 安全策略,禁止特权容器。

### 3. 启用 KMS 加密

```typescript
// 使用阿里云 KMS 加密敏感字段
import { KMS } from '@alicloud/kms20160120';

const client = new KMS({
  accessKeyId: process.env.OSS_ACCESS_KEY,
  accessKeySecret: process.env.OSS_SECRET_KEY,
  endpoint: 'kms.cn-hangzhou.aliyuncs.com',
});

async function encryptSensitiveData(plaintext: string): Promise<string> {
  const response = await client.encrypt({
    keyId: process.env.KMS_KEY_ID,
    plaintext: Buffer.from(plaintext).toString('base64'),
  });
  return response.body.ciphertextBlob;
}
```

## 灾难恢复

### 数据库备份

- 启用 RDS 自动备份(每日)
- 保留 7 天备份
- 定期测试恢复流程

### OSS 备份

- 启用版本控制
- 配置跨区域复制(可选)

### 应用备份

```bash
# 导出 K8s 配置
kubectl get all -n medical-record-ai -o yaml > backup.yaml
```

## 成本优化

1. **使用 Spot 实例**: 非关键工作负载可使用抢占式实例
2. **OSS 存储分层**:
   - 热数据: 标准存储
   - 冷数据: 低频访问存储
3. **CDN 加速**: 静态资源使用阿里云 CDN
4. **合理配置资源限制**: 避免过度分配

## 故障排查

### 常见问题

**1. Pod 启动失败**

```bash
kubectl describe pod <pod-name> -n medical-record-ai
kubectl logs <pod-name> -n medical-record-ai
```

**2. 数据库连接失败**

- 检查 RDS 白名单
- 验证连接字符串
- 测试网络连通性

**3. OSS 访问错误**

- 检查 AccessKey 权限
- 验证 Bucket 策略
- 检查网络策略

## 联系支持

- 技术支持: tech-support@example.com
- 阿里云工单系统
- 紧急热线: xxx-xxxx-xxxx

---

**更新日期**: 2024-01-XX
**版本**: v1.0.0
