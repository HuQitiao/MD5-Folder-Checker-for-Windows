@echo off
setlocal
set "TempScript=%TEMP%\Check_MD5_%RANDOM%%RANDOM%.ps1"
break > "%TempScript%"
>> "%TempScript%" echo $ScriptDir = (Resolve-Path '.').Path
>> "%TempScript%" echo $MD5Files = Get-ChildItem -Path $ScriptDir -Filter '*.md5' -File
>> "%TempScript%" echo if ^($MD5Files.Count -eq 0^) {
>> "%TempScript%" echo     $ReportFile = Join-Path $ScriptDir 'check.error.report'
>> "%TempScript%" echo     ^('ERROR: No .md5 file found in ' + ^(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'^)^) ^| Out-File -FilePath $ReportFile -Encoding UTF8
>> "%TempScript%" echo     Write-Host 'ERROR: No .md5 file found in the current directory.' -ForegroundColor Red
>> "%TempScript%" echo     exit 1
>> "%TempScript%" echo }
>> "%TempScript%" echo $MD5File = $MD5Files[0].FullName
>> "%TempScript%" echo $MD5FileName = [System.IO.Path]::GetFileNameWithoutExtension^($MD5File^)
>> "%TempScript%" echo $ReportFile = Join-Path $ScriptDir ^($MD5FileName + '.checkreport.txt'^)
>> "%TempScript%" echo $ReportContent = @^(^)
>> "%TempScript%" echo $ReportContent += 'MD5 Verification Report'
>> "%TempScript%" echo $ReportContent += '======================='
>> "%TempScript%" echo $ReportContent += ^('Generated: ' + ^(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'^)^)
>> "%TempScript%" echo $ReportContent += ^('MD5 File: ' + $MD5File^)
>> "%TempScript%" echo $ReportContent += ''
>> "%TempScript%" echo try {
>> "%TempScript%" echo     $MD5Entries = Get-Content -Path $MD5File -ErrorAction Stop
>> "%TempScript%" echo     if ^($null -eq $MD5Entries^) {
>> "%TempScript%" echo         $ReportContent += 'ERROR: MD5 file is empty.'
>> "%TempScript%" echo         $ReportContent ^| Out-File -FilePath $ReportFile -Encoding UTF8
>> "%TempScript%" echo         Write-Host 'MD5 file is empty.' -ForegroundColor Red
>> "%TempScript%" echo         exit 1
>> "%TempScript%" echo     }
>> "%TempScript%" echo     if ^($MD5Entries -is [string]^) { $MD5Entries = @^($MD5Entries^) }
>> "%TempScript%" echo     $EntryStartIndex = [Array]::IndexOf^($MD5Entries, 'MD5 Entries:'^)
>> "%TempScript%" echo     if ^($EntryStartIndex -lt 0^) {
>> "%TempScript%" echo         $ReportContent += 'ERROR: MD5 file does not contain an "MD5 Entries:" section.'
>> "%TempScript%" echo         $ReportContent ^| Out-File -FilePath $ReportFile -Encoding UTF8
>> "%TempScript%" echo         Write-Host 'MD5 file format is invalid.' -ForegroundColor Red
>> "%TempScript%" echo         exit 1
>> "%TempScript%" echo     }
>> "%TempScript%" echo     $MD5Entries = $MD5Entries^[^($EntryStartIndex + 1^)..^($MD5Entries.Count - 1^)^]
>> "%TempScript%" echo     if ^($MD5Entries.Count -eq 0^) {
>> "%TempScript%" echo         $ReportContent += 'ERROR: No MD5 entries found in the "MD5 Entries:" section.'
>> "%TempScript%" echo         $ReportContent ^| Out-File -FilePath $ReportFile -Encoding UTF8
>> "%TempScript%" echo         Write-Host 'No MD5 entries found in the MD5 file.' -ForegroundColor Red
>> "%TempScript%" echo         exit 1
>> "%TempScript%" echo     }
>> "%TempScript%" echo     $ReportContent += ^('Total entries to verify: ' + $MD5Entries.Count^)
>> "%TempScript%" echo     $ReportContent += ''
>> "%TempScript%" echo     $BaseDir = Split-Path -Parent $MD5File
>> "%TempScript%" echo     $ThreadCount = [Environment]::ProcessorCount
>> "%TempScript%" echo     $RunspacePool = [runspacefactory]::CreateRunspacePool^(1, $ThreadCount^)
>> "%TempScript%" echo     $RunspacePool.Open^(^)
>> "%TempScript%" echo     $ScriptBlock = {
>> "%TempScript%" echo         param^($ExpectedMD5, $FilePath, $FullFilePath^)
>> "%TempScript%" echo         $r = @{ Status = ''; FilePath = $FilePath; Expected = $ExpectedMD5; Actual = ''; ErrMsg = '' }
>> "%TempScript%" echo         try {
>> "%TempScript%" echo             if ^(-not ^(Test-Path $FullFilePath -PathType Leaf^)^) {
>> "%TempScript%" echo                 $r.Status = 'MISSING'
>> "%TempScript%" echo             } else {
>> "%TempScript%" echo                 $r.Actual = ^(Get-FileHash -Path $FullFilePath -Algorithm MD5^).Hash.ToUpper^(^)
>> "%TempScript%" echo                 $r.Status = if ^($r.Actual -eq $ExpectedMD5^) { 'OK' } else { 'MISMATCH' }
>> "%TempScript%" echo             }
>> "%TempScript%" echo         } catch {
>> "%TempScript%" echo             $r.Status = 'ERROR'
>> "%TempScript%" echo             $r.ErrMsg = $_.Exception.Message
>> "%TempScript%" echo         }
>> "%TempScript%" echo         return $r
>> "%TempScript%" echo     }
>> "%TempScript%" echo     $Jobs = [System.Collections.Generic.List[hashtable]]::new^(^)
>> "%TempScript%" echo     $FormatErrors = [System.Collections.Generic.List[string]]::new^(^)
>> "%TempScript%" echo     foreach ^($Entry in $MD5Entries^) {
>> "%TempScript%" echo         $Entry = $Entry.Trim^(^)
>> "%TempScript%" echo         if ^([string]::IsNullOrWhiteSpace^($Entry^)^) { continue }
>> "%TempScript%" echo         $Parts = $Entry -split '\s+', 2
>> "%TempScript%" echo         if ^($Parts.Count -ne 2^) {
>> "%TempScript%" echo             $FormatErrors.Add^('WARNING: Invalid entry format: ' + $Entry^)
>> "%TempScript%" echo             continue
>> "%TempScript%" echo         }
>> "%TempScript%" echo         $ExpectedMD5 = $Parts[0].ToUpper^(^)
>> "%TempScript%" echo         $FilePath = $Parts[1].Trim^(^)
>> "%TempScript%" echo         $FullFilePath = Join-Path $BaseDir $FilePath
>> "%TempScript%" echo         $PS = [powershell]::Create^(^)
>> "%TempScript%" echo         $PS.RunspacePool = $RunspacePool
>> "%TempScript%" echo         [void]$PS.AddScript^($ScriptBlock^).AddArgument^($ExpectedMD5^).AddArgument^($FilePath^).AddArgument^($FullFilePath^)
>> "%TempScript%" echo         $Handle = $PS.BeginInvoke^(^)
>> "%TempScript%" echo         $Jobs.Add^(@{ PS = $PS; Handle = $Handle }^)
>> "%TempScript%" echo     }
>> "%TempScript%" echo     $TotalCount = $Jobs.Count + $FormatErrors.Count
>> "%TempScript%" echo     $LastPct = -1
>> "%TempScript%" echo     while ^($true^) {
>> "%TempScript%" echo         $done = ^($Jobs ^| Where-Object { $_.Handle.IsCompleted }^).Count
>> "%TempScript%" echo         $pct = if ^($TotalCount -gt 0^) { [int]^(^($done * 100^) / $TotalCount^) } else { 100 }
>> "%TempScript%" echo         if ^($pct -ne $LastPct^) {
>> "%TempScript%" echo             Write-Progress -Activity 'Checking MD5' -Status ^('Processing ' + $done + ' of ' + $TotalCount^) -PercentComplete $pct
>> "%TempScript%" echo             $LastPct = $pct
>> "%TempScript%" echo         }
>> "%TempScript%" echo         if ^($done -eq $Jobs.Count^) { break }
>> "%TempScript%" echo         Start-Sleep -Milliseconds 100
>> "%TempScript%" echo     }
>> "%TempScript%" echo     Write-Progress -Activity 'Checking MD5' -Completed
>> "%TempScript%" echo     $VerifiedCount = 0
>> "%TempScript%" echo     $MismatchCount = 0
>> "%TempScript%" echo     $MissingCount = 0
>> "%TempScript%" echo     $ErrorCount = $FormatErrors.Count
>> "%TempScript%" echo     $VerificationResults = [System.Collections.Generic.List[string]]::new^(^)
>> "%TempScript%" echo     foreach ^($j in $Jobs^) {
>> "%TempScript%" echo         $r = $j.PS.EndInvoke^($j.Handle^)[0]
>> "%TempScript%" echo         $j.PS.Dispose^(^)
>> "%TempScript%" echo         switch ^($r.Status^) {
>> "%TempScript%" echo             'OK'       { $VerifiedCount++; $VerificationResults.Add^('OK - ' + $r.FilePath^) }
>> "%TempScript%" echo             'MISSING'  { $MissingCount++;  $VerificationResults.Add^('MISSING - ' + $r.FilePath^) }
>> "%TempScript%" echo             'MISMATCH' {
>> "%TempScript%" echo                 $MismatchCount++
>> "%TempScript%" echo                 $VerificationResults.Add^('MISMATCH - ' + $r.FilePath^)
>> "%TempScript%" echo                 $VerificationResults.Add^('  Expected: ' + $r.Expected^)
>> "%TempScript%" echo                 $VerificationResults.Add^('  Actual:   ' + $r.Actual^)
>> "%TempScript%" echo                 $VerificationResults.Add^(''  ^)
>> "%TempScript%" echo             }
>> "%TempScript%" echo             'ERROR'    {
>> "%TempScript%" echo                 $ErrorCount++
>> "%TempScript%" echo                 $VerificationResults.Add^('ERROR: Failed to process file: ' + $r.FilePath^)
>> "%TempScript%" echo                 $VerificationResults.Add^('  Details: ' + $r.ErrMsg^)
>> "%TempScript%" echo                 $VerificationResults.Add^(''  ^)
>> "%TempScript%" echo             }
>> "%TempScript%" echo         }
>> "%TempScript%" echo     }
>> "%TempScript%" echo     $RunspacePool.Close^(^)
>> "%TempScript%" echo     $RunspacePool.Dispose^(^)
>> "%TempScript%" echo     foreach ^($line in $FormatErrors^) { $ReportContent += $line }
>> "%TempScript%" echo     $ReportContent += ''
>> "%TempScript%" echo     $ReportContent += 'Verification Summary:'
>> "%TempScript%" echo     $ReportContent += ^('  Files verified OK: ' + $VerifiedCount^)
>> "%TempScript%" echo     $ReportContent += ^('  Files with mismatches: ' + $MismatchCount^)
>> "%TempScript%" echo     $ReportContent += ^('  Files missing: ' + $MissingCount^)
>> "%TempScript%" echo     $ReportContent += ^('  Errors encountered: ' + $ErrorCount^)
>> "%TempScript%" echo     $ReportContent += ''
>> "%TempScript%" echo     $ReportContent += 'Detailed Results:'
>> "%TempScript%" echo     $ReportContent += ^($VerificationResults -join [Environment]::NewLine^)
>> "%TempScript%" echo     $ReportContent ^| Out-File -FilePath $ReportFile -Encoding UTF8
>> "%TempScript%" echo     Write-Host 'MD5 Verification Completed!' -ForegroundColor Green
>> "%TempScript%" echo     Write-Host ^('  Files verified OK: ' + $VerifiedCount^)
>> "%TempScript%" echo     Write-Host ^('  Files with mismatches: ' + $MismatchCount^)
>> "%TempScript%" echo     Write-Host ^('  Files missing: ' + $MissingCount^)
>> "%TempScript%" echo     Write-Host ^('Report File: ' + $ReportFile^)
>> "%TempScript%" echo } catch {
>> "%TempScript%" echo     $ReportContent += ^('CRITICAL ERROR: ' + $_.Exception.Message^)
>> "%TempScript%" echo     $ReportContent ^| Out-File -FilePath $ReportFile -Encoding UTF8
>> "%TempScript%" echo     Write-Host 'An error occurred. Check the report file for details.' -ForegroundColor Red
>> "%TempScript%" echo     exit 1
>> "%TempScript%" echo }
powershell -NoProfile -ExecutionPolicy Bypass -File "%TempScript%"
del "%TempScript%" >nul 2>&1
pause
