'use client';

import { useState } from 'react';
import { FileText, Loader2 } from 'lucide-react';

interface TextInputProps {
  onNext: (data: any) => void;
}

export default function TextInput({ onNext }: TextInputProps) {
  const [diagnoses, setDiagnoses] = useState('');
  const [medications, setMedications] = useState('');
  const [labResults, setLabResults] = useState('');
  const [imagingReports, setImagingReports] = useState('');
  const [processing, setProcessing] = useState(false);

  const handleSubmit = async () => {
    setProcessing(true);

    // 模拟AI识别和处理
    await new Promise(resolve => setTimeout(resolve, 1500));

    const result = {
      diagnoses: diagnoses.split('\n').filter(d => d.trim()),
      medications: medications.split('\n').map(m => {
        const parts = m.trim().split(/\s+/);
        return {
          name: parts[0],
          dose: parts[1] || '',
          frequency: parts[2] || ''
        };
      }),
      labResults: labResults.split('\n').map(l => {
        const match = l.match(/(.+?)\s*[:：]\s*(\d+\.?\d*)\s*(.+)/);
        return match ? {
          name: match[1].trim(),
          value: match[2],
          unit: match[3].trim()
        } : null;
      }).filter(Boolean),
      imagingReports,
      rawInput: {
        diagnoses,
        medications,
        labResults,
        imagingReports
      }
    };

    onNext(result);
  };

  const isValid = diagnoses.trim() || medications.trim() || labResults.trim() || imagingReports.trim();

  return (
    <div className="bg-white rounded-lg shadow-sm p-8">
      <div className="flex items-center mb-6">
        <FileText className="h-6 w-6 text-blue-600 mr-3" />
        <h2 className="text-xl font-medium text-gray-900">手动输入信息</h2>
      </div>

      <div className="space-y-6">
        <div>
          <label className="block text-sm font-medium text-gray-700 mb-2">
            诊断信息
          </label>
          <textarea
            value={diagnoses}
            onChange={(e) => setDiagnoses(e.target.value)}
            placeholder="例如：&#10;急性缺血性脑卒中&#10;高血压3级&#10;2型糖尿病"
            className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent resize-none"
            rows={3}
          />
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700 mb-2">
            用药信息
          </label>
          <textarea
            value={medications}
            onChange={(e) => setMedications(e.target.value)}
            placeholder="例如：&#10;阿司匹林 100mg qd&#10;阿托伐他汀 40mg qn&#10;二甲双胍 500mg bid"
            className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent resize-none"
            rows={3}
          />
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700 mb-2">
            检验结果
          </label>
          <textarea
            value={labResults}
            onChange={(e) => setLabResults(e.target.value)}
            placeholder="例如：&#10;肌酐：165 μmol/L&#10;INR：1.0&#10;血糖：7.5 mmol/L"
            className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent resize-none"
            rows={3}
          />
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700 mb-2">
            影像报告
          </label>
          <textarea
            value={imagingReports}
            onChange={(e) => setImagingReports(e.target.value)}
            placeholder="粘贴CT、MRI等影像报告内容..."
            className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent resize-none"
            rows={3}
          />
        </div>
      </div>

      <button
        onClick={handleSubmit}
        disabled={!isValid || processing}
        className="mt-6 w-full flex items-center justify-center px-6 py-3 border border-transparent text-base font-medium rounded-md text-white bg-blue-600 hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed"
      >
        {processing ? (
          <>
            <Loader2 className="animate-spin h-5 w-5 mr-2" />
            AI处理中...
          </>
        ) : (
          '下一步：确认识别结果'
        )}
      </button>
    </div>
  );
}
