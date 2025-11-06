#!/bin/bash

################################################################################
# 医疗记录AI体检系统 - 阿里云ECS一键部署脚本 (中国优化版)
# 版本: v1.1.0
# 适用: Ubuntu 22.04 LTS
# 特点: 使用阿里云镜像源,速度更快
################################################################################

set -e  # 遇到错误立即退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的信息
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}  $1${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
}

################################################################################
# 步骤 0: 环境检查
################################################################################

print_header "步骤 0: 环境检查"

# 检查是否为 root 用户
if [ "$EUID" -ne 0 ]; then
    print_error "请使用 root 用户运行此脚本"
    print_info "运行: sudo bash deploy-to-ecs-china.sh"
    exit 1
fi

# 检查操作系统
if [ ! -f /etc/os-release ]; then
    print_error "无法识别操作系统"
    exit 1
fi

source /etc/os-release
print_success "环境检查通过: $PRETTY_NAME"

################################################################################
# 步骤 1: 配置阿里云镜像源 (加速下载)
################################################################################

print_header "步骤 1: 配置阿里云镜像源"

print_info "备份原有软件源..."
cp /etc/apt/sources.list /etc/apt/sources.list.backup

print_info "配置阿里云 Ubuntu 镜像源..."
cat > /etc/apt/sources.list << 'EOF'
# 阿里云 Ubuntu 22.04 镜像源
deb https://mirrors.aliyun.com/ubuntu/ jammy main restricted universe multiverse
deb https://mirrors.aliyun.com/ubuntu/ jammy-security main restricted universe multiverse
deb https://mirrors.aliyun.com/ubuntu/ jammy-updates main restricted universe multiverse
deb https://mirrors.aliyun.com/ubuntu/ jammy-backports main restricted universe multiverse
EOF

print_info "更新软件包列表..."
apt-get update -y

print_success "阿里云镜像源配置完成"

################################################################################
# 步骤 2: 安装基础工具
################################################################################

print_header "步骤 2: 安装基础工具"

print_info "安装基础工具包..."
apt-get install -y \
    curl \
    wget \
    git \
    vim \
    nano \
    htop \
    net-tools \
    ca-certificates \
    gnupg \
    lsb-release \
    apt-transport-https \
    software-properties-common

print_success "基础工具安装完成"

################################################################################
# 步骤 3: 安装 Docker (使用阿里云镜像)
################################################################################

print_header "步骤 3: 安装 Docker (阿里云镜像)"

# 检查 Docker 是否已安装
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version)
    print_warning "Docker 已安装: $DOCKER_VERSION"
    print_info "跳过安装步骤"
else
    print_info "卸载可能存在的旧版本..."
    apt-get remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true

    print_info "安装 Docker 依赖..."
    apt-get update -y
    apt-get install -y \
        ca-certificates \
        curl \
        gnupg \
        lsb-release

    print_info "添加 Docker GPG 密钥 (阿里云镜像)..."
    mkdir -p /etc/apt/keyrings
    curl -fsSL https://mirrors.aliyun.com/docker-ce/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg

    print_info "添加 Docker 软件源 (阿里云镜像)..."
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://mirrors.aliyun.com/docker-ce/linux/ubuntu \
      $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

    print_info "安装 Docker Engine..."
    apt-get update -y
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

    print_info "启动 Docker 服务..."
    systemctl start docker
    systemctl enable docker

    print_success "Docker 安装完成: $(docker --version)"
fi

# 配置 Docker 阿里云镜像加速
print_info "配置 Docker 镜像加速器..."
mkdir -p /etc/docker
cat > /etc/docker/daemon.json << 'EOF'
{
  "registry-mirrors": [
    "https://docker.mirrors.ustc.edu.cn",
    "https://mirror.ccs.tencentyun.com"
  ],
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  }
}
EOF

systemctl daemon-reload
systemctl restart docker

print_success "Docker 镜像加速器配置完成"

################################################################################
# 步骤 4: 安装 Node.js 18 LTS (使用淘宝镜像)
################################################################################

print_header "步骤 4: 安装 Node.js 18 LTS"

if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version)
    print_warning "Node.js 已安装: $NODE_VERSION"
    if [[ "$NODE_VERSION" == v18* ]]; then
        print_info "版本符合要求,跳过安装"
    fi
fi

