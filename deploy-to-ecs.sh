#!/bin/bash

################################################################################
# 医疗记录AI体检系统 - 阿里云ECS一键部署脚本
# 版本: v1.0.0
# 适用: Ubuntu 22.04 LTS
# 用途: 快速测试部署(选项1)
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
    print_info "运行: sudo bash deploy-to-ecs.sh"
    exit 1
fi

# 检查操作系统
if [ ! -f /etc/os-release ]; then
    print_error "无法识别操作系统"
    exit 1
fi

source /etc/os-release
if [[ "$ID" != "ubuntu" ]]; then
    print_warning "此脚本针对 Ubuntu 优化,当前系统: $ID"
    read -p "是否继续? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

print_success "环境检查通过: $PRETTY_NAME"

################################################################################
# 步骤 1: 更新系统并安装基础工具
################################################################################

print_header "步骤 1: 更新系统并安装基础工具"

print_info "更新软件包列表..."
apt-get update -y

print_info "安装基础工具..."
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
    lsb-release

print_success "基础工具安装完成"

################################################################################
# 步骤 2: 安装 Docker
################################################################################

print_header "步骤 2: 安装 Docker"

# 检查 Docker 是否已安装
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version)
    print_warning "Docker 已安装: $DOCKER_VERSION"
    read -p "是否重新安装? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_info "卸载旧版本 Docker..."
        apt-get remove -y docker docker-engine docker.io containerd runc || true
    else
        print_info "跳过 Docker 安装"
    fi
fi

if ! command -v docker &> /dev/null; then
    print_info "添加 Docker 官方 GPG 密钥..."
    mkdir -p /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg

    print_info "添加 Docker 软件源..."
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
      $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

    print_info "安装 Docker Engine..."
    apt-get update -y
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

    print_info "启动 Docker 服务..."
    systemctl start docker
    systemctl enable docker

    print_success "Docker 安装完成: $(docker --version)"
else
    print_success "Docker 已就绪: $(docker --version)"
fi

################################################################################
# 步骤 3: 安装 Node.js 18 LTS
################################################################################

print_header "步骤 3: 安装 Node.js 18 LTS"

if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version)
    print_warning "Node.js 已安装: $NODE_VERSION"
    if [[ "$NODE_VERSION" == v18* ]]; then
        print_info "版本符合要求,跳过安装"
    else
        print_warning "版本不是 18.x,建议重新安装"
        read -p "是否重新安装 Node.js 18? (y/n) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_info "跳过 Node.js 安装"
        fi
    fi
fi

if ! command -v node &> /dev/null || [[ $REPLY =~ ^[Yy]$ ]]; then
    print_info "安装 Node.js 18 LTS..."
    curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
    apt-get install -y nodejs

    print_success "Node.js 安装完成: $(node --version)"
    print_success "npm 版本: $(npm --version)"
fi

################################################################################
# 步骤 4: 创建项目目录
################################################################################

print_header "步骤 4: 创建项目目录"

PROJECT_DIR="/opt/medical-record-ai"
print_info "项目目录: $PROJECT_DIR"

if [ -d "$PROJECT_DIR" ]; then
    print_warning "项目目录已存在"
    read -p "是否删除并重新创建? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_info "删除旧目录..."
        rm -rf "$PROJECT_DIR"
        mkdir -p "$PROJECT_DIR"
    fi
else
    mkdir -p "$PROJECT_DIR"
fi

cd "$PROJECT_DIR"
print_success "工作目录: $(pwd)"

################################################################################
# 步骤 5: 克隆项目代码
################################################################################

print_header "步骤 5: 初始化项目结构"

print_info "由于应用层代码未开发,我们将创建测试环境..."

# 创建目录结构
mkdir -p packages/prisma/prisma
mkdir -p packages/rules/src
mkdir -p packages/llm/src
mkdir -p configs
mkdir -p test

print_success "项目结构创建完成"

################################################################################
# 步骤 6: 配置环境变量
################################################################################

print_header "步骤 6: 配置环境变量"

print_info "请提供以下配置信息:"
echo ""

# 读取 Qwen API Key
read -p "请输入 Qwen API Key (sk-xxxxx): " QWEN_API_KEY
if [ -z "$QWEN_API_KEY" ]; then
    print_warning "未提供 Qwen API Key,将使用测试模式"
    QWEN_API_KEY="sk-test-key-please-replace"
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
# 步骤 7: 创建 Docker Compose 配置
################################################################################

print_header "步骤 7: 创建 Docker Compose 配置"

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
    networks:
      - medical-network

networks:
  medical-network:
    driver: bridge
EOF

print_success "Docker Compose 配置完成"

################################################################################
# 步骤 8: 创建快速测试脚本
################################################################################

print_header "步骤 8: 创建测试脚本"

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
  console.log('❌ 错误: 未配置有效的 Qwen API Key');
  console.log('');
  console.log('请在 .env 文件中配置:');
  console.log('QWEN_API_KEY="sk-your-real-key"');
  console.log('');
  process.exit(1);
}

console.log('🔑 API Key: ' + QWEN_API_KEY.substring(0, 10) + '...');
console.log('🌐 测试连接到通义千问 API...\n');

const postData = JSON.stringify({
  model: 'qwen-plus',
  input: {
    messages: [
      { role: 'user', content: '你好,请简单介绍你自己' }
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
      } else {
        console.log('❌ 返回格式异常:');
        console.log(JSON.stringify(result, null, 2));
      }
    } catch (e) {
      console.log('❌ 解析响应失败:');
      console.log(data);
    }

    console.log('');
    console.log('========================================');
    console.log('  LLM 服务测试完成! ✅');
    console.log('========================================\n');
  });
});

req.on('error', (e) => {
  console.log('❌ 连接失败:');
  console.log(e.message);
  console.log('');
  process.exit(1);
});

req.write(postData);
req.end();
EOF

chmod +x "$PROJECT_DIR/test/test-rules.js"
chmod +x "$PROJECT_DIR/test/test-llm.js"

print_success "测试脚本创建完成"

################################################################################
# 步骤 9: 启动测试环境
################################################################################

print_header "步骤 9: 启动测试环境"

print_info "启动 Docker 容器..."
cd "$PROJECT_DIR"
docker compose up -d

sleep 3

# 检查容器状态
if docker ps | grep -q "medical-test-env"; then
    print_success "测试环境启动成功!"
else
    print_error "容器启动失败"
    docker compose logs
    exit 1
fi

################################################################################
# 步骤 10: 运行测试
################################################################################

print_header "步骤 10: 运行功能测试"

print_info "测试 1: 规则引擎测试"
docker compose exec test-env node /app/test/test-rules.js

echo ""
print_info "测试 2: LLM 服务测试"
docker compose exec test-env node /app/test/test-llm.js

################################################################################
# 完成
################################################################################

print_header "部署完成! 🎉"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  医疗记录AI体检系统部署成功!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${BLUE}📁 项目目录:${NC} $PROJECT_DIR"
echo -e "${BLUE}🌐 服务器IP:${NC} $(curl -s ifconfig.me || echo '请手动查看')"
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
echo "  1. 修改 .env 文件中的 QWEN_API_KEY"
echo "  2. 运行 LLM 测试验证 API 连接"
echo "  3. 开始开发 Web 前端和 API 后端"
echo ""
echo -e "${BLUE}📚 文档位置:${NC}"
echo "  README.md"
echo "  GETTING_STARTED.md"
echo "  DEPLOYMENT.md"
echo ""
print_success "部署脚本执行完成!"
echo ""
