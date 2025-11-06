import { z } from 'zod';

// 诊断术语规则 Schema
export const DiagnosisTermSchema = z.object({
  id: z.string(),
  name: z.string(),
  aliases: z.array(z.string()).optional(),
  category: z.string(),
  severity: z.enum(['critical', 'warning', 'info']),
  requiresConsultation: z.array(z.string()).optional(),
  contraindications: z.array(z.string()).optional(),
  metadata: z.record(z.any()).optional(),
});

export const DiagnosisRulesSchema = z.object({
  version: z.string(),
  terms: z.array(DiagnosisTermSchema),
});

// 药物分类规则 Schema
export const DrugSchema = z.object({
  id: z.string(),
  name: z.string(),
  aliases: z.array(z.string()).optional(),
  class: z.string(),
  subclass: z.string().optional(),
  indications: z.array(z.string()),
  contraindications: z.array(z.string()).optional(),
  interactions: z.array(z.string()).optional(),
  metadata: z.record(z.any()).optional(),
});

export const DrugRulesSchema = z.object({
  version: z.string(),
  drugs: z.array(DrugSchema),
});

// 实验室指标阈值规则 Schema
export const LabThresholdSchema = z.object({
  id: z.string(),
  name: z.string(),
  unit: z.string(),
  normalRange: z.object({
    min: z.number().optional(),
    max: z.number().optional(),
  }),
  criticalRange: z.object({
    min: z.number().optional(),
    max: z.number().optional(),
  }).optional(),
  gender: z.enum(['male', 'female', 'all']).optional(),
  ageGroup: z.string().optional(),
  interpretation: z.object({
    low: z.string().optional(),
    normal: z.string(),
    high: z.string().optional(),
  }),
});

export const LabThresholdRulesSchema = z.object({
  version: z.string(),
  thresholds: z.array(LabThresholdSchema),
});

// 检查清单规则 Schema
export const ChecklistItemSchema = z.object({
  id: z.string(),
  name: z.string(),
  category: z.string(),
  requiredFor: z.array(z.string()), // 诊断或条件
  priority: z.enum(['required', 'recommended', 'optional']),
  description: z.string(),
  rationale: z.string().optional(),
});

export const ChecklistRulesSchema = z.object({
  version: z.string(),
  items: z.array(ChecklistItemSchema),
});

// 组合所有规则类型
export type DiagnosisTerm = z.infer<typeof DiagnosisTermSchema>;
export type DiagnosisRules = z.infer<typeof DiagnosisRulesSchema>;
export type Drug = z.infer<typeof DrugSchema>;
export type DrugRules = z.infer<typeof DrugRulesSchema>;
export type LabThreshold = z.infer<typeof LabThresholdSchema>;
export type LabThresholdRules = z.infer<typeof LabThresholdRulesSchema>;
export type ChecklistItem = z.infer<typeof ChecklistItemSchema>;
export type ChecklistRules = z.infer<typeof ChecklistRulesSchema>;

// 规则命中结果
export const RuleHitSchema = z.object({
  ruleId: z.string(),
  ruleVersion: z.string(),
  severity: z.enum(['CRITICAL', 'WARNING', 'INFO']),
  category: z.string(),
  title: z.string(),
  description: z.string(),
  suggestion: z.string().optional(),
  metadata: z.record(z.any()).optional(),
});

export type RuleHit = z.infer<typeof RuleHitSchema>;
