import type {
  DiagnosisTerm,
  Drug,
  LabThreshold,
  ChecklistItem,
  RuleHit,
} from './schemas';
import { RuleLoader } from './loader';

/**
 * 医疗记录数据结构
 */
export interface MedicalRecord {
  diagnoses: string[];
  medications: Array<{ name: string; dosage?: string }>;
  labResults?: Array<{ name: string; value: number; unit: string }>;
  procedures?: string[];
  consultations?: string[];
  patientInfo?: {
    age?: number;
    gender?: 'male' | 'female' | 'other';
  };
}

/**
 * 规则引擎
 */
export class RuleEngine {
  private loader: RuleLoader;

  constructor(loader: RuleLoader) {
    this.loader = loader;
  }

  /**
   * 执行所有规则检查
   */
  async executeAllRules(record: MedicalRecord): Promise<RuleHit[]> {
    const hits: RuleHit[] = [];

    // R1: 诊断-用药冲突检查
    hits.push(...this.checkDiagnosisMedicationConflicts(record));

    // R2: 用药相互作用检查
    hits.push(...this.checkDrugInteractions(record));

    // R3: 实验室指标异常检查
    hits.push(...this.checkLabAbnormalities(record));

    // R4: 必要会诊缺失检查
    hits.push(...this.checkMissingConsultations(record));

    // R5: 必要检查缺失检查
    hits.push(...this.checkMissingProcedures(record));

    return hits;
  }

  /**
   * R1: 诊断-用药冲突检查
   * 检查诊断与用药是否存在明显对冲
   */
  private checkDiagnosisMedicationConflicts(record: MedicalRecord): RuleHit[] {
    const hits: RuleHit[] = [];
    const diagnosisRules = this.loader.loadDiagnosisRules();
    const drugRules = this.loader.loadDrugRules();

    // 匹配诊断术语
    const matchedDiagnoses = this.matchDiagnoses(record.diagnoses, diagnosisRules.terms);

    // 匹配用药
    const matchedDrugs = this.matchDrugs(
      record.medications.map(m => m.name),
      drugRules.drugs
    );

    // 检查每个诊断的禁忌用药
    for (const diagnosis of matchedDiagnoses) {
      if (!diagnosis.contraindications) continue;

      for (const drug of matchedDrugs) {
        // 检查药物是否在禁忌列表中
        const isContraindicated = diagnosis.contraindications.some(
          ci => ci === drug.id || ci === drug.class
        );

        if (isContraindicated) {
          hits.push({
            ruleId: 'R1-DIAGNOSIS-DRUG-CONFLICT',
            ruleVersion: diagnosisRules.version,
            severity: 'CRITICAL',
            category: 'SAFETY',
            title: '诊断-用药冲突',
            description: `诊断"${diagnosis.name}"与用药"${drug.name}"存在禁忌`,
            suggestion: `建议与医生确认此用药是否适合该诊断,或考虑替代药物`,
            metadata: {
              diagnosis: diagnosis.name,
              drug: drug.name,
              drugClass: drug.class,
            },
          });
        }
      }
    }

    // 检查用药适应症是否匹配诊断
    for (const drug of matchedDrugs) {
      const hasMatchingIndication = matchedDiagnoses.some(diagnosis =>
        drug.indications.some(indication =>
          diagnosis.name.includes(indication) ||
          diagnosis.category.includes(indication)
        )
      );

      if (!hasMatchingIndication && drug.indications.length > 0) {
        hits.push({
          ruleId: 'R1-DRUG-NO-INDICATION',
          ruleVersion: drugRules.version,
          severity: 'WARNING',
          category: 'APPROPRIATENESS',
          title: '用药无明确适应症',
          description: `用药"${drug.name}"在现有诊断中未找到明确适应症`,
          suggestion: `建议与医生确认此药物的使用目的`,
          metadata: {
            drug: drug.name,
            expectedIndications: drug.indications,
          },
        });
      }
    }

    return hits;
  }

