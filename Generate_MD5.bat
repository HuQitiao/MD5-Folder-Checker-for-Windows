@echo off
setlocal
set "TempScript=%TEMP%\Generate_MD5_%RANDOM%%RANDOM%.ps1"
break > "%TempScript%"
>> "%TempScript%" echo $ScriptDir = (Resolve-Path '.').Path
>> "%TempScript%" echo $SourceFolder = $ScriptDir
>> "%TempScript%" echo $FolderName = Split-Path -Leaf $SourceFolder
>> "%TempScript%" echo $MD5File = Join-Path $ScriptDir ^($FolderName + '.md5'^)
>> "%TempScript%" echo $ReportContent = @^(^)
>> "%TempScript%" echo $ReportContent += 'MD5 Generation Report'
>> "%TempScript%" echo $ReportContent += '===================='
>> "%TempScript%" echo $ReportContent += ^('Generated: ' + ^(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'^)^)
>> "%TempScript%" echo $ReportContent += ^('Source Folder: ' + $SourceFolder^)
>> "%TempScript%" echo $ReportContent += ^('Output File: ' + $MD5File^)
>> "%TempScript%" echo $ReportContent += ''
>> "%TempScript%" echo try {
>> "%TempScript%" echo     $ExcludeNames = @^('Generate_MD5.bat','Check_MD5.bat','Generate_MD5.ps1','Check_MD5.ps1'^)
>> "%TempScript%" echo     $Files = Get-ChildItem -Path $SourceFolder -File -Recurse ^| Where-Object {
>> "%TempScript%" echo         $Extension = [System.IO.Path]::GetExtension^($_.Name^)
>> "%TempScript%" echo         ^($ExcludeNames -notcontains $_.Name^) -and ^($Extension -ne '.md5'^) -and ^($Extension -ne '.report'^) -and ^($Extension -ne '.text'^) -and ^($_.Name -notlike '*.checkreport.txt'^)
>> "%TempScript%" echo     }
>> "%TempScript%" echo     if ^($Files.Count -eq 0^) {
>> "%TempScript%" echo         $ReportContent += 'WARNING: No files found in the folder.'
>> "%TempScript%" echo         $ReportContent ^| Out-File -FilePath $ReportFile -Encoding UTF8
>> "%TempScript%" echo         Write-Host 'No files found in the folder.' -ForegroundColor Yellow
>> "%TempScript%" echo         exit 0
>> "%TempScript%" echo     }
>> "%TempScript%" echo     $ReportContent += ^('Total files found: ' + $Files.Count^)
>> "%TempScript%" echo     $ReportContent += ''
>> "%TempScript%" echo     $ThreadCount = [Environment]::ProcessorCount
>> "%TempScript%" echo     $RunspacePool = [runspacefactory]::CreateRunspacePool^(1, $ThreadCount^)
>> "%TempScript%" echo     $RunspacePool.Open^(^)
>> "%TempScript%" echo     $ScriptBlock = {
>> "%TempScript%" echo         param^($FullPath, $RelativePath^)
>> "%TempScript%" echo         $r = @{ RelativePath = $RelativePath; FullPath = $FullPath; MD5 = ''; ErrMsg = '' }
>> "%TempScript%" echo         try {
>> "%TempScript%" echo             $r.MD5 = ^(Get-FileHash -Path $FullPath -Algorithm MD5^).Hash
>> "%TempScript%" echo         } catch {
>> "%TempScript%" echo             $r.ErrMsg = $_.Exception.Message
>> "%TempScript%" echo         }
>> "%TempScript%" echo         return $r
>> "%TempScript%" echo     }
>> "%TempScript%" echo     $Jobs = [System.Collections.Generic.List[hashtable]]::new^(^)
>> "%TempScript%" echo     foreach ^($File in $Files^) {
>> "%TempScript%" echo         $RelativePath = '.\' + $File.FullName.Substring^($SourceFolder.Length^).TrimStart^('\'^)
>> "%TempScript%" echo         $PS = [powershell]::Create^(^)
>> "%TempScript%" echo         $PS.RunspacePool = $RunspacePool
>> "%TempScript%" echo         [void]$PS.AddScript^($ScriptBlock^).AddArgument^($File.FullName^).AddArgument^($RelativePath^)
>> "%TempScript%" echo         $Handle = $PS.BeginInvoke^(^)
>> "%TempScript%" echo         $Jobs.Add^(@{ PS = $PS; Handle = $Handle }^)
>> "%TempScript%" echo     }
>> "%TempScript%" echo     $TotalCount = $Jobs.Count
>> "%TempScript%" echo     $LastPct = -1
>> "%TempScript%" echo     while ^($true^) {
>> "%TempScript%" echo         $done = ^($Jobs ^| Where-Object { $_.Handle.IsCompleted }^).Count
>> "%TempScript%" echo         $pct = if ^($TotalCount -gt 0^) { [int]^(^($done * 100^) / $TotalCount^) } else { 100 }
>> "%TempScript%" echo         if ^($pct -ne $LastPct^) {
>> "%TempScript%" echo             Write-Progress -Activity 'Generating MD5' -Status ^('Processing ' + $done + ' of ' + $TotalCount^) -PercentComplete $pct
>> "%TempScript%" echo             $LastPct = $pct
>> "%TempScript%" echo         }
>> "%TempScript%" echo         if ^($done -eq $TotalCount^) { break }
>> "%TempScript%" echo         Start-Sleep -Milliseconds 100
>> "%TempScript%" echo     }
>> "%TempScript%" echo     Write-Progress -Activity 'Generating MD5' -Completed
>> "%TempScript%" echo     $MD5Results = [System.Collections.Generic.List[string]]::new^(^)
>> "%TempScript%" echo     $ProcessedCount = 0
>> "%TempScript%" echo     $ErrorCount = 0
>> "%TempScript%" echo     foreach ^($j in $Jobs^) {
>> "%TempScript%" echo         $r = $j.PS.EndInvoke^($j.Handle^)[0]
>> "%TempScript%" echo         $j.PS.Dispose^(^)
>> "%TempScript%" echo         if ^($r.ErrMsg -ne ''  ^) {
>> "%TempScript%" echo             $ErrorCount++
>> "%TempScript%" echo             $ReportContent += ^('ERROR: Failed to process file: ' + $r.FullPath^)
>> "%TempScript%" echo             $ReportContent += ^('  Details: ' + $r.ErrMsg^)
>> "%TempScript%" echo             $ReportContent += ''
>> "%TempScript%" echo         } else {
>> "%TempScript%" echo             $MD5Results.Add^($r.MD5 + ' ' + $r.RelativePath^)
>> "%TempScript%" echo             $ProcessedCount++
>> "%TempScript%" echo         }
>> "%TempScript%" echo     }
>> "%TempScript%" echo     $RunspacePool.Close^(^)
>> "%TempScript%" echo     $RunspacePool.Dispose^(^)
>> "%TempScript%" echo     $ReportContent += 'Processing Summary:'
>> "%TempScript%" echo     $ReportContent += ^('  Successfully processed: ' + $ProcessedCount + ' files'^)
>> "%TempScript%" echo     $ReportContent += ^('  Errors encountered: ' + $ErrorCount^)
>> "%TempScript%" echo     $ReportContent += ^('  MD5 file created: ' + $MD5File^)
>> "%TempScript%" echo     $ReportContent += ''
>> "%TempScript%" echo     $ReportContent += 'MD5 Entries:'
>> "%TempScript%" echo     $ReportContent += ^($MD5Results -join [Environment]::NewLine^)
>> "%TempScript%" echo     $ReportContent ^| Out-File -FilePath $MD5File -Encoding UTF8
>> "%TempScript%" echo     Write-Host 'Successfully generated MD5 checksums!' -ForegroundColor Green
>> "%TempScript%" echo     Write-Host ^('MD5 File: ' + $MD5File^)
>> "%TempScript%" echo } catch {
>> "%TempScript%" echo     $ReportContent += ^('CRITICAL ERROR: ' + $_.Exception.Message^)
>> "%TempScript%" echo     $ReportContent ^| Out-File -FilePath $MD5File -Encoding UTF8
>> "%TempScript%" echo     Write-Host 'An error occurred. Check the report file for details.' -ForegroundColor Red
>> "%TempScript%" echo     exit 1
>> "%TempScript%" echo }
powershell -NoProfile -ExecutionPolicy Bypass -File "%TempScript%"
del "%TempScript%" >nul 2>&1
pause
