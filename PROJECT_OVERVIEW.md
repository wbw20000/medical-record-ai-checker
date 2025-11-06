# 项目概览 - 住院资料AI体检系统

## 项目定位

为出院前后不放心的患者家属提供医疗文书智能分析服务,帮助他们确认"是不是已经做到这家医院能做到的最好了"。

## 核心价值主张

用户上传出院记录、检查结论和用药清单后,AI自动完成:

1. **安全性检查**: 诊断与用药冲突、药物相互作用等高危情况识别
2. **完整性检查**: 发现可能遗漏的会诊和检查项目
3. **沟通话术**: 生成礼貌专业的医生沟通模板

## 已完成的核心模块

### ✅ 1. Monorepo 基础架构 (Turbo)

```
medical-record-ai/
├── apps/
│   ├── web/          # Next.js 14 前端 (待开发)
│   └── api/          # NestJS 10 后端 (待开发)
├── packages/
│   ├── prisma/       # ✅ 数据模型层
│   ├── rules/        # ✅ 规则引擎
│   └── llm/          # ✅ LLM 服务
├── configs/          # ✅ YAML 规则配置
├── k8s/              # ✅ K8s 部署配置
└── docs/             # ✅ 项目文档
```

### ✅ 2. 数据模型 (@medical-record-ai/prisma)

**核心数据表**:

- `User`: 用户管理
- `Session`: 会话管理(支持匿名,使用 hashed deviceId)
- `PatientProfile`: 患者档案
- `UploadedAsset`: 文件上传记录(关联 OSS storageKey)
- `NormalizedRecord`: OCR 后的结构化数据
- `RuleHit`: 规则命中记录(CRITICAL/WARNING/INFO)
- `LLMGeneration`: LLM 生成内容(含 token 统计)
- `AnalysisResult`: 最终分析报告
- `ShareCard`: 分享卡片(脱敏)
- `Feedback`: 用户/医生反馈

**技术特点**:
- Prisma ORM
- SQLite(开发) / PostgreSQL(生产)
- 完整的关系模型
- 支持多租户

### ✅ 3. 规则引擎 (@medical-record-ai/rules)

**R1 - 诊断用药冲突**:
- 检查诊断禁忌用药
- 验证用药适应症

**R2 - 药物相互作用**:
- 检测多药联用风险

**R3 - 实验室指标异常**:
- 正常范围判断
- 危急值标记

**R4 - 必要会诊缺失**:
- 根据诊断匹配应有会诊

**R5 - 必要检查缺失**:
- 检查清单完整性验证

**规则配置(YAML)**:
- `diagnosis_terms.yml`: 50+ 常见诊断
- `drug_classes.yml`: 30+ 常用药物
- `lab_threshold.yml`: 20+ 实验室指标
- `checklist.yml`: 20+ 必要检查项目

**技术特点**:
- YAML 配置,易于维护
- Zod Schema 验证
- 热加载(开发模式)
- 版本控制

### ✅ 4. LLM 服务 (@medical-record-ai/llm)

**集成模型**: 通义千问 Qwen-Plus

**核心能力**:
- 1M tokens 上下文(适合多页病历)
- 规则+LLM 混合模式
- 提示词模板管理
- Token 使用统计

**提示词模板**:
- 诊断用药冲突分析
- 遗漏检查分析
- 医生沟通话术生成
- 完整病历分析(JSON 输出)
- 风险通俗解释

**技术特点**:
- DashScope API
- 错误处理与重试
- 响应时间统计
- 支持本地模型扩展

### ✅ 5. 阿里云部署配置

**基础设施**:
- ACK 托管 K8s 集群
- RDS PostgreSQL
- OSS 对象存储
- SLB + Nginx Ingress
- KMS 密钥管理
- SLS 日志服务

**容器化**:
- Dockerfile (Web + API)
- K8s Deployment
- ConfigMap + Secret
- Ingress + TLS

**安全合规**:
- 字段级加密(KMS)
- 审计日志(SLS)
- 等保三级支持
- Rate limiting

## 待开发模块

### 🔲 1. Next.js Web 应用 (apps/web)

**功能需求**:
- H5 响应式界面
- 文件上传组件(拖拽/粘贴/拍照)
- 文本录入表单
- 分析结果卡片展示
- 分享功能
- 用户反馈表单

**技术栈**:
- Next.js 14 App Router
- Server Actions(上传令牌生成)
- Tailwind CSS
- Shadcn/ui 组件
- SWR(数据获取)

### 🔲 2. NestJS API 应用 (apps/api)

**核心模块**:

**IngestionModule**:
- 文件上传 endpoint
- OSS 预签名 URL 生成
- 文本录入接口

**PreprocessingModule**:
- OCR Worker(PaddleOCR 容器)
- 文本清洗
- 脱敏处理

**NormalizationModule**:
- 正则提取(诊断/用药/检验)
- YAML 规则匹配
- 结构化数据生成

**RulesModule**:
- 规则引擎调用
- RuleHit 生成

**LLMModule**:
- Qwen-Plus 调用
- 提示词管理
- 模式切换(仅规则/规则+LLM)

**ReportModule**:
- AnalysisResult 组装
- JSON 报告生成

**ShareModule**:
- 分享卡生成(@vercel/og)
- 脱敏处理

**FeedbackModule**:
- 反馈收集
- 医生审核接口

