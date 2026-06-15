# MD5 Folder Checker for Windows

A simple Windows tool to generate and verify MD5 checksums for all files in a folder and its subfolders.

## Features

- No installation required
- Works on Windows with built-in PowerShell
- Generate MD5 for all files in a folder and subfolders
- Verify files using the generated `.md5` file
- **Parallel processing** using all available CPU cores for maximum speed
- Shows progress while running
- Skips tool files and generated report files automatically

## Files

- `Generate_MD5.bat` - create a `.md5` file for the current folder
- `Check_MD5.bat` - verify files using a `.md5` file in the current folder

## Quick Start

### Generate MD5

1. Copy `Generate_MD5.bat` into the target folder.
2. Double-click `Generate_MD5.bat`.
3. Wait for completion.
4. A file named `FolderName.md5` will be created in the same folder.

### Check MD5

1. Copy `Check_MD5.bat` into the folder you want to verify.
2. Put the related `.md5` file in the same folder.
3. Double-click `Check_MD5.bat`.
4. A file named `FileName.checkreport.txt` will be created in the same folder.

## Output

### Generated `.md5` file

The `.md5` file includes:

- generation time
- source folder
- summary information
- `MD5 Entries:` section with hash and relative path

Example:

```text
MD5 Generation Report
====================
Generated: 2026-06-13 12:00:00
Source Folder: C:\Example
Output File: C:\Example\Example.md5

Processing Summary:
  Successfully processed: 2 files
  Errors encountered: 0

MD5 Entries:
ABC123DEF456... .\file1.txt
DEF456GHI789... .\subfolder\file2.exe
```

### Check report

The check report includes:

- total files checked
- OK files
- mismatched files
- missing files
- error details

## Notes

- `Generate_MD5.bat` scans the current folder and all subfolders.
- `Check_MD5.bat` uses the first `.md5` file found in the current folder.
- Tool files, `.md5` files, and generated report files are excluded from MD5 generation.
- Both tools use a **RunspacePool** to hash files in parallel across all CPU cores. The number of threads is automatically set to `[Environment]::ProcessorCount`. On an 8-core machine you can expect roughly 6–8× speedup over single-threaded operation for large file sets.
- The order of entries in the generated `.md5` file and the Detailed Results section of the check report reflects job completion order, not original file system order.

## Typical Workflow

1. Put `Generate_MD5.bat` into a folder and run it.
2. Save the generated `.md5` file.
3. Later, put `Check_MD5.bat` and that `.md5` file into the folder to verify.
4. Run `Check_MD5.bat` and read the report.
