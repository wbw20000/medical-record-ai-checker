import type { Metadata } from 'next'
import './globals.css'

export const metadata: Metadata = {
  title: '住院资料AI体检系统',
  description: 'AI智能分析住院资料，发现潜在问题并生成医生沟通话术',
}

export default function RootLayout({
  children,
}: {
  children: React.ReactNode
}) {
  return (
    <html lang="zh">
      <body>{children}</body>
    </html>
  )
}