  /**
   * R2: 用药相互作用检查
   */
  private checkDrugInteractions(record: MedicalRecord): RuleHit[] {
    const hits: RuleHit[] = [];
    const drugRules = this.loader.loadDrugRules();
    const matchedDrugs = this.matchDrugs(
      record.medications.map(m => m.name),
      drugRules.drugs
    );

    // 检查药物间相互作用
    for (let i = 0; i < matchedDrugs.length; i++) {
      const drugA = matchedDrugs[i];
      if (!drugA.interactions) continue;

      for (let j = i + 1; j < matchedDrugs.length; j++) {
        const drugB = matchedDrugs[j];

        // 检查是否存在相互作用
        const hasInteraction = drugA.interactions.some(
          interaction => interaction === drugB.id || interaction === drugB.class
        );

        if (hasInteraction) {
          hits.push({
            ruleId: 'R2-DRUG-INTERACTION',
            ruleVersion: drugRules.version,
            severity: 'WARNING',
            category: 'SAFETY',
            title: '药物相互作用',
            description: `"${drugA.name}"与"${drugB.name}"可能存在药物相互作用`,
            suggestion: `建议与医生确认这些药物同时使用的安全性`,
            metadata: {
              drugA: drugA.name,
              drugB: drugB.name,
            },
          });
        }
      }
    }

    return hits;
  }

  /**
   * R3: 实验室指标异常检查
   */
  private checkLabAbnormalities(record: MedicalRecord): RuleHit[] {
    const hits: RuleHit[] = [];
    if (!record.labResults) return hits;

    const labRules = this.loader.loadLabThresholdRules();

    for (const labResult of record.labResults) {
      // 匹配实验室指标
      const threshold = labRules.thresholds.find(
        t => t.name === labResult.name && t.unit === labResult.unit
      );

      if (!threshold) continue;

      const value = labResult.value;
      let status: 'low' | 'normal' | 'high' | 'critical' = 'normal';
      let interpretation = threshold.interpretation.normal;

      // 判断是否在正常范围
      if (threshold.normalRange.min !== undefined && value < threshold.normalRange.min) {
        status = 'low';
        interpretation = threshold.interpretation.low || '偏低';
      } else if (threshold.normalRange.max !== undefined && value > threshold.normalRange.max) {
        status = 'high';
        interpretation = threshold.interpretation.high || '偏高';
      }

      // 判断是否达到危急值
      if (threshold.criticalRange) {
        if (
          (threshold.criticalRange.min !== undefined && value < threshold.criticalRange.min) ||
          (threshold.criticalRange.max !== undefined && value > threshold.criticalRange.max)
        ) {
          status = 'critical';
        }
      }

      // 异常则记录
      if (status !== 'normal') {
        hits.push({
          ruleId: 'R3-LAB-ABNORMAL',
          ruleVersion: labRules.version,
          severity: status === 'critical' ? 'CRITICAL' : 'WARNING',
          category: 'LAB_RESULT',
          title: `${labResult.name}异常`,
          description: `${labResult.name}: ${value} ${labResult.unit} (${interpretation})`,
          suggestion:
            status === 'critical'
              ? `此为危急值,建议立即与医生沟通`
              : `建议与医生讨论此指标的意义及后续处理`,
          metadata: {
            labName: labResult.name,
            value: value,
            unit: labResult.unit,
            status: status,
            normalRange: threshold.normalRange,
          },
        });
      }
    }

    return hits;
  }

