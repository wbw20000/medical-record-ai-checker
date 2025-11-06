$word = New-Object -ComObject Word.Application
$word.Visible = $false
$docPath = "C:\project2025\医生沟通话术项目\codex输入1.doc"
$doc = $word.Documents.Open($docPath)
$text = $doc.Content.Text
$outputPath = "C:\project2025\医生沟通话术项目\codex输入1.txt"
$text | Out-File -FilePath $outputPath -Encoding UTF8
$doc.Close()
$word.Quit()
[System.Runtime.Interopservices.Marshal]::ReleaseComObject($word) | Out-Null
Write-Host "Document converted successfully"
