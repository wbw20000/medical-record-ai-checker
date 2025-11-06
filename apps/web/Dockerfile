# Next.js 前端 Dockerfile (阿里云 ACK)
FROM node:18-alpine AS base

# 依赖安装
FROM base AS deps
WORKDIR /app

COPY package.json package-lock.json* ./
COPY packages/prisma/package.json ./packages/prisma/
COPY apps/web/package.json ./apps/web/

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

# 构建 Next.js
ENV NEXT_TELEMETRY_DISABLED 1
RUN npm run build --workspace=@medical-record-ai/web

# 生产运行
FROM base AS runner
WORKDIR /app

ENV NODE_ENV production
ENV NEXT_TELEMETRY_DISABLED 1

RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

# 复制 Next.js 构建产物
COPY --from=builder /app/apps/web/public ./apps/web/public
COPY --from=builder --chown=nextjs:nodejs /app/apps/web/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/apps/web/.next/static ./apps/web/.next/static

USER nextjs

EXPOSE 3000

ENV PORT 3000

CMD ["node", "apps/web/server.js"]