  /**
   * R4: 必要会诊缺失检查
   */
  private checkMissingConsultations(record: MedicalRecord): RuleHit[] {
    const hits: RuleHit[] = [];
    const diagnosisRules = this.loader.loadDiagnosisRules();
    const matchedDiagnoses = this.matchDiagnoses(record.diagnoses, diagnosisRules.terms);

    const existingConsultations = new Set(
      (record.consultations || []).map(c => c.toLowerCase())
    );

    for (const diagnosis of matchedDiagnoses) {
      if (!diagnosis.requiresConsultation) continue;

      for (const requiredConsult of diagnosis.requiresConsultation) {
        if (!existingConsultations.has(requiredConsult.toLowerCase())) {
          hits.push({
            ruleId: 'R4-MISSING-CONSULTATION',
            ruleVersion: diagnosisRules.version,
            severity: diagnosis.severity === 'critical' ? 'CRITICAL' : 'WARNING',
            category: 'COMPLETENESS',
            title: '缺少必要会诊',
            description: `诊断"${diagnosis.name}"通常需要${requiredConsult}会诊,但文书中未见记录`,
            suggestion: `建议与医生确认是否已进行${requiredConsult}会诊,如未进行是否需要安排`,
            metadata: {
              diagnosis: diagnosis.name,
              missingConsultation: requiredConsult,
            },
          });
        }
      }
    }

    return hits;
  }

  /**
   * R5: 必要检查/评估缺失检查
   */
  private checkMissingProcedures(record: MedicalRecord): RuleHit[] {
    const hits: RuleHit[] = [];
    const checklistRules = this.loader.loadChecklistRules();
    const matchedDiagnoses = this.matchDiagnoses(
      record.diagnoses,
      this.loader.loadDiagnosisRules().terms
    );

    const existingProcedures = new Set(
      (record.procedures || []).map(p => p.toLowerCase())
    );

    // 获取所有相关的诊断类别
    const diagnosisCategories = new Set(matchedDiagnoses.map(d => d.category));
    const diagnosisNames = new Set(matchedDiagnoses.map(d => d.name));

    for (const item of checklistRules.items) {
      // 检查是否适用于当前诊断
      const isRequired = item.requiredFor.some(
        req => diagnosisCategories.has(req) || diagnosisNames.has(req)
      );

      if (!isRequired) continue;

      // 检查是否已完成
      const isCompleted = existingProcedures.has(item.name.toLowerCase());

      if (!isCompleted && item.priority !== 'optional') {
        hits.push({
          ruleId: 'R5-MISSING-PROCEDURE',
          ruleVersion: checklistRules.version,
          severity: item.priority === 'required' ? 'WARNING' : 'INFO',
          category: 'COMPLETENESS',
          title: '缺少必要检查/评估',
          description: `${item.description},但文书中未见记录`,
          suggestion: `建议与医生确认是否已进行"${item.name}"${item.rationale ? `,原因: ${item.rationale}` : ''}`,
          metadata: {
            checklistItem: item.name,
            category: item.category,
            priority: item.priority,
          },
        });
      }
    }

    return hits;
  }

  /**
   * 匹配诊断术语
   */
  private matchDiagnoses(diagnoses: string[], terms: DiagnosisTerm[]): DiagnosisTerm[] {
    const matched: DiagnosisTerm[] = [];

    for (const diagnosis of diagnoses) {
      const normalizedDiagnosis = diagnosis.toLowerCase();

      for (const term of terms) {
        const matchesName = term.name.toLowerCase() === normalizedDiagnosis;
        const matchesAlias = term.aliases?.some(
          alias => alias.toLowerCase() === normalizedDiagnosis
        );
        const containsName = normalizedDiagnosis.includes(term.name.toLowerCase());

        if (matchesName || matchesAlias || containsName) {
          matched.push(term);
          break;
        }
      }
    }

    return matched;
  }

  /**
   * 匹配药物
   */
  private matchDrugs(medications: string[], drugs: Drug[]): Drug[] {
    const matched: Drug[] = [];

    for (const medication of medications) {
      const normalizedMed = medication.toLowerCase();

      for (const drug of drugs) {
        const matchesName = drug.name.toLowerCase() === normalizedMed;
        const matchesAlias = drug.aliases?.some(
          alias => alias.toLowerCase() === normalizedMed
        );
        const containsName = normalizedMed.includes(drug.name.toLowerCase());

        if (matchesName || matchesAlias || containsName) {
          matched.push(drug);
          break;
        }
      }
    }

    return matched;
  }
}
