# 项目文件结构

```
medical-record-ai/
│
├── 📄 项目文档
│   ├── README.md                   # 项目介绍
│   ├── CLAUDE.md                   # Claude Code 开发指南
│   ├── PROJECT_OVERVIEW.md         # 完整架构概览
│   ├── PROJECT_STATUS.md           # 当前状态报告
│   ├── GETTING_STARTED.md          # 快速开始指南
│   ├── DEPLOYMENT.md               # 阿里云部署指南
│   ├── STRUCTURE.md                # 本文件
│   └── .env.example                # 环境变量模板
│
├── 🔧 配置文件
│   ├── package.json                # Monorepo 根配置
│   ├── turbo.json                  # Turbo 构建配置
│   ├── tsconfig.json               # TypeScript 全局配置
│   └── .gitignore                  # Git 忽略规则
│
├── 📦 共享包 (packages/)
│   │
│   ├── prisma/                     # ✅ 数据模型层
│   │   ├── prisma/
│   │   │   └── schema.prisma       # Prisma Schema (10 张表)
│   │   ├── src/
│   │   │   └── index.ts            # Prisma Client 导出
│   │   ├── .env                    # 数据库连接
│   │   ├── .env.example
│   │   ├── package.json
│   │   └── tsconfig.json
│   │
│   ├── rules/                      # ✅ 规则引擎
│   │   ├── src/
│   │   │   ├── schemas.ts          # Zod Schema 定义
│   │   │   ├── loader.ts           # YAML 加载器
│   │   │   ├── engine.ts           # 规则引擎 (R1-R5)
│   │   │   └── index.ts            # 导出
│   │   ├── package.json
│   │   └── tsconfig.json
│   │
│   └── llm/                        # ✅ LLM 服务
│       ├── src/
│       │   ├── types.ts            # 类型定义
│       │   ├── providers/
│       │   │   └── qwen.ts         # Qwen-Plus 客户端
│       │   ├── prompts.ts          # 提示词模板
│       │   ├── service.ts          # LLM 服务
│       │   └── index.ts            # 导出
│       ├── package.json
│       └── tsconfig.json
│
├── 🚀 应用 (apps/)
│   │
│   ├── web/                        # 🔲 Next.js 前端 (待开发)
│   │   ├── app/                    # App Router
│   │   ├── components/             # React 组件
│   │   ├── lib/                    # 工具函数
│   │   ├── public/                 # 静态资源
│   │   ├── Dockerfile              # ✅ Docker 配置
│   │   ├── next.config.js
│   │   ├── tailwind.config.js
│   │   ├── package.json
│   │   └── tsconfig.json
│   │
│   └── api/                        # 🔲 NestJS 后端 (待开发)
│       ├── src/
│       │   ├── main.ts
│       │   ├── app.module.ts
│       │   └── modules/
│       │       ├── ingestion/      # 文件上传
│       │       ├── preprocessing/  # OCR & 清洗
│       │       ├── normalization/  # 结构化
│       │       ├── rules/          # 规则引擎
│       │       ├── llm/            # LLM 服务
│       │       ├── report/         # 报告生成
│       │       ├── share/          # 分享卡
│       │       └── feedback/       # 反馈
│       ├── Dockerfile              # ✅ Docker 配置
│       ├── nest-cli.json
│       ├── package.json
│       └── tsconfig.json
│
├── ⚙️ 规则配置 (configs/)
│   ├── diagnosis_terms.yml         # ✅ 诊断术语 (50+)
│   ├── drug_classes.yml            # ✅ 药物分类 (30+)
│   ├── lab_threshold.yml           # ✅ 检验指标 (20+)
│   └── checklist.yml               # ✅ 检查清单 (20+)
│
├── ☸️ Kubernetes 配置 (k8s/)
│   ├── namespace.yaml              # ✅ 命名空间
│   ├── configmap.yaml              # ✅ 配置映射
│   ├── secrets.example.yaml        # ✅ 密钥模板
│   ├── deployment-web.yaml         # ✅ Web 部署
│   ├── deployment-api.yaml         # ✅ API 部署
│   └── ingress.yaml                # ✅ Ingress 路由
│
└── 🧪 测试 (tests/) [待创建]
    ├── unit/                       # 单元测试
    ├── integration/                # 集成测试
    └── e2e/                        # E2E 测试
```

