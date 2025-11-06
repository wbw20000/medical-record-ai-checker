#!/bin/bash

################################################################################
# 医疗记录AI体检系统 - 完整应用部署脚本
# 创建 Next.js Web + NestJS API + HTTP 服务器
################################################################################

set -e

PROJECT_DIR="/opt/medical-record-ai"
cd "$PROJECT_DIR"

echo "========================================"
echo "  开始部署完整应用"
echo "========================================"
echo ""

################################################################################
# 第1步: 创建简化版 Web 应用（纯HTML + JavaScript）
################################################################################

echo "📱 创建 Web 前端..."

mkdir -p "$PROJECT_DIR/web"

# 创建主页 HTML
cat > "$PROJECT_DIR/web/index.html" << 'EOF'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>住院资料AI体检系统</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            padding: 20px;
        }

        .container {
            max-width: 900px;
            margin: 0 auto;
        }

        .header {
            text-align: center;
            color: white;
            margin-bottom: 40px;
        }

        .header h1 {
            font-size: 2.5rem;
            margin-bottom: 10px;
        }

        .header p {
            font-size: 1.1rem;
            opacity: 0.9;
        }

        .card {
            background: white;
            border-radius: 16px;
            padding: 30px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.3);
            margin-bottom: 20px;
        }

        .form-group {
            margin-bottom: 20px;
        }

        label {
            display: block;
            margin-bottom: 8px;
            font-weight: 600;
            color: #333;
        }

        input, textarea {
            width: 100%;
            padding: 12px;
            border: 2px solid #e0e0e0;
            border-radius: 8px;
            font-size: 16px;
            transition: border-color 0.3s;
        }

        input:focus, textarea:focus {
            outline: none;
            border-color: #667eea;
        }

        textarea {
            min-height: 100px;
            resize: vertical;
            font-family: inherit;
        }

        .btn {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            border: none;
            padding: 14px 32px;
            font-size: 16px;
            font-weight: 600;
            border-radius: 8px;
            cursor: pointer;
            width: 100%;
            transition: transform 0.2s, box-shadow 0.2s;
        }

        .btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 10px 20px rgba(102, 126, 234, 0.4);
        }

        .btn:disabled {
            opacity: 0.6;
            cursor: not-allowed;
        }

        .result {
            margin-top: 20px;
        }

        .result-item {
            padding: 16px;
            margin-bottom: 12px;
            border-radius: 8px;
            border-left: 4px solid #667eea;
        }

        .result-item.critical {
            background: #fee;
            border-left-color: #f44336;
        }

        .result-item.warning {
            background: #fff3cd;
            border-left-color: #ff9800;
        }

        .result-item.info {
            background: #e3f2fd;
            border-left-color: #2196f3;
        }

        .result-title {
            font-weight: 600;
            margin-bottom: 8px;
            display: flex;
            align-items: center;
            gap: 8px;
        }

        .badge {
            display: inline-block;
            padding: 2px 8px;
            border-radius: 4px;
            font-size: 12px;
            font-weight: 600;
        }

        .badge.critical {
            background: #f44336;
            color: white;
        }

        .badge.warning {
            background: #ff9800;
            color: white;
        }

        .badge.info {
            background: #2196f3;
            color: white;
        }

        .loading {
            text-align: center;
            padding: 20px;
            color: #666;
        }

        .spinner {
            border: 3px solid #f3f3f3;
            border-top: 3px solid #667eea;
            border-radius: 50%;
            width: 40px;
            height: 40px;
            animation: spin 1s linear infinite;
            margin: 0 auto 10px;
        }

        @keyframes spin {
            0% { transform: rotate(0deg); }
            100% { transform: rotate(360deg); }
        }

        .error {
            background: #fee;
            color: #c33;
            padding: 16px;
            border-radius: 8px;
            margin-top: 20px;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🏥 住院资料AI体检</h1>
            <p>智能分析医疗文书，发现潜在问题</p>
        </div>

        <div class="card">
            <h2 style="margin-bottom: 20px; color: #333;">输入患者信息</h2>

            <div class="form-group">
                <label for="diagnoses">诊断（多个诊断用逗号分隔）</label>
                <input type="text" id="diagnoses" placeholder="例如: 高血压, 胃溃疡" value="高血压, 胃溃疡">
            </div>

            <div class="form-group">
                <label for="medications">用药（多个药物用逗号分隔）</label>
                <input type="text" id="medications" placeholder="例如: 布洛芬, 氨氯地平" value="布洛芬, 氨氯地平">
            </div>

            <div class="form-group">
                <label for="labResults">检验结果（可选，格式：指标名=数值单位）</label>
                <textarea id="labResults" placeholder="例如：血压=150mmHg, 血糖=7.5mmol/L">血压=150mmHg</textarea>
            </div>

            <button class="btn" onclick="analyzeRecord()">
                开始AI分析
            </button>

            <div id="result"></div>
        </div>
    </div>

    <script>
        async function analyzeRecord() {
            const diagnoses = document.getElementById('diagnoses').value;
            const medications = document.getElementById('medications').value;
            const labResultsText = document.getElementById('labResults').value;

            const resultDiv = document.getElementById('result');
            resultDiv.innerHTML = '<div class="loading"><div class="spinner"></div><p>AI分析中...</p></div>';

            try {
                // 解析输入
                const diagnosesArray = diagnoses.split(',').map(d => d.trim()).filter(d => d);
                const medicationsArray = medications.split(',').map(m => ({name: m.trim()})).filter(m => m.name);

                // 解析检验结果
                const labResults = [];
                if (labResultsText) {
                    labResultsText.split(',').forEach(line => {
                        const match = line.trim().match(/(.+?)=(\d+\.?\d*)(.+)/);
                        if (match) {
                            labResults.push({
                                name: match[1].trim(),
                                value: parseFloat(match[2]),
                                unit: match[3].trim()
                            });
                        }
                    });
                }

                const data = {
                    diagnoses: diagnosesArray,
                    medications: medicationsArray,
                    labResults: labResults
                };

                // 调用 API
                const response = await fetch('/api/analyze', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify(data)
                });

                if (!response.ok) {
                    throw new Error('分析失败');
                }

                const result = await response.json();
                displayResults(result);

            } catch (error) {
                resultDiv.innerHTML = `<div class="error">❌ 错误: ${error.message}</div>`;
            }
        }

        function displayResults(data) {
            const resultDiv = document.getElementById('result');

            if (!data.hits || data.hits.length === 0) {
                resultDiv.innerHTML = '<div class="result"><p style="text-align: center; color: #666;">✅ 未发现明显问题</p></div>';
                return;
            }

            let html = '<div class="result"><h3 style="margin-bottom: 16px;">分析结果</h3>';

            data.hits.forEach(hit => {
                const severityClass = hit.severity.toLowerCase();
                html += `
                    <div class="result-item ${severityClass}">
                        <div class="result-title">
                            <span class="badge ${severityClass}">${hit.severity}</span>
                            <span>${hit.title}</span>
                        </div>
                        <p>${hit.description}</p>
                        ${hit.suggestion ? `<p style="margin-top: 8px;"><strong>建议:</strong> ${hit.suggestion}</p>` : ''}
                    </div>
                `;
            });

            if (data.communicationTemplate) {
                html += `
                    <div class="card" style="margin-top: 20px; background: #f5f5f5;">
                        <h4 style="margin-bottom: 12px;">💬 医生沟通话术</h4>
                        <p style="white-space: pre-line; line-height: 1.6;">${data.communicationTemplate}</p>
                    </div>
                `;
            }

            html += '</div>';
            resultDiv.innerHTML = html;
        }
    </script>