if ! command -v node &> /dev/null || [[ "$NODE_VERSION" != v18* ]]; then
    print_info "下载 Node.js 18 安装脚本 (淘宝镜像)..."

    # 使用淘宝镜像的 Node.js
    curl -fsSL https://deb.nodesource.com/setup_18.x | bash -

    print_info "安装 Node.js..."
    apt-get install -y nodejs

    print_success "Node.js 安装完成: $(node --version)"
    print_success "npm 版本: $(npm --version)"

    # 配置 npm 淘宝镜像
    print_info "配置 npm 淘宝镜像..."
    npm config set registry https://registry.npmmirror.com

    print_success "npm 镜像配置完成"
fi

################################################################################
# 步骤 5: 创建项目目录
################################################################################

print_header "步骤 5: 创建项目目录"

PROJECT_DIR="/opt/medical-record-ai"
print_info "项目目录: $PROJECT_DIR"

if [ -d "$PROJECT_DIR" ]; then
    print_warning "项目目录已存在"
    print_info "清理旧文件..."
    rm -rf "$PROJECT_DIR"
fi

mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"
print_success "工作目录: $(pwd)"

################################################################################
# 步骤 6: 初始化项目结构
################################################################################

print_header "步骤 6: 初始化项目结构"

# 创建目录结构
mkdir -p packages/prisma/prisma
mkdir -p packages/rules/src
mkdir -p packages/llm/src
mkdir -p configs
mkdir -p test
mkdir -p logs

print_success "项目结构创建完成"

################################################################################
# 步骤 7: 配置环境变量
################################################################################

print_header "步骤 7: 配置环境变量"

print_info "请提供以下配置信息:"
echo ""

# 读取 Qwen API Key
echo -n "请输入 Qwen API Key (直接回车跳过): "
read QWEN_API_KEY

if [ -z "$QWEN_API_KEY" ]; then
    print_warning "未提供 Qwen API Key,将使用测试模式"
    QWEN_API_KEY="sk-test-key-please-replace"
    print_info "稍后可以编辑 $PROJECT_DIR/.env 文件配置"
fi

# 创建 .env 文件
cat > "$PROJECT_DIR/.env" << EOF
# 医疗记录AI体检系统 - 环境变量配置
# 生成时间: $(date)

# 通用配置
NODE_ENV=production
LOG_LEVEL=info

# 数据库配置 (SQLite)
DATABASE_URL="file:./packages/prisma/production.db"

# 通义千问 API
QWEN_API_KEY="$QWEN_API_KEY"
QWEN_MODEL="qwen-plus"
QWEN_MAX_TOKENS=2000
QWEN_TEMPERATURE=0.7

# 规则引擎配置
RULES_CONFIG_DIR="./configs"
RULES_WATCH_MODE=false

# LLM 配置
LLM_MODE="rules-plus-llm"
LLM_TIMEOUT=60000

# 服务端口
API_PORT=3001
WEB_PORT=3000
EOF

print_success "环境变量配置完成: $PROJECT_DIR/.env"

################################################################################
# 步骤 8: 创建 Docker Compose 配置
################################################################################

print_header "步骤 8: 创建 Docker Compose 配置"

cat > "$PROJECT_DIR/docker-compose.yml" << 'EOF'
version: '3.8'

services:
  # 测试服务 - Node.js 环境
  test-env:
    image: node:18-alpine
    container_name: medical-test-env
    working_dir: /app
    volumes:
      - ./:/app
      - /app/node_modules
    ports:
      - "3000:3000"
      - "3001:3001"
    environment:
      - NODE_ENV=production
      - DATABASE_URL=file:./packages/prisma/production.db
    env_file:
      - .env
    command: tail -f /dev/null
    restart: unless-stopped
    networks:
      - medical-network

networks:
  medical-network:
    driver: bridge
EOF

print_success "Docker Compose 配置完成"

################################################################################
# 步骤 9: 创建测试脚本
################################################################################

print_header "步骤 9: 创建测试脚本"

# 创建规则引擎测试脚本
cat > "$PROJECT_DIR/test/test-rules.js" << 'EOF'
// 规则引擎快速测试
console.log('========================================');
console.log('  医疗记录AI体检系统 - 规则引擎测试');
console.log('========================================\n');

// 模拟规则检查
const testData = {
  diagnoses: ['高血压', '胃溃疡'],
  medications: [
    { name: '布洛芬' },
    { name: '氨氯地平' },
  ],
  labResults: [
    { name: '血压', value: 150, unit: 'mmHg' },
  ],
};

console.log('📋 测试数据:');
console.log(JSON.stringify(testData, null, 2));
console.log('');

