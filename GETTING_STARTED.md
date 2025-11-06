# 快速开始指南

本文档帮助开发者快速搭建本地开发环境并运行项目。

## 前置要求

### 必需工具

- **Node.js**: >= 18.x (推荐 LTS 版本)
- **npm**: >= 9.x
- **Git**: 最新版本

### 可选工具

- **Docker**: 用于容器化部署测试
- **VS Code**: 推荐 IDE (包含 Prisma 插件)

## 步骤 1: 克隆项目

```bash
git clone https://github.com/your-org/medical-record-ai.git
cd medical-record-ai
```

## 步骤 2: 安装依赖

```bash
npm install
```

这将安装所有 monorepo 中的依赖包,包括:
- apps/web
- apps/api
- packages/prisma
- packages/rules
- packages/llm

## 步骤 3: 配置环境变量

### Prisma 数据库配置

创建 `packages/prisma/.env`:

```env
DATABASE_URL="file:./dev.db"
```

### API 服务配置

创建 `apps/api/.env`:

```env
# 开发环境
NODE_ENV=development
PORT=3001

# 数据库(开发用 SQLite)
DATABASE_URL="file:../../packages/prisma/dev.db"

# 通义千问 API (需要申请)
QWEN_API_KEY="sk-your-api-key-here"

# OSS 配置(可选,本地开发可用文件系统)
OSS_REGION="cn-hangzhou"
OSS_ACCESS_KEY="your-access-key"
OSS_SECRET_KEY="your-secret-key"
OSS_BUCKET="medical-records-dev"

# 规则引擎
RULES_CONFIG_DIR="../../configs"
RULES_WATCH_MODE=true

# LLM 模式
LLM_MODE="rules-plus-llm"  # 或 "rules-only"
```

### Web 前端配置

创建 `apps/web/.env.local`:

```env
NEXT_PUBLIC_API_URL=http://localhost:3001/api
```

## 步骤 4: 初始化数据库

```bash
# 生成 Prisma Client
npm run db:generate

# 推送 schema 到数据库
npm run db:push
```

验证数据库:

```bash
npm run db:studio
```

浏览器会打开 Prisma Studio,可以查看数据表。

## 步骤 5: 测试规则引擎

创建测试脚本 `test-rules.ts`:

```typescript
import { initializeRuleLoader, RuleEngine } from '@medical-record-ai/rules';

// 初始化规则加载器
const loader = initializeRuleLoader('./configs', true);

// 创建规则引擎
const engine = new RuleEngine(loader);

// 测试数据
const testRecord = {
  diagnoses: ['高血压', '糖尿病'],
  medications: [
    { name: '布洛芬' },
    { name: '二甲双胍' },
  ],
  labResults: [
    { name: '血糖', value: 8.5, unit: 'mmol/L' },
  ],
};

// 执行规则检查
async function test() {
  const hits = await engine.executeAllRules(testRecord);
  console.log('规则命中结果:');
  console.log(JSON.stringify(hits, null, 2));
}

test();
```

运行测试:

```bash
npx tsx test-rules.ts
```

## 步骤 6: 测试 LLM 服务

创建测试脚本 `test-llm.ts`:

```typescript
import { createLLMService } from '@medical-record-ai/llm';

const llmService = createLLMService({
  provider: 'qwen-plus',
  apiKey: process.env.QWEN_API_KEY || '',
});

async function test() {
  // 测试连接
  const connected = await llmService.testConnection();
  console.log('LLM 连接状态:', connected);

  // 测试对话
  if (connected) {
    const response = await llmService.chat({
      messages: [
        { role: 'user', content: '请简单介绍一下高血压的用药注意事项' },
      ],
      maxTokens: 200,
    });

    console.log('LLM 响应:');
    console.log(response.content);
    console.log('\nToken 使用:', response.usage);
  }
}

test();
```

运行测试:

```bash
npx tsx test-llm.ts
```

