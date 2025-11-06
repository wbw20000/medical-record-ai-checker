import axios, { AxiosInstance } from 'axios';
import type { LLMConfig, LLMRequest, LLMResponse, QwenResponse } from '../types';
import { QwenResponseSchema } from '../types';

/**
 * 通义千问 API 客户端
 * 文档: https://help.aliyun.com/zh/dashscope/
 */
export class QwenClient {
  private client: AxiosInstance;
  private config: LLMConfig;

  constructor(config: LLMConfig) {
    this.config = {
      apiUrl: 'https://dashscope.aliyuncs.com/api/v1/services/aigc/text-generation/generation',
      model: 'qwen-plus',
      temperature: 0.7,
      maxTokens: 2000,
      topP: 0.8,
      ...config,
    };

    if (!this.config.apiKey) {
      throw new Error('Qwen API key is required');
    }

    this.client = axios.create({
      baseURL: this.config.apiUrl,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${this.config.apiKey}`,
        'X-DashScope-SSE': 'disable', // 禁用 SSE 流式输出
      },
      timeout: 60000, // 60 秒超时
    });
  }

  /**
   * 发送聊天请求
   */
  async chat(request: LLMRequest): Promise<LLMResponse> {
    const startTime = Date.now();

    try {
      const response = await this.client.post('', {
        model: this.config.model,
        input: {
          messages: request.messages.map(msg => ({
            role: msg.role,
            content: msg.content,
          })),
        },
        parameters: {
          result_format: 'message', // 使用消息格式
          temperature: request.temperature ?? this.config.temperature,
          max_tokens: request.maxTokens ?? this.config.maxTokens,
          top_p: request.topP ?? this.config.topP,
        },
      });

      const latencyMs = Date.now() - startTime;

      // 验证响应格式
      const validatedResponse = QwenResponseSchema.parse(response.data);

      // 提取响应内容
      let content = '';
      if (validatedResponse.output.choices && validatedResponse.output.choices.length > 0) {
        content = validatedResponse.output.choices[0].message.content;
      } else if (validatedResponse.output.text) {
        content = validatedResponse.output.text;
      }

      return {
        content,
        finishReason: validatedResponse.output.finish_reason,
        usage: validatedResponse.usage ? {
          promptTokens: validatedResponse.usage.input_tokens,
          completionTokens: validatedResponse.usage.output_tokens,
          totalTokens: validatedResponse.usage.total_tokens,
        } : undefined,
        latencyMs,
      };
    } catch (error) {
      if (axios.isAxiosError(error)) {
        const errorMsg = error.response?.data?.message || error.message;
        throw new Error(`Qwen API error: ${errorMsg}`);
      }
      throw error;
    }
  }

  /**
   * 测试 API 连接
   */
  async testConnection(): Promise<boolean> {
    try {
      await this.chat({
        messages: [
          { role: 'user', content: '你好' },
        ],
        maxTokens: 10,
      });
      return true;
    } catch (error) {
      console.error('Qwen API connection test failed:', error);
      return false;
    }
  }
}
