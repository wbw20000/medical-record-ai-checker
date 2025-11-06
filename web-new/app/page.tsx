'use client';

import { useState } from 'react';
import FileUpload from '@/components/FileUpload';
import TextInput from '@/components/TextInput';
import ResultReview from '@/components/ResultReview';

export default function Home() {
  const [step, setStep] = useState<'input' | 'review' | 'analyze'>('input');
  const [recognizedData, setRecognizedData] = useState(null);

  return (
    <div className="min-h-screen bg-gray-50">
      <div className="max-w-4xl mx-auto py-12 px-4">
        <div className="text-center mb-12">
          <h1 className="text-4xl font-light text-gray-900 mb-4">
            住院资料AI体检系统
          </h1>
          <p className="text-lg text-gray-600">
            上传或输入患者资料，AI将自动识别并分析潜在问题
          </p>
        </div>

        {step === 'input' && (
          <div className="space-y-8">
            <FileUpload onNext={(data) => {
              setRecognizedData(data);
              setStep('review');
            }} />

            <div className="relative">
              <div className="absolute inset-0 flex items-center">
                <div className="w-full border-t border-gray-200"></div>
              </div>
              <div className="relative flex justify-center text-sm">
                <span className="px-4 bg-gray-50 text-gray-500">或</span>
              </div>
            </div>

            <TextInput onNext={(data) => {
              setRecognizedData(data);
              setStep('review');
            }} />
          </div>
        )}

        {step === 'review' && recognizedData && (
          <ResultReview
            data={recognizedData}
            onConfirm={() => setStep('analyze')}
            onBack={() => setStep('input')}
          />
        )}

        {step === 'analyze' && (
          <div className="bg-white rounded-lg shadow-sm p-8">
            <div className="text-center">
              <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600 mx-auto mb-4"></div>
              <p className="text-gray-600">正在进行AI分析...</p>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
