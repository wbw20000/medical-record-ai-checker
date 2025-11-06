# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概述

我们先做一个“住院资料AI体检”的网页MVP，面向出院前后不放心的家属。用户上传/粘贴出院记录、检查结论和用药清单，AI自动做三件事：
1）查诊断和用药有没有明显对冲/方向反了的高危情况；
2）查常见应会诊/应评估但文书里没写的项目，生成“可以跟医生再聊一下的清单”；
3）生成一段能说人话的医生沟通模版。
这样用户能确定“我是不是已经做到这家医院能做到的最好了”，这是用户愿意为之付费、也愿意转发给病友的核心价值。

## 项目架构

### Monorepo 结构

```
medical-record-ai/
├── apps/
│   ├── web/          # Next.js 14 前端(H5)
│   └── api/          # NestJS 10 后端 API
├── packages/
│   ├── prisma/       # 数据模型(User, Session, AnalysisResult等)
│   ├── rules/        # 规则引擎(R1-R5,YAML配置)
│   └── llm/          # LLM服务(Qwen-Plus集成)
└── configs/          # YAML规则配置
    ├── diagnosis_terms.yml
    ├── drug_classes.yml
    ├── lab_threshold.yml
    └── checklist.yml
```

### 技术栈

- **Monorepo**: Turbo
- **前端**: Next.js 14 (App Router + Server Actions) + Tailwind CSS
- **后端**: NestJS 10 + Prisma
- **数据库**: SQLite(开发) / PostgreSQL(生产)
- **大模型**: 通义千问 Qwen-Plus (1M tokens上下文)
- **对象存储**: 阿里云 OSS
- **密钥管理**: 阿里云 KMS
- **部署**: 阿里云 ACK (Kubernetes)

### 核心规则引擎

**R1**: 诊断-用药冲突检查(contraindications)
**R2**: 药物相互作用检查(drug interactions)
**R3**: 实验室指标异常检查(lab thresholds)
**R4**: 必要会诊缺失检查(required consultations)
**R5**: 必要检查/评估缺失检查(checklist items)

规则以YAML格式配置,支持热加载(开发模式),Zod schema验证确保数据正确性。

### 数据模型核心表

- `Session`: 支持匿名会话(hashed deviceId)
- `UploadedAsset`: 文件上传记录,storageKey关联OSS
- `NormalizedRecord`: OCR后的结构化医疗数据
- `RuleHit`: 规则命中记录,关联severity(CRITICAL/WARNING/INFO)
- `AnalysisResult`: 最终分析报告,包含riskLevel和reportData(JSON)
- `LLMGeneration`: LLM生成内容,含tokenUsage统计

## 开发命令

```bash
# 安装依赖
npm install

# 初始化数据库
npm run db:push

# 开发模式(所有服务)
npm run dev

# 构建
npm run build

# 测试
npm run test

# 类型检查
npm run type-check

# 格式化代码
npm run format

# Prisma 工具
npm run db:generate    # 生成 Prisma Client
npm run db:studio      # 打开数据库管理界面
```

## 阿里云部署架构

### 基础设施

- **计算**: ACK托管K8s集群 (2-3个工作节点,4C/8G起步)
- **网络**: VPC + SLB (Nginx Ingress)
- **存储**:
  - OSS: 存放上传文件、脱敏报告、分享卡图片
  - RDS PostgreSQL: 生产数据库
- **安全**:
  - KMS: 字段级加密(敏感数据)
  - SLS: 审计日志与监控
  - 等保三级能力支持

### 部署流程

1. **容器化**:
   - apps/web → Docker镜像 → ACR (阿里云容器镜像服务)
   - apps/api → Docker镜像 → ACR

2. **K8s部署**:
   - Deployment: web-frontend (3副本)
   - Deployment: api-backend (2副本)
   - Service: ClusterIP
   - Ingress: HTTPS + 域名路由

3. **环境变量注入**:
   - ConfigMap: 非敏感配置
   - Secret: API密钥(Qwen, OSS, KMS)

### OSS集成

```typescript
// 使用 @alicloud/oss-client
import OSS from 'ali-oss';

const client = new OSS({
  region: process.env.OSS_REGION,
  accessKeyId: process.env.OSS_ACCESS_KEY,
  accessKeySecret: process.env.OSS_SECRET_KEY,
  bucket: process.env.OSS_BUCKET,
});
```

### Qwen-Plus API集成

- 已在 `packages/llm` 实现
- 使用 DashScope API endpoint
- 支持 1M tokens 上下文(适合多页病历分析)
- 自动token计费统计

## 数据安全

- 上传文件经过脱敏处理
- 敏感字段使用KMS加密
- 审计日志记录所有操作
- 分享卡生成时移除个人信息
- 支持数据导出与删除(合规要求)

## 注意事项

- 本项目涉及医疗场景,所有话术需专业审核
- 遵循医疗数据隐私保护规范
- LLM生成内容仅供参考,不构成医疗建议
- 规则配置更新需经过验证流程
- 生产环境必须启用HTTPS和数据加密

## 注意事项

- 本项目涉及医疗沟通场景,所有话术内容需要经过专业审核
- 确保用户隐私和数据安全
- 遵循医疗行业相关规范
