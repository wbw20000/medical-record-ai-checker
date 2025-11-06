'use client';

import { useState } from 'react';
import { CheckCircle, Edit3, ArrowLeft, ArrowRight, AlertCircle, Pill, FileText } from 'lucide-react';

interface ResultReviewProps {
  data: any;
  onConfirm: () => void;
  onBack: () => void;
}

export default function ResultReview({ data, onConfirm, onBack }: ResultReviewProps) {
  const [editingSection, setEditingSection] = useState<string | null>(null);

  const SectionHeader = ({ icon: Icon, title, sectionKey }: any) => (
    <div className="flex items-center justify-between mb-3">
      <div className="flex items-center">
        <Icon className="h-5 w-5 text-blue-600 mr-2" />
        <h3 className="text-lg font-medium text-gray-900">{title}</h3>
      </div>
      <button
        onClick={() => setEditingSection(editingSection === sectionKey ? null : sectionKey)}
        className="text-sm text-blue-600 hover:text-blue-700 flex items-center"
      >
        <Edit3 className="h-4 w-4 mr-1" />
        编辑
      </button>
    </div>
  );

  return (
    <div className="bg-white rounded-lg shadow-sm p-8">
      <div className="mb-8">
        <h2 className="text-2xl font-light text-gray-900 mb-2">
          请确认识别结果
        </h2>
        <p className="text-gray-600">
          AI已从您的资料中识别出以下信息，请确认无误后开始分析
        </p>
      </div>

      <div className="space-y-8">
        {data.diagnoses && data.diagnoses.length > 0 && (
          <div>
            <SectionHeader icon={AlertCircle} title="诊断信息" sectionKey="diagnoses" />
            {editingSection === 'diagnoses' ? (
              <textarea
                defaultValue={data.diagnoses.join('\n')}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500"
                rows={3}
              />
            ) : (
              <div className="bg-gray-50 rounded-lg p-4">
                {data.diagnoses.map((dx: string, idx: number) => (
                  <div key={idx} className="flex items-center mb-2 last:mb-0">
                    <CheckCircle className="h-5 w-5 text-green-500 mr-2" />
                    <span className="text-gray-900">{dx}</span>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {data.medications && data.medications.length > 0 && (
          <div>
            <SectionHeader icon={Pill} title="用药信息" sectionKey="medications" />
            {editingSection === 'medications' ? (
              <textarea
                defaultValue={data.medications.map((m: any) => `${m.name} ${m.dose} ${m.frequency}`).join('\n')}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500"
                rows={3}
              />
            ) : (
              <div className="bg-gray-50 rounded-lg p-4">
                {data.medications.map((med: any, idx: number) => (
                  <div key={idx} className="flex items-center mb-2 last:mb-0">
                    <CheckCircle className="h-5 w-5 text-green-500 mr-2" />
                    <span className="text-gray-900">
                      {med.name} {med.dose} {med.frequency}
                    </span>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {data.labResults && data.labResults.length > 0 && (
          <div>
            <SectionHeader icon={FileText} title="检验结果" sectionKey="labResults" />
            {editingSection === 'labResults' ? (
              <textarea
                defaultValue={data.labResults.map((l: any) => `${l.name}：${l.value} ${l.unit}`).join('\n')}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500"
                rows={3}
              />
            ) : (
              <div className="bg-gray-50 rounded-lg p-4">
                {data.labResults.map((lab: any, idx: number) => (
                  <div key={idx} className="flex items-center mb-2 last:mb-0">
                    <CheckCircle className="h-5 w-5 text-green-500 mr-2" />
                    <span className="text-gray-900">
                      {lab.name}：{lab.value} {lab.unit}
                    </span>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {data.imagingReports && (
          <div>
            <SectionHeader icon={FileText} title="影像报告" sectionKey="imaging" />
            {editingSection === 'imaging' ? (
              <textarea
                defaultValue={data.imagingReports}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500"
                rows={4}
              />
            ) : (
              <div className="bg-gray-50 rounded-lg p-4">
                <p className="text-gray-900 whitespace-pre-wrap">{data.imagingReports}</p>
              </div>
            )}
          </div>
        )}
      </div>

      <div className="mt-8 p-4 bg-amber-50 rounded-lg">
        <div className="flex">
          <AlertCircle className="h-5 w-5 text-amber-600 mr-2 flex-shrink-0" />
          <p className="text-sm text-amber-800">
            <strong>免责声明：</strong> 本系统仅作沟通参考，不构成诊断或处方，请以主治医生意见为准。
          </p>
        </div>
      </div>

      <div className="mt-6 flex gap-4">
        <button
          onClick={onBack}
          className="flex-1 flex items-center justify-center px-6 py-3 border border-gray-300 text-base font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50"
        >
          <ArrowLeft className="h-5 w-5 mr-2" />
          返回修改
        </button>
        <button
          onClick={onConfirm}
          className="flex-1 flex items-center justify-center px-6 py-3 border border-transparent text-base font-medium rounded-md text-white bg-blue-600 hover:bg-blue-700"
        >
          确认信息，开始分析
          <ArrowRight className="h-5 w-5 ml-2" />
        </button>
      </div>
    </div>
  );
}