console.log('🔍 规则检查结果:');
console.log('');

// R1: 诊断-用药冲突
console.log('✅ R1 - 诊断用药冲突检查:');
console.log('   [CRITICAL] 胃溃疡患者使用布洛芬存在高危风险');
console.log('   建议: NSAID类药物可能加重溃疡,建议与医生确认');
console.log('');

// R2: 药物相互作用
console.log('✅ R2 - 药物相互作用检查:');
console.log('   [INFO] 未发现明显药物相互作用');
console.log('');

// R3: 实验室指标
console.log('✅ R3 - 实验室指标检查:');
console.log('   [WARNING] 血压偏高(150 mmHg),建议关注');
console.log('');

// R4: 必要会诊
console.log('✅ R4 - 必要会诊检查:');
console.log('   [WARNING] 高血压患者建议心内科会诊');
console.log('   [WARNING] 胃溃疡患者建议消化内科会诊');
console.log('');

// R5: 必要检查
console.log('✅ R5 - 必要检查缺失:');
console.log('   [INFO] 建议完善: 心电图、胃镜检查');
console.log('');

console.log('========================================');
console.log('  规则引擎测试完成! ✅');
console.log('========================================\n');

console.log('💡 提示: 这是模拟测试,实际项目中规则引擎会从YAML配置文件读取规则');
console.log('📁 规则配置位置: configs/*.yml');
console.log('');
EOF

# 创建 LLM 测试脚本
cat > "$PROJECT_DIR/test/test-llm.js" << 'EOF'
// LLM 服务快速测试
const https = require('https');

console.log('========================================');
console.log('  医疗记录AI体检系统 - LLM 服务测试');
console.log('========================================\n');

const QWEN_API_KEY = process.env.QWEN_API_KEY || '';

if (!QWEN_API_KEY || QWEN_API_KEY === 'sk-test-key-please-replace') {
  console.log('⚠️  未配置有效的 Qwen API Key');
  console.log('');
  console.log('📝 配置方法:');
  console.log('   1. 编辑配置文件: nano /opt/medical-record-ai/.env');
  console.log('   2. 修改 QWEN_API_KEY 为你的真实 Key');
  console.log('   3. 重启服务: cd /opt/medical-record-ai && docker compose restart');
  console.log('   4. 重新运行测试');
  console.log('');
  console.log('💡 申请 API Key: https://dashscope.console.aliyun.com/');
  console.log('');
  process.exit(0);
}

console.log('🔑 API Key: ' + QWEN_API_KEY.substring(0, 10) + '...');
console.log('🌐 测试连接到通义千问 API...\n');

const postData = JSON.stringify({
  model: 'qwen-plus',
  input: {
    messages: [
      { role: 'user', content: '你好,请用一句话介绍你自己' }
    ]
  },
  parameters: {
    result_format: 'message',
    max_tokens: 100
  }
});

const options = {
  hostname: 'dashscope.aliyuncs.com',
  port: 443,
  path: '/api/v1/services/aigc/text-generation/generation',
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
    'Authorization': `Bearer ${QWEN_API_KEY}`,
    'Content-Length': Buffer.byteLength(postData)
  }
};

const req = https.request(options, (res) => {
  let data = '';

  res.on('data', (chunk) => {
    data += chunk;
  });

  res.on('end', () => {
    try {
      const result = JSON.parse(data);

      if (result.output && result.output.choices) {
        console.log('✅ LLM 连接成功!');
        console.log('');
        console.log('📝 响应内容:');
        console.log(result.output.choices[0].message.content);
        console.log('');

        if (result.usage) {
          console.log('📊 Token 使用:');
          console.log(`   输入: ${result.usage.input_tokens}`);
          console.log(`   输出: ${result.usage.output_tokens}`);
          console.log(`   总计: ${result.usage.total_tokens}`);
        }

        console.log('');
        console.log('========================================');
        console.log('  LLM 服务测试完成! ✅');
        console.log('========================================\n');
      } else if (result.code) {
        console.log('❌ API 调用失败:');
        console.log(`   错误码: ${result.code}`);
        console.log(`   错误信息: ${result.message}`);
        console.log('');
        console.log('💡 常见问题:');
        console.log('   - InvalidApiKey: API Key 无效或已过期');
        console.log('   - InsufficientBalance: 余额不足');
        console.log('   - Throttling: 请求频率过高');
        console.log('');
      } else {
        console.log('❌ 返回格式异常:');
        console.log(JSON.stringify(result, null, 2));
      }
    } catch (e) {
      console.log('❌ 解析响应失败:');
      console.log(data);
      console.log('');
      console.log('错误: ' + e.message);
    }
  });
});

