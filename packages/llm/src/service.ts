import { QwenClient } from './providers/qwen';
import type { LLMConfig, LLMRequest, LLMResponse } from './types';
import * as prompts from './prompts';

/**
 * LLM 服务
 * 支持规则+LLM混合模式
 */
export class LLMService {
  private client: QwenClient | null = null;
  private config: LLMConfig;
  private mode: 'rules-only' | 'rules-plus-llm' = 'rules-plus-llm';

  constructor(config: LLMConfig) {
    this.config = config;

    if (config.provider === 'qwen-plus') {
      this.client = new QwenClient(config);
    }
  }

  /**
   * 设置运行模式
   */
  setMode(mode: 'rules-only' | 'rules-plus-llm') {
    this.mode = mode;
  }

  /**
   * 获取当前模式
   */
  getMode(): 'rules-only' | 'rules-plus-llm' {
    return this.mode;
  }

  /**
   * 生成诊断用药冲突分析
   */
  async analyzeDiagnosisDrugConflict(
    diagnoses: string[],
    medications: string[],
    ruleHits: string
  ): Promise<string> {
    if (this.mode === 'rules-only' || !this.client) {
      return ruleHits; // 仅返回规则结果
    }

    const messages = prompts.createDiagnosisDrugAnalysisPrompt(
      diagnoses,
      medications,
      ruleHits
    );

    const response = await this.chat({ messages });
    return response.content;
  }

  /**
   * 生成遗漏检查分析
   */
  async analyzeMissingChecks(
    diagnoses: string[],
    existingChecks: string[],
    missingChecks: string[]
  ): Promise<string> {
    if (this.mode === 'rules-only' || !this.client) {
      return `建议与医生确认以下检查:\n${missingChecks.join('\n')}`;
    }

    const messages = prompts.createMissingCheckAnalysisPrompt(
      diagnoses,
      existingChecks,
      missingChecks
    );

    const response = await this.chat({ messages });
    return response.content;
  }

  /**
   * 生成医生沟通话术
   */
  async generateCommunicationTemplate(patientInfo: {
    diagnoses: string[];
    concerns: string[];
  }): Promise<string> {
    if (this.mode === 'rules-only' || !this.client) {
      return `医生您好,关于患者的诊断,我想了解以下问题:\n${patientInfo.concerns.join('\n')}`;
    }

    const messages = prompts.createCommunicationTemplatePrompt(patientInfo);

    const response = await this.chat({ messages });
    return response.content;
  }

  /**
   * 完整医疗记录分析(利用 Qwen-Plus 的大上下文)
   */
  async analyzeFullRecord(fullRecordText: string): Promise<any> {
    if (!this.client) {
      throw new Error('LLM client not initialized');
    }

    const messages = prompts.createFullRecordAnalysisPrompt(fullRecordText);

    const response = await this.chat({
      messages,
      maxTokens: 4000, // 分析报告可能较长
    });

    try {
      // 提取 JSON 内容
      const jsonMatch = response.content.match(/```json\n([\s\S]*?)\n```/);
      if (jsonMatch) {
        return JSON.parse(jsonMatch[1]);
      }
      return JSON.parse(response.content);
    } catch (error) {
      console.error('Failed to parse LLM JSON response:', error);
      throw new Error('LLM returned invalid JSON format');
    }
  }

  /**
   * 生成风险解释
   */
  async explainRisk(riskTitle: string, technicalDescription: string): Promise<string> {
    if (this.mode === 'rules-only' || !this.client) {
      return technicalDescription;
    }

    const messages = prompts.createRiskExplanationPrompt(riskTitle, technicalDescription);

    const response = await this.chat({ messages, maxTokens: 500 });
    return response.content;
  }

  /**
   * 通用聊天接口
   */
  async chat(request: LLMRequest): Promise<LLMResponse> {
    if (!this.client) {
      throw new Error('LLM client not initialized');
    }

    return this.client.chat(request);
  }

  /**
   * 测试连接
   */
  async testConnection(): Promise<boolean> {
    if (!this.client) {
      return false;
    }

    return this.client.testConnection();
  }
}

/**
 * 创建 LLM 服务实例
 */
export function createLLMService(config: LLMConfig): LLMService {
  return new LLMService(config);
}