### 🔲 3. OCR 服务

**技术选型**: PaddleOCR

**部署方式**:
- 独立容器/微服务
- gRPC 接口

**功能**:
- 图片文字识别
- 表格识别
- 版面分析

### 🔲 4. 测试套件

**单元测试**:
- 规则引擎(R1-R5)
- YAML 解析器
- Prisma 数据验证
- LLM 提示词

**集成测试**:
- Server Action → Nest API → Prisma
- OCR → Normalization → Rules
- 端到端 JSON 验证

**E2E 测试**:
- Playwright
- 用户流程: 上传→分析→分享

**性能测试**:
- 大文件处理
- LLM 超时测试
- 并发负载

### 🔲 5. CI/CD Pipeline

**GitHub Actions**:
- Lint + Type Check
- 单元测试
- 构建 Docker 镜像
- 推送到 ACR
- 部署到 ACK(灰度)

**灰度发布**:
- Canary Deployment
- 蓝绿部署

### 🔲 6. 监控与告警

**指标监控** (ARMS):
- API 响应时间(P50/P95/P99)
- 错误率
- QPS
- LLM Token 消耗

**日志** (SLS):
- 应用日志
- 访问日志
- 错误日志

**告警**:
- 错误率 > 5%
- 响应时间 > 3s
- Pod 重启

### 🔲 7. 管理后台

**功能**:
- 规则配置管理
- 反馈查看
- 用户数据统计
- 医生审核界面

## 数据流设计

```
用户上传文档
    ↓
Next Server Action 生成上传令牌
    ↓
前端直传 OSS
    ↓
触发 Nest API webhook
    ↓
OCR Worker 处理
    ↓
NormalizationService 结构化
    ↓
RuleEngine 执行 R1-R5
    ↓
(可选) LLM 增强分析
    ↓
ReportComposer 组装报告
    ↓
Prisma 持久化
    ↓
Next 通过 SWR 获取结果
    ↓
渲染分析卡片
```

## 技术亮点

1. **Turbo Monorepo**: 共享代码,统一构建
2. **规则+LLM 混合**: 可靠性与智能性兼顾
3. **YAML 规则配置**: 医生可直接维护
4. **大上下文 LLM**: 一次处理完整病历
5. **阿里云原生**: OSS + ACK + Qwen 无缝集成
6. **类型安全**: TypeScript + Prisma + Zod
7. **容器化部署**: Docker + K8s
8. **安全合规**: KMS 加密 + SLS 审计

## 成本估算 (月度)

**阿里云资源** (华东1 - 杭州):

- ACK 集群: ¥500 (2节点,4C8G)
- RDS PostgreSQL: ¥300 (2C4G,100GB)
- OSS: ¥50 (100GB 标准存储)
- SLB: ¥50
- Qwen-Plus API: ¥500 (按量,1000次调用/天)
- 流量费: ¥100

**总计**: ~¥1,500/月 (MVP 阶段)

## 下一步行动

1. **立即开始**: 开发 Next.js 前端 MVP
2. **并行推进**: NestJS API 核心模块
3. **快速验证**: 部署到测试环境,跑通完整流程
4. **用户测试**: 收集 20-50 份样本,验证准确率
5. **迭代优化**: 根据反馈调整规则和提示词

## 项目文件结构总览

```
.
├── CLAUDE.md              # ✅ 开发指南
├── README.md              # ✅ 项目介绍
├── DEPLOYMENT.md          # ✅ 部署指南
├── PROJECT_OVERVIEW.md    # ✅ 本文档
├── package.json           # ✅ Monorepo 配置
├── turbo.json             # ✅ Turbo 配置
├── tsconfig.json          # ✅ TypeScript 配置
├── .gitignore             # ✅
│
├── apps/
│   ├── web/               # 🔲 Next.js 前端
│   │   ├── Dockerfile     # ✅
│   │   └── package.json   # 🔲
│   └── api/               # 🔲 NestJS 后端
│       ├── Dockerfile     # ✅
│       └── package.json   # ✅
│
├── packages/
│   ├── prisma/            # ✅ 数据模型
│   │   ├── prisma/
│   │   │   └── schema.prisma
│   │   ├── src/index.ts
│   │   └── package.json
│   ├── rules/             # ✅ 规则引擎
│   │   ├── src/
│   │   │   ├── schemas.ts
│   │   │   ├── loader.ts
│   │   │   └── engine.ts
│   │   └── package.json
│   └── llm/               # ✅ LLM 服务
│       ├── src/
│       │   ├── types.ts
│       │   ├── providers/qwen.ts
│       │   ├── prompts.ts
│       │   └── service.ts
│       └── package.json
│
├── configs/               # ✅ YAML 规则
│   ├── diagnosis_terms.yml
│   ├── drug_classes.yml
│   ├── lab_threshold.yml
│   └── checklist.yml
│
└── k8s/                   # ✅ K8s 配置
    ├── namespace.yaml
    ├── configmap.yaml
    ├── secrets.example.yaml
    ├── deployment-web.yaml
    ├── deployment-api.yaml
    └── ingress.yaml
```

## 贡献者

- 初始开发: [Your Name]
- 架构设计: Claude Code
- 规则维护: 医疗专家团队(待定)

## 许可证

MIT License

---

**文档版本**: v1.0.0
**最后更新**: 2024-01-XX
**状态**: 核心架构已完成,应用层开发中