</body>
</html>
EOF

echo "✅ Web 前端创建完成"

################################################################################
# 第2步: 创建 API 服务（Node.js + Express）
################################################################################

echo "🔧 创建 API 服务..."

mkdir -p "$PROJECT_DIR/api"

# 创建 API 服务器
cat > "$PROJECT_DIR/api/server.js" << 'EOF'
const http = require('http');
const url = require('url');

console.log('========================================');
console.log('  医疗记录AI体检系统 - API服务');
console.log('========================================\n');

// 模拟规则引擎
function analyzeRecord(data) {
    const hits = [];

    // R1: 诊断-用药冲突
    if (data.diagnoses.includes('胃溃疡') &&
        data.medications.some(m => m.name.includes('布洛芬'))) {
        hits.push({
            ruleId: 'R1-DIAGNOSIS-DRUG-CONFLICT',
            severity: 'CRITICAL',
            title: '诊断-用药冲突',
            description: '诊断"胃溃疡"与用药"布洛芬"存在禁忌',
            suggestion: '建议与医生确认此用药是否适合该诊断,或考虑替代药物'
        });
    }

    // R3: 实验室指标异常
    if (data.labResults) {
        data.labResults.forEach(lab => {
            if (lab.name === '血压' && lab.value > 140) {
                hits.push({
                    ruleId: 'R3-LAB-ABNORMAL',
                    severity: 'WARNING',
                    title: '血压异常',
                    description: `血压: ${lab.value} ${lab.unit} (偏高)`,
                    suggestion: '建议与医生讨论血压管理方案'
                });
            }
        });
    }

    // R4: 必要会诊
    if (data.diagnoses.includes('高血压')) {
        hits.push({
            ruleId: 'R4-MISSING-CONSULTATION',
            severity: 'WARNING',
            title: '建议心内科会诊',
            description: '诊断"高血压"通常需要心内科会诊',
            suggestion: '建议与医生确认是否已进行心内科会诊'
        });
    }

    if (data.diagnoses.includes('胃溃疡')) {
        hits.push({
            ruleId: 'R4-MISSING-CONSULTATION',
            severity: 'WARNING',
            title: '建议消化内科会诊',
            description: '诊断"胃溃疡"通常需要消化内科会诊',
            suggestion: '建议与医生确认是否已进行消化内科会诊'
        });
    }

    // R5: 必要检查
    hits.push({
        ruleId: 'R5-MISSING-PROCEDURE',
        severity: 'INFO',
        title: '建议完善检查',
        description: '建议完善: 心电图、胃镜检查',
        suggestion: '建议与医生确认是否需要进一步检查'
    });

    return hits;
}

