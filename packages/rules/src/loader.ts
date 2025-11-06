import fs from 'fs';
import path from 'path';
import YAML from 'yaml';
import {
  DiagnosisRulesSchema,
  DrugRulesSchema,
  LabThresholdRulesSchema,
  ChecklistRulesSchema,
  type DiagnosisRules,
  type DrugRules,
  type LabThresholdRules,
  type ChecklistRules,
} from './schemas';

export class RuleLoader {
  private configDir: string;
  private cache: Map<string, any> = new Map();
  private watchMode: boolean = false;

  constructor(configDir: string, watchMode: boolean = false) {
    this.configDir = configDir;
    this.watchMode = watchMode;
  }

  /**
   * 加载诊断规则
   */
  loadDiagnosisRules(): DiagnosisRules {
    return this.loadAndValidate<DiagnosisRules>(
      'diagnosis_terms.yml',
      DiagnosisRulesSchema
    );
  }

  /**
   * 加载药物规则
   */
  loadDrugRules(): DrugRules {
    return this.loadAndValidate<DrugRules>(
      'drug_classes.yml',
      DrugRulesSchema
    );
  }

  /**
   * 加载实验室指标规则
   */
  loadLabThresholdRules(): LabThresholdRules {
    return this.loadAndValidate<LabThresholdRules>(
      'lab_threshold.yml',
      LabThresholdRulesSchema
    );
  }

  /**
   * 加载检查清单规则
   */
  loadChecklistRules(): ChecklistRules {
    return this.loadAndValidate<ChecklistRules>(
      'checklist.yml',
      ChecklistRulesSchema
    );
  }

  /**
   * 加载并验证 YAML 配置
   */
  private loadAndValidate<T>(filename: string, schema: any): T {
    const cacheKey = filename;

    // 检查缓存
    if (this.cache.has(cacheKey)) {
      return this.cache.get(cacheKey);
    }

    const filePath = path.join(this.configDir, filename);

    // 检查文件是否存在
    if (!fs.existsSync(filePath)) {
      throw new Error(`Rule file not found: ${filePath}`);
    }

    // 读取并解析 YAML
    const fileContent = fs.readFileSync(filePath, 'utf-8');
    const parsedYaml = YAML.parse(fileContent);

    // Zod 验证
    const result = schema.safeParse(parsedYaml);

    if (!result.success) {
      throw new Error(
        `Invalid rule file ${filename}: ${result.error.message}`
      );
    }

    // 缓存结果
    this.cache.set(cacheKey, result.data);

    // 监听文件变化(开发模式)
    if (this.watchMode) {
      this.watchFile(filePath, cacheKey);
    }

    return result.data;
  }

  /**
   * 监听文件变化
   */
  private watchFile(filePath: string, cacheKey: string) {
    fs.watch(filePath, (eventType) => {
      if (eventType === 'change') {
        console.log(`Rule file changed: ${filePath}, clearing cache...`);
        this.cache.delete(cacheKey);
      }
    });
  }

  /**
   * 清空缓存
   */
  clearCache() {
    this.cache.clear();
  }

  /**
   * 获取所有规则
   */
  loadAllRules() {
    return {
      diagnosis: this.loadDiagnosisRules(),
      drugs: this.loadDrugRules(),
      labThresholds: this.loadLabThresholdRules(),
      checklist: this.loadChecklistRules(),
    };
  }
}

// 单例导出
let defaultLoader: RuleLoader | null = null;

export function initializeRuleLoader(configDir: string, watchMode: boolean = false) {
  defaultLoader = new RuleLoader(configDir, watchMode);
  return defaultLoader;
}

export function getRuleLoader(): RuleLoader {
  if (!defaultLoader) {
    throw new Error('RuleLoader not initialized. Call initializeRuleLoader first.');
  }
  return defaultLoader;
}