## 文件统计

### 已完成 (✅)

**核心代码**:
- Prisma Schema: 1 个文件 (~450 行)
- Rules 引擎: 4 个文件 (~800 行)
- LLM 服务: 5 个文件 (~500 行)
- YAML 规则: 4 个文件 (~600 行)

**配置文件**:
- Monorepo 配置: 4 个文件
- K8s 配置: 6 个文件
- Docker: 2 个文件

**文档**:
- 项目文档: 7 个文件 (~3000 行)

**总计**: ~30 个文件, ~5000+ 行代码和文档

### 待开发 (🔲)

**Next.js Web**:
- 页面组件: ~10 个文件
- UI 组件: ~15 个文件
- Server Actions: ~5 个文件
- 预估: ~2000 行代码

**NestJS API**:
- 核心模块: ~8 个模块
- Controllers: ~10 个文件
- Services: ~15 个文件
- DTOs: ~20 个文件
- 预估: ~3000 行代码

**测试**:
- 单元测试: ~30 个文件
- 集成测试: ~10 个文件
- E2E 测试: ~5 个文件
- 预估: ~2000 行代码

**预估总代码量**: ~12,000 行 (MVP 完成后)

## 关键路径文件

### 开发入口

1. **数据模型**: `packages/prisma/prisma/schema.prisma`
2. **规则引擎**: `packages/rules/src/engine.ts`
3. **LLM 服务**: `packages/llm/src/service.ts`
4. **前端主页**: `apps/web/app/page.tsx` (待创建)
5. **API 主入口**: `apps/api/src/main.ts` (待创建)

### 配置文件

1. **环境变量**: `.env.example`
2. **YAML 规则**: `configs/*.yml`
3. **K8s 部署**: `k8s/*.yaml`

### 文档入口

1. **新手指南**: `GETTING_STARTED.md`
2. **开发指南**: `CLAUDE.md`
3. **部署指南**: `DEPLOYMENT.md`
4. **项目概览**: `PROJECT_OVERVIEW.md`

## 依赖关系

```
apps/web
  ↓
  └─> @medical-record-ai/prisma

apps/api
  ↓
  ├─> @medical-record-ai/prisma
  ├─> @medical-record-ai/rules
  └─> @medical-record-ai/llm

@medical-record-ai/rules
  (独立)

@medical-record-ai/llm
  (独立)

@medical-record-ai/prisma
  (独立,所有包依赖)
```

## 构建顺序

1. `@medical-record-ai/prisma` (生成 Prisma Client)
2. `@medical-record-ai/rules` (构建共享包)
3. `@medical-record-ai/llm` (构建共享包)
4. `apps/api` (依赖所有共享包)
5. `apps/web` (依赖 prisma)

Turbo 会自动处理构建顺序。

## 代码规范

- **语言**: TypeScript 5.3+
- **格式化**: Prettier
- **Lint**: ESLint
- **命名**: camelCase (变量), PascalCase (类型/组件)
- **文件**: kebab-case.ts

## Git 分支策略

- `main`: 生产分支
- `develop`: 开发分支
- `feature/*`: 功能分支
- `hotfix/*`: 紧急修复

## 版本控制

遵循语义化版本 (Semantic Versioning):
- `v0.x.x`: 开发阶段
- `v1.0.0`: 首次正式发布
- `v1.x.x`: 向后兼容的新功能
- `v2.x.x`: 破坏性变更

---

**最后更新**: 2024-01-XX
**维护者**: 开发团队