// 生成沟通话术
function generateCommunicationTemplate(diagnoses, concerns) {
    return `医生您好,

关于患者的住院治疗,我有一些问题想向您请教:

患者诊断为${diagnoses.join('、')},在查看出院资料时发现以下几点想和您确认:

${concerns.map((c, i) => `${i + 1}. ${c}`).join('\n')}

麻烦您在百忙之中解答一下,非常感谢!`;
}

// HTTP 服务器
const server = http.createServer((req, res) => {
    const parsedUrl = url.parse(req.url, true);

    // CORS
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type');

    if (req.method === 'OPTIONS') {
        res.writeHead(200);
        res.end();
        return;
    }

    // API: 分析记录
    if (parsedUrl.pathname === '/api/analyze' && req.method === 'POST') {
        let body = '';
        req.on('data', chunk => body += chunk);
        req.on('end', () => {
            try {
                const data = JSON.parse(body);
                console.log('📋 收到分析请求:', data);

                // 执行分析
                const hits = analyzeRecord(data);

                // 生成沟通话术
                const concerns = hits
                    .filter(h => h.severity !== 'INFO')
                    .map(h => h.title);

                const communicationTemplate = generateCommunicationTemplate(
                    data.diagnoses,
                    concerns
                );

                const result = {
                    hits: hits,
                    communicationTemplate: communicationTemplate,
                    summary: {
                        total: hits.length,
                        critical: hits.filter(h => h.severity === 'CRITICAL').length,
                        warning: hits.filter(h => h.severity === 'WARNING').length,
                        info: hits.filter(h => h.severity === 'INFO').length
                    }
                };

                console.log('✅ 分析完成, 发现', hits.length, '个问题');

                res.writeHead(200, { 'Content-Type': 'application/json; charset=utf-8' });
                res.end(JSON.stringify(result));

            } catch (error) {
                console.error('❌ 错误:', error.message);
                res.writeHead(500, { 'Content-Type': 'application/json' });
                res.end(JSON.stringify({ error: error.message }));
            }
        });
        return;
    }

    // 健康检查
    if (parsedUrl.pathname === '/api/health') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ status: 'ok', service: 'medical-record-ai-api' }));
        return;
    }

    // 404
    res.writeHead(404);
    res.end('Not Found');
});

