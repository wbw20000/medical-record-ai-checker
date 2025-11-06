# 阿里云 ACK 部署用 Dockerfile
FROM node:18-alpine AS base

# 安装依赖阶段
FROM base AS deps
WORKDIR /app

# 复制 monorepo 根目录的 package.json
COPY package.json package-lock.json* ./
COPY packages/prisma/package.json ./packages/prisma/
COPY packages/rules/package.json ./packages/rules/
COPY packages/llm/package.json ./packages/llm/
COPY apps/api/package.json ./apps/api/

RUN npm ci

# 构建阶段
FROM base AS builder
WORKDIR /app

COPY --from=deps /app/node_modules ./node_modules
COPY . .

# 生成 Prisma Client
RUN npm run db:generate

# 构建 shared packages
RUN npm run build --workspace=@medical-record-ai/prisma
RUN npm run build --workspace=@medical-record-ai/rules
RUN npm run build --workspace=@medical-record-ai/llm

# 构建 API
RUN npm run build --workspace=@medical-record-ai/api

# 生产运行阶段
FROM base AS runner
WORKDIR /app

ENV NODE_ENV production

# 创建非 root 用户
RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nestjs

# 复制必要文件
COPY --from=builder /app/apps/api/dist ./dist
COPY --from=builder /app/packages ./packages
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/configs ./configs
COPY --from=builder /app/package.json ./package.json

# 复制 Prisma schema(运行时需要)
COPY --from=builder /app/packages/prisma/prisma ./packages/prisma/prisma

USER nestjs

EXPOSE 3001

ENV PORT 3001

CMD ["node", "dist/main"]
