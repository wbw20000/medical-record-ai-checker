import { NextRequest, NextResponse } from 'next/server';

export async function POST(request: NextRequest) {
  try {
    const formData = await request.formData();
    const files = formData.getAll('files') as File[];

    if (!files || files.length === 0) {
      return NextResponse.json(
        { error: 'No files uploaded' },
        { status: 400 }
      );
    }

    // 这里应该集成真实的OCR服务
    // 例如：百度OCR、腾讯OCR、或本地PaddleOCR

    // 模拟OCR处理
    const results = await Promise.all(
      files.map(async (file) => {
        // 模拟处理延迟
        await new Promise(resolve => setTimeout(resolve, 1000));

        return {
          filename: file.name,
          type: file.type,
          size: file.size,
          ocrText: `这是从 ${file.name} 识别的内容...`,
        };
      })
    );

    // 模拟AI解析结果
    const parsedResult = {
      diagnoses: [
        '急性缺血性脑卒中',
        '高血压3级',
        '2型糖尿病'
      ],
      medications: [
        { name: '阿司匹林', dose: '100mg', frequency: 'qd' },
        { name: '阿托伐他汀', dose: '40mg', frequency: 'qn' },
        { name: '二甲双胍', dose: '500mg', frequency: 'bid' }
      ],
      labResults: [
        { name: '肌酐', value: '165', unit: 'μmol/L' },
        { name: 'INR', value: '1.0', unit: '' },
        { name: '空腹血糖', value: '7.5', unit: 'mmol/L' }
      ],
      imagingReports: '头颅CT平扫：右侧基底节区急性期脑梗死灶，未见出血征象。颈部CTA：右侧颈内动脉起始段重度狭窄',
      rawText: results.map(r => r.ocrText).join('\n\n')
    };

    return NextResponse.json({
      success: true,
      data: parsedResult,
      files: results
    });

  } catch (error) {
    console.error('Upload error:', error);
    return NextResponse.json(
      { error: 'Processing failed' },
      { status: 500 }
    );
  }
}
