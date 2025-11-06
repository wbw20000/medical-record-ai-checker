import type { ChatMessage } from './types';

/**
 * 提示词模板
 */

/**
 * 系统提示词 - 医疗记录分析专家
 */
export const SYSTEM_PROMPT = `你是一位专业的医疗记录分析助手,擅长帮助患者家属理解医疗文书,发现潜在问题,并生成与医生沟通的话术。

你的职责:
1. 仔细分析患者的出院记录、检查报告和用药清单
2. 识别诊断与用药之间的潜在冲突
3. 发现可能遗漏的必要检查或会诊
4. 将专业医疗术语翻译成患者家属能理解的语言
5. 生成礼貌、专业且有效的医生沟通话术

重要原则:
- 保持专业和谨慎,不做诊断或治疗建议
- 所有发现都以"建议与医生确认"的方式呈现
- 使用通俗易懂的语言,避免过度专业化
- 尊重医生的专业判断,沟通话术要礼貌得体`;

/**
 * 生成诊断用药冲突分析提示词
 */
export function createDiagnosisDrugAnalysisPrompt(
  diagnoses: string[],
  medications: string[],
  ruleHits: string
): ChatMessage[] {
  return [
    { role: 'system', content: SYSTEM_PROMPT },
    {
      role: 'user',
      content: `请分析以下医疗信息中的诊断与用药关系:

**诊断列表:**
${diagnoses.map((d, i) => `${i + 1}. ${d}`).join('\n')}

**用药列表:**
${medications.map((m, i) => `${i + 1}. ${m}`).join('\n')}

**规则引擎发现的问题:**
${ruleHits}

请用通俗易懂的语言解释:
1. 这些用药与诊断的对应关系是否合理
2. 是否存在需要特别注意的地方
3. 患者家属应该向医生确认哪些问题

回答要简洁明了,3-5句话即可。`,
    },
  ];
}

/**
 * 生成遗漏检查分析提示词
 */
export function createMissingCheckAnalysisPrompt(
  diagnoses: string[],
  existingChecks: string[],
  missingChecks: string[]
): ChatMessage[] {
  return [
    { role: 'system', content: SYSTEM_PROMPT },
    {
      role: 'user',
      content: `请分析以下患者的检查完整性:

**诊断:**
${diagnoses.map((d, i) => `${i + 1}. ${d}`).join('\n')}

**已完成的检查:**
${existingChecks.length > 0 ? existingChecks.map((c, i) => `${i + 1}. ${c}`).join('\n') : '(暂无记录)'}

**可能遗漏的检查:**
${missingChecks.map((c, i) => `${i + 1}. ${c}`).join('\n')}

请用通俗易懂的语言说明:
1. 为什么这些检查对于患者的诊断很重要
2. 遗漏这些检查可能有什么影响
3. 如何向医生询问这些检查的情况

回答要简洁,重点突出,3-5句话。`,
    },
  ];
}

/**
 * 生成医生沟通话术提示词
 */
export function createCommunicationTemplatePrompt(
  patientInfo: {
    diagnoses: string[];
    concerns: string[];
  }
): ChatMessage[] {
  return [
    { role: 'system', content: SYSTEM_PROMPT },
    {
      role: 'user',
      content: `请为以下情况生成一段与医生沟通的话术模板:

**患者诊断:**
${patientInfo.diagnoses.map((d, i) => `${i + 1}. ${d}`).join('\n')}

**需要向医生确认的问题:**
${patientInfo.concerns.map((c, i) => `${i + 1}. ${c}`).join('\n')}

请生成一段礼貌、专业、易于使用的沟通话术,要求:
1. 表达对医生的尊重和感谢
2. 清晰说明家属的疑问和担心
3. 请求医生的专业解答和建议
4. 语气诚恳,不质疑医生的专业判断
5. 200字左右,分段呈现

直接输出话术内容即可,不需要前缀说明。`,
    },
  ];
}

/**
 * 生成完整医疗记录分析提示词(适用于 Qwen-Plus 的大上下文)
 */
export function createFullRecordAnalysisPrompt(
  fullRecordText: string
): ChatMessage[] {
  return [
    { role: 'system', content: SYSTEM_PROMPT },
    {
      role: 'user',
      content: `我将提供完整的出院医疗记录,请你全面分析并生成"住院资料AI体检报告"。

**完整医疗记录:**
${fullRecordText}

请按照以下结构输出JSON格式的分析结果:

\`\`\`json
{
  "summary": {
    "mainDiagnosis": "主要诊断",
    "hospitalDays": "住院天数",
    "overallRiskLevel": "high/medium/low"
  },
  "safetyIssues": [
    {
      "title": "问题标题",
      "description": "详细描述",
      "severity": "critical/warning/info",
      "suggestion": "建议"
    }
  ],
  "missingItems": [
    {
      "category": "检查/会诊/评估",
      "item": "具体项目",
      "rationale": "为什么需要",
      "priority": "required/recommended"
    }
  ],
  "communicationTemplate": "与医生沟通的话术模板(200字左右)"
}
\`\`\`

重点关注:
1. 诊断与用药是否存在明显冲突
2. 常规应做的检查是否遗漏
3. 实验室指标是否异常
4. 用药剂量和频次是否合理

直接输出 JSON 即可,不要有其他说明文字。`,
    },
  ];
}

/**
 * 生成风险解释提示词
 */
export function createRiskExplanationPrompt(
  riskTitle: string,
  technicalDescription: string
): ChatMessage[] {
  return [
    { role: 'system', content: SYSTEM_PROMPT },
    {
      role: 'user',
      content: `请用通俗易懂的语言解释以下医疗风险:

**风险标题:** ${riskTitle}

**技术描述:** ${technicalDescription}

请用2-3句话说明:
1. 这个问题是什么意思
2. 为什么需要关注
3. 建议如何处理

使用日常用语,避免医学术语。`,
    },
  ];
}