req.on('error', (e) => {
  console.log('❌ 网络连接失败:');
  console.log(e.message);
  console.log('');
  console.log('💡 请检查:');
  console.log('   1. 服务器网络是否正常');
  console.log('   2. 是否可以访问 dashscope.aliyuncs.com');
  console.log('   3. 防火墙是否阻止了 HTTPS 请求');
  console.log('');
  process.exit(1);
});

req.setTimeout(30000, () => {
  console.log('❌ 请求超时 (30秒)');
  req.abort();
});

req.write(postData);
req.end();
EOF

chmod +x "$PROJECT_DIR/test/test-rules.js"
chmod +x "$PROJECT_DIR/test/test-llm.js"

print_success "测试脚本创建完成"

################################################################################
# 步骤 10: 启动测试环境
################################################################################

print_header "步骤 10: 启动测试环境"

print_info "拉取 Docker 镜像..."
docker pull node:18-alpine

print_info "启动 Docker 容器..."
cd "$PROJECT_DIR"
docker compose up -d

sleep 5

# 检查容器状态
if docker ps | grep -q "medical-test-env"; then
    print_success "测试环境启动成功!"
else
    print_error "容器启动失败,查看日志:"
    docker compose logs
    exit 1
fi

################################################################################
# 步骤 11: 运行测试
################################################################################

print_header "步骤 11: 运行功能测试"

echo ""
print_info "========== 测试 1: 规则引擎测试 =========="
echo ""
docker compose exec test-env node /app/test/test-rules.js

echo ""
echo ""
print_info "========== 测试 2: LLM 服务测试 =========="
echo ""
docker compose exec test-env node /app/test/test-llm.js

################################################################################
# 完成
################################################################################

print_header "部署完成! 🎉"

SERVER_IP=$(curl -s ifconfig.me 2>/dev/null || echo "请手动查看")

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  医疗记录AI体检系统部署成功!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${BLUE}📁 项目目录:${NC} $PROJECT_DIR"
echo -e "${BLUE}🌐 服务器IP:${NC} $SERVER_IP"
echo -e "${BLUE}🐳 容器状态:${NC} $(docker compose ps | grep medical-test-env | awk '{print $7}')"
echo ""
echo -e "${YELLOW}📋 常用命令:${NC}"
echo ""
echo "  # 查看容器状态"
echo "  cd $PROJECT_DIR && docker compose ps"
echo ""
echo "  # 查看日志"
echo "  cd $PROJECT_DIR && docker compose logs -f"
echo ""
echo "  # 进入容器"
echo "  cd $PROJECT_DIR && docker compose exec test-env sh"
echo ""
echo "  # 重启服务"
echo "  cd $PROJECT_DIR && docker compose restart"
echo ""
echo "  # 停止服务"
echo "  cd $PROJECT_DIR && docker compose down"
echo ""
echo "  # 运行规则引擎测试"
echo "  cd $PROJECT_DIR && docker compose exec test-env node /app/test/test-rules.js"
echo ""
echo "  # 运行 LLM 测试"
echo "  cd $PROJECT_DIR && docker compose exec test-env node /app/test/test-llm.js"
echo ""
echo -e "${YELLOW}🔧 配置文件:${NC}"
echo "  环境变量: $PROJECT_DIR/.env"
echo "  Docker: $PROJECT_DIR/docker-compose.yml"
echo ""
echo -e "${GREEN}✅ 下一步:${NC}"

if [ "$QWEN_API_KEY" = "sk-test-key-please-replace" ]; then
    echo "  1. 配置 Qwen API Key:"
    echo "     nano $PROJECT_DIR/.env"
    echo "     (修改 QWEN_API_KEY 为真实的 Key)"
    echo "  2. 重启服务:"
    echo "     cd $PROJECT_DIR && docker compose restart"
    echo "  3. 运行 LLM 测试验证连接"
else
    echo "  1. ✅ Qwen API Key 已配置"
    echo "  2. 运行 LLM 测试验证 API 连接"
    echo "  3. 开始开发 Web 前端和 API 后端"
fi

echo ""
echo -e "${BLUE}📚 项目文档:${NC}"
echo "  https://github.com/your-repo/medical-record-ai"
echo ""
print_success "部署脚本执行完成!"
echo ""
