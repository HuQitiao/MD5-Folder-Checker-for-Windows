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
>> "%TempScript%" echo     $VerifiedCount = 0
>> "%TempScript%" echo     $MismatchCount = 0
>> "%TempScript%" echo     $MissingCount = 0
>> "%TempScript%" echo     $ErrorCount = 0
>> "%TempScript%" echo     $VerificationResults = @^(^)
>> "%TempScript%" echo     $ProcessedCount = 0
>> "%TempScript%" echo     $TotalCount = $MD5Entries.Count
>> "%TempScript%" echo     foreach ^($Entry in $MD5Entries^) {
>> "%TempScript%" echo         $Entry = $Entry.Trim^(
>> "%TempScript%" echo         ^)
>> "%TempScript%" echo         if ^([string]::IsNullOrWhiteSpace^($Entry^)^) { continue }
>> "%TempScript%" echo         $PercentComplete = [int]^((^($ProcessedCount * 100^) / $TotalCount^)^)
>> "%TempScript%" echo         Write-Progress -Activity 'Checking MD5' -Status ^('Processing ' + ^($ProcessedCount + 1^) + ' of ' + $TotalCount^) -PercentComplete $PercentComplete
>> "%TempScript%" echo         $Parts = $Entry -split '\s+', 2
>> "%TempScript%" echo         if ^($Parts.Count -ne 2^) {
>> "%TempScript%" echo             $ReportContent += ^('WARNING: Invalid entry format: ' + $Entry^)
>> "%TempScript%" echo             $ErrorCount++
>> "%TempScript%" echo             $ProcessedCount++
>> "%TempScript%" echo             continue
>> "%TempScript%" echo         }
>> "%TempScript%" echo         $ExpectedMD5 = $Parts[0].ToUpper^(
>> "%TempScript%" echo         ^)
>> "%TempScript%" echo         $FilePath = $Parts[1].Trim^(
>> "%TempScript%" echo         ^)
>> "%TempScript%" echo         try {
>> "%TempScript%" echo             $BaseDir = Split-Path -Parent $MD5File
>> "%TempScript%" echo             $FullFilePath = Join-Path $BaseDir $FilePath
>> "%TempScript%" echo             if ^(-not ^(Test-Path $FullFilePath -PathType Leaf^)^) {
>> "%TempScript%" echo                 $MissingCount++
>> "%TempScript%" echo                 $VerificationResults += ^('MISSING - ' + $FilePath^)
>> "%TempScript%" echo                 $ReportContent += ^('MISSING: ' + $FilePath^)
>> "%TempScript%" echo                 $ProcessedCount++
>> "%TempScript%" echo                 continue
>> "%TempScript%" echo             }
>> "%TempScript%" echo             $CurrentMD5 = ^(Get-FileHash -Path $FullFilePath -Algorithm MD5^).Hash.ToUpper^(
>> "%TempScript%" echo             ^)
>> "%TempScript%" echo             if ^($CurrentMD5 -eq $ExpectedMD5^) {
>> "%TempScript%" echo                 $VerifiedCount++
>> "%TempScript%" echo                 $VerificationResults += ^('OK - ' + $FilePath^)
>> "%TempScript%" echo             } else {
>> "%TempScript%" echo                 $MismatchCount++
>> "%TempScript%" echo                 $VerificationResults += ^('MISMATCH - ' + $FilePath^)
>> "%TempScript%" echo                 $ReportContent += ^('MISMATCH: ' + $FilePath^)
>> "%TempScript%" echo                 $ReportContent += ^('  Expected: ' + $ExpectedMD5^)
>> "%TempScript%" echo                 $ReportContent += ^('  Actual:   ' + $CurrentMD5^)
>> "%TempScript%" echo                 $ReportContent += ''
>> "%TempScript%" echo             }
>> "%TempScript%" echo             $ProcessedCount++
>> "%TempScript%" echo         } catch {
>> "%TempScript%" echo             $ErrorCount++
>> "%TempScript%" echo             $ReportContent += ^('ERROR: Failed to process file: ' + $FilePath^)
>> "%TempScript%" echo             $ReportContent += ^('  Details: ' + $_.Exception.Message^)
>> "%TempScript%" echo             $ReportContent += ''
>> "%TempScript%" echo             $ProcessedCount++
>> "%TempScript%" echo         }
>> "%TempScript%" echo     }
>> "%TempScript%" echo     Write-Progress -Activity 'Checking MD5' -Completed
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