## 步骤 7: 启动开发服务器

### 启动所有服务(推荐)

```bash
npm run dev
```

这将启动:
- Web 前端: http://localhost:3000
- API 后端: http://localhost:3001

### 单独启动服务

```bash
# 仅启动 Web
npm run dev --workspace=@medical-record-ai/web

# 仅启动 API
npm run dev --workspace=@medical-record-ai/api
```

## 步骤 8: 验证服务

### API 健康检查

```bash
curl http://localhost:3001/health
```

预期响应:

```json
{
  "status": "ok",
  "database": "connected",
  "rules": "loaded",
  "llm": "ready"
}
```

### Web 前端

访问 http://localhost:3000,应该看到上传界面。

## 开发工作流

### 1. 创建新的规则

编辑 `configs/diagnosis_terms.yml`:

```yaml
- id: dx-new-diagnosis
  name: 新诊断名称
  category: 疾病分类
  severity: warning
  requiresConsultation:
    - 专科名称
```

规则会自动热加载(开发模式)。

### 2. 修改数据模型

编辑 `packages/prisma/prisma/schema.prisma`:

```prisma
model NewTable {
  id    String @id @default(cuid())
  // ... 字段
}
```

推送更改:

```bash
npm run db:push
npm run db:generate
```

### 3. 添加新的 LLM 提示词

编辑 `packages/llm/src/prompts.ts`:

```typescript
export function createNewPrompt(data: any): ChatMessage[] {
  return [
    { role: 'system', content: SYSTEM_PROMPT },
    { role: 'user', content: `你的提示词内容` },
  ];
}
```

### 4. 运行测试

```bash
# 所有测试
npm run test

# 单个包测试
npm run test --workspace=@medical-record-ai/rules
```

### 5. 类型检查

```bash
npm run type-check
```

### 6. 代码格式化

```bash
npm run format
```

## 常见问题

### Q1: Prisma Client 生成失败

```bash
# 清理并重新生成
rm -rf node_modules/.prisma
npm run db:generate
```

### Q2: 端口被占用

修改 `apps/api/.env` 或 `apps/web/.env.local` 中的 PORT。

### Q3: YAML 规则加载失败

检查:
1. 文件路径是否正确
2. YAML 语法是否正确
3. 字段是否符合 Zod schema

使用在线 YAML 验证器: https://www.yamllint.com/

### Q4: LLM API 调用失败

检查:
1. API Key 是否正确
2. 网络连接是否正常
3. 配额是否用完

### Q5: Turbo 缓存问题

```bash
# 清除缓存
rm -rf .turbo
npm run build
```

## 推荐的 VS Code 扩展

安装以下扩展以提升开发体验:

```json
{
  "recommendations": [
    "prisma.prisma",
    "dbaeumer.vscode-eslint",
    "esbenp.prettier-vscode",
    "bradlc.vscode-tailwindcss",
    "redhat.vscode-yaml"
  ]
}
```

## 项目结构快速导航

```
/packages/prisma    # 数据模型 (schema, client)
/packages/rules     # 规则引擎 (schemas, loader, engine)
/packages/llm       # LLM 服务 (Qwen client, prompts, service)
/configs            # YAML 规则配置
/apps/web           # Next.js 前端 (待开发)
/apps/api           # NestJS 后端 (待开发)
/k8s                # Kubernetes 配置
```

## 下一步

- 阅读 [CLAUDE.md](./CLAUDE.md) 了解详细架构
- 查看 [PROJECT_OVERVIEW.md](./PROJECT_OVERVIEW.md) 了解完整规划
- 参考 [DEPLOYMENT.md](./DEPLOYMENT.md) 准备生产部署

## 获取帮助

- GitHub Issues: https://github.com/your-org/medical-record-ai/issues
- 文档: 查看 `/docs` 目录
- 邮件: dev-support@example.com

---

**祝开发愉快!** 🚀
