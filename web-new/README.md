# 住院资料AI体检系统 - 输入模块

## 功能特性

### 📸 文件上传
- 支持图片、PDF格式
- AI自动OCR识别
- 智能提取诊断、用药、检验结果

### ✍️ 手动输入
- 分段式表单输入
- 实时数据验证
- 智能格式化

### ✅ 确认页面
- 展示识别结果
- 支持逐项编辑
- 免责声明提示
- 一键进入分析

## 技术栈

- **框架**: Next.js 14 (App Router)
- **语言**: TypeScript
- **样式**: Tailwind CSS
- **图标**: Lucide React
- **UI风格**: Google Material Design

## 开发命令

```bash
# 安装依赖
npm install

# 启动开发服务器
npm run dev

# 构建生产版本
npm run build

# 启动生产服务器
npm start
```

## 项目结构

```
web-new/
├── app/
│   ├── api/upload/       # 文件上传API
│   ├── globals.css       # 全局样式
│   ├── layout.tsx        # 根布局
│   └── page.tsx          # 首页
├── components/
│   ├── FileUpload.tsx    # 文件上传组件
│   ├── TextInput.tsx     # 文本输入组件
│   └── ResultReview.tsx  # 结果确认组件
├── next.config.js
├── tailwind.config.ts
└── tsconfig.json
```

## 使用流程

1. **选择输入方式**
   - 上传文件（图片/PDF）
   - 或手动输入

2. **AI识别**
   - 自动提取信息
   - 格式化数据

3. **确认结果**
   - 查看识别内容
   - 编辑修正

4. **开始分析**
   - 提交进行分析
   - 获取AI建议

## 页面预览

### 输入页面
- Google风格设计
- 清晰的步骤指引
- 响应式布局

### 确认页面
- 卡片式信息展示
- 绿色勾选标记
- 逐项编辑功能

## 注意事项

- 本系统仅作沟通参考
- 不构成医疗诊断
- 请以医生意见为准
