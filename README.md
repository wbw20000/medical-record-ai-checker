# 住院资料AI体检系统

面向出院前后不放心的患者家属的医疗文书智能分析系统。

## 核心功能

### 1. 安全性检查 (R1-R2)
- **诊断-用药冲突检测**: 识别诊断与用药之间的禁忌关系
- **药物相互作用检查**: 发现多种药物同时使用的潜在风险
- **用药适应症验证**: 检查药物使用是否有明确的诊断支持

### 2. 完整性检查 (R3-R5)
- **实验室指标异常**: 标记超出正常范围的检验结果
- **必要会诊缺失**: 根据诊断检查是否遗漏专科会诊
- **必要检查缺失**: 识别应做但未记录的检查和评估项目

### 3. AI 增强分析
- **Qwen-Plus API 集成**: 利用 100 万 tokens 上下文分析完整病历
- **风险解释**: 将专业术语翻译成通俗语言
- **沟通话术生成**: 自动生成礼貌专业的医生沟通模板

## 技术架构

### Monorepo 结构

```
medical-record-ai/
├── apps/
│   ├── web/          # Next.js 14 前端应用
│   └── api/          # NestJS 10 后端 API
├── packages/
│   ├── prisma/       # 数据模型和数据库客户端
│   ├── rules/        # 规则引擎 (R1-R5)
│   └── llm/          # LLM 服务 (Qwen-Plus)
└── configs/          # YAML 规则配置文件
```

### 技术栈

- **构建工具**: Turbo (Monorepo)
- **前端**: Next.js 14 (App Router + Server Actions) + Tailwind CSS
- **后端**: NestJS 10 + TypeScript
- **数据库**: Prisma + SQLite (可切换 PostgreSQL)
- **大模型**: 通义千问 Qwen-Plus API
- **文件存储**: S3 兼容对象存储
- **规则引擎**: YAML + Zod 验证

## 快速开始

### 环境要求

- Node.js >= 18
- npm >= 9

### 安装依赖

```bash
npm install
```

### 配置环境变量

创建 `packages/prisma/.env`:

```env
DATABASE_URL="file:./dev.db"
```

创建 `apps/api/.env`:

```env
# 通义千问 API
QWEN_API_KEY="your-api-key"

# S3 存储配置
S3_ENDPOINT="your-s3-endpoint"
S3_ACCESS_KEY="your-access-key"
S3_SECRET_KEY="your-secret-key"
S3_BUCKET="medical-records"
```

### 初始化数据库

```bash
npm run db:push
```

### 启动开发服务器

```bash
npm run dev
```

- Web: http://localhost:3000
- API: http://localhost:3001

## 核心包说明

### @medical-record-ai/prisma

数据模型包,包含所有数据库 schema 定义:

- `User`: 用户
- `Session`: 会话(支持匿名)
- `PatientProfile`: 患者档案
- `UploadedAsset`: 上传的医疗文档
- `NormalizedRecord`: 规范化的医疗记录
- `RuleHit`: 规则命中记录
- `LLMGeneration`: LLM 生成内容
- `AnalysisResult`: 分析结果
- `ShareCard`: 分享卡片
- `Feedback`: 反馈

### @medical-record-ai/rules

规则引擎包,实现 R1-R5 规则检查:

**R1 - 诊断用药冲突**
- 检查诊断禁忌用药
- 检查用药是否有适应症

**R2 - 药物相互作用**
- 检测多种药物间的相互作用

**R3 - 实验室指标异常**
- 判断检验结果是否超出正常范围
- 标记危急值

**R4 - 必要会诊缺失**
- 根据诊断判断是否需要专科会诊

**R5 - 必要检查缺失**
- 检查是否遗漏常规评估项目

规则配置文件位于 `configs/`:
- `diagnosis_terms.yml`: 诊断术语库
- `drug_classes.yml`: 药物分类库
- `lab_threshold.yml`: 实验室指标阈值
- `checklist.yml`: 检查清单

### @medical-record-ai/llm

LLM 服务包,集成通义千问 Qwen-Plus:

- 支持规则+LLM混合模式
- 大上下文分析(100 万 tokens)
- 提示词模板管理
- Token 使用统计

## 数据流

```
用户上传文档
    ↓
Next Server Action 生成上传令牌
    ↓
文件存储至 S3
    ↓
Nest Worker 处理文件
    ↓
OCR / 文本提取
    ↓
规范化 (NormalizationService)
    ↓
规则引擎分析 (RuleEngine)
    ↓
LLM 增强 (可选)
    ↓
生成分析报告
    ↓
持久化到数据库
    ↓
前端渲染结果卡片
```

## 开发脚本

```bash
# 开发模式(所有服务)
npm run dev

# 构建所有包
npm run build

# 运行测试
npm run test

# 类型检查
npm run type-check

# 代码格式化
npm run format

# Lint
npm run lint

# Prisma 相关
npm run db:generate    # 生成 Prisma Client
npm run db:push        # 推送 schema 到数据库
npm run db:studio      # 打开 Prisma Studio
```

## 规则配置

规则以 YAML 格式存储在 `configs/` 目录,支持:

- **版本控制**: 每个规则文件有版本号
- **热加载**: 开发模式下自动重载规则
- **Zod 验证**: 确保规则格式正确
- **易于维护**: 医生/专家可直接编辑 YAML

示例添加新的诊断规则:

```yaml
# configs/diagnosis_terms.yml
- id: dx-new-condition
  name: 新诊断名称
  category: 疾病分类
  severity: warning
  requiresConsultation:
    - 专科名称
  contraindications:
    - drug-class-xxx
```

## 安全与合规

- 上传文件自动脱敏
- 数据库静态加密
- 审计日志记录
- IP/Rate limiting
- CORS 配置
- 匿名会话支持

## 测试策略

- **单元测试**: 规则引擎、YAML 解析、Prisma 验证
- **集成测试**: API 端到端流程
- **E2E 测试**: Playwright 测试完整用户流程
- **性能测试**: 大文件处理、LLM 超时

## 部署

### Vercel (Next.js)

```bash
cd apps/web
vercel deploy
```

### Render/Fly.io (NestJS)

```bash
cd apps/api
# 配置 Dockerfile
render deploy
```

## 贡献指南

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/amazing-feature`)
3. 提交更改 (`git commit -m 'Add amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 创建 Pull Request

## 许可证

MIT License

## 联系方式

- Issue Tracker: GitHub Issues
- Email: support@medical-record-ai.com

---

**免责声明**: 本系统仅供辅助参考,不能替代专业医疗建议。所有医疗决策应咨询专业医生。