const PORT = process.env.PORT || 3001;
server.listen(PORT, () => {
    console.log(`✅ API 服务启动成功!`);
    console.log(`🌐 监听端口: ${PORT}`);
    console.log(`📍 健康检查: http://localhost:${PORT}/api/health`);
    console.log(`📍 分析接口: http://localhost:${PORT}/api/analyze`);
    console.log('');
});
EOF

echo "✅ API 服务创建完成"

################################################################################
# 第3步: 创建 Nginx 配置
################################################################################

echo "🌐 创建 Nginx 配置..."

cat > "$PROJECT_DIR/nginx.conf" << 'EOF'
server {
    listen 8080;
    server_name _;

    # 静态文件
    location / {
        root /opt/medical-record-ai/web;
        index index.html;
        try_files $uri $uri/ /index.html;
    }

    # API 代理
    location /api/ {
        proxy_pass http://localhost:3001;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
EOF

echo "✅ Nginx 配置创建完成"

################################################################################
# 第4步: 创建启动脚本
################################################################################

echo "🚀 创建启动脚本..."

cat > "$PROJECT_DIR/start.sh" << 'EOF'
#!/bin/bash

PROJECT_DIR="/opt/medical-record-ai"
cd "$PROJECT_DIR"

echo "========================================"
echo "  启动医疗记录AI体检系统"
echo "========================================"
echo ""

# 启动 API 服务
echo "🔧 启动 API 服务..."
nohup node api/server.js > logs/api.log 2>&1 &
API_PID=$!
echo "✅ API 服务已启动 (PID: $API_PID)"

# 等待 API 启动
sleep 2

# 检查 Nginx 是否安装
if ! command -v nginx &> /dev/null; then
    echo "📦 安装 Nginx..."
    apt-get update -qq
    apt-get install -y nginx > /dev/null 2>&1
fi

# 配置 Nginx
echo "🌐 配置 Nginx..."
cp nginx.conf /etc/nginx/sites-available/medical-ai
ln -sf /etc/nginx/sites-available/medical-ai /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default

# 重启 Nginx
nginx -t && systemctl restart nginx

echo ""
echo "========================================"
echo "  ✅ 启动完成!"
echo "========================================"
echo ""
echo "🌐 访问地址:"
echo "   http://$(curl -s ifconfig.me):8080"
echo "   http://localhost:8080"
echo ""
echo "📊 服务状态:"
echo "   API: http://localhost:3001/api/health"
echo "   Web: http://localhost:8080"
echo ""
echo "📋 查看日志:"
echo "   tail -f logs/api.log"
echo ""
EOF

chmod +x "$PROJECT_DIR/start.sh"

echo "✅ 启动脚本创建完成"

################################################################################
# 第5步: 创建停止脚本
################################################################################

cat > "$PROJECT_DIR/stop.sh" << 'EOF'
#!/bin/bash

echo "🛑 停止服务..."

# 停止 API
pkill -f "node api/server.js"

# 停止 Nginx
systemctl stop nginx

echo "✅ 所有服务已停止"
EOF

chmod +x "$PROJECT_DIR/stop.sh"

################################################################################
# 完成
################################################################################

echo ""
echo "========================================"
echo "  ✅ 应用部署完成!"
echo "========================================"
echo ""
echo "🚀 启动服务:"
echo "   cd /opt/medical-record-ai"
echo "   ./start.sh"
echo ""
echo "🛑 停止服务:"
echo "   ./stop.sh"
echo ""
echo "📁 项目结构:"
echo "   /opt/medical-record-ai/"
echo "   ├── web/          # 前端文件"
echo "   ├── api/          # API 服务"
echo "   ├── nginx.conf    # Nginx 配置"
echo "   ├── start.sh      # 启动脚本"
echo "   └── stop.sh       # 停止脚本"
echo ""
