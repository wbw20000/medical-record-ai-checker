import { z } from 'zod';

/**
 * LLM 提供商
 */
export type LLMProvider = 'qwen-plus' | 'local';

/**
 * LLM 配置
 */
export interface LLMConfig {
  provider: LLMProvider;
  apiKey?: string;
  apiUrl?: string;
  model?: string;
  temperature?: number;
  maxTokens?: number;
  topP?: number;
}

/**
 * 对话消息
 */
export interface ChatMessage {
  role: 'system' | 'user' | 'assistant';
  content: string;
}

/**
 * LLM 请求
 */
export interface LLMRequest {
  messages: ChatMessage[];
  temperature?: number;
  maxTokens?: number;
  topP?: number;
  stream?: boolean;
}

/**
 * LLM 响应
 */
export interface LLMResponse {
  content: string;
  finishReason: string;
  usage?: {
    promptTokens: number;
    completionTokens: number;
    totalTokens: number;
  };
  latencyMs?: number;
}

/**
 * 通义千问 API 响应格式
 */
export const QwenResponseSchema = z.object({
  output: z.object({
    text: z.string().optional(),
    finish_reason: z.string(),
    choices: z.array(z.object({
      message: z.object({
        role: z.string(),
        content: z.string(),
      }),
      finish_reason: z.string(),
    })).optional(),
  }),
  usage: z.object({
    input_tokens: z.number(),
    output_tokens: z.number(),
    total_tokens: z.number(),
  }).optional(),
  request_id: z.string().optional(),
});

export type QwenResponse = z.infer<typeof QwenResponseSchema>;
