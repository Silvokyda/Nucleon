[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$modelPath = Join-Path $repoRoot 'models/weights/qwen3-0.6b-q4_k_m.gguf'
$cliPath = Join-Path $repoRoot 'runtime/bin/llama-cli.exe'
$benchPath = Join-Path $repoRoot 'runtime/bin/llama-bench.exe'

Write-Host 'Nucleon environment check' -ForegroundColor Cyan
Write-Host "Repository: $repoRoot"

$drive = Get-PSDrive -Name ([System.IO.Path]::GetPathRoot($repoRoot).TrimEnd(':\')) -ErrorAction SilentlyContinue
if ($drive) {
    Write-Host ('Free disk space: {0:N2} GB' -f ($drive.Free / 1GB))
} else {
    Write-Warning 'Could not determine free space for the repository drive.'
}

$cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
if ($cpu) {
    Write-Host "CPU: $($cpu.Name) ($($cpu.NumberOfCores) cores / $($cpu.NumberOfLogicalProcessors) logical processors)"
} else {
    Write-Warning 'CPU information is unavailable.'
}
$computer = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
if ($computer -and $computer.TotalPhysicalMemory) {
    Write-Host ('Physical RAM: {0:N2} GB' -f ($computer.TotalPhysicalMemory / 1GB))
} else {
    Write-Warning 'Physical RAM information is unavailable.'
}

foreach ($name in @('git', 'flutter', 'dart', 'adb', 'cmake', 'py', 'python', 'pip')) {
    $command = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) {
        Write-Host ("{0}: {1}" -f $name, $command.Source)
    } else {
        Write-Host ("{0}: not found" -f $name)
    }
}

foreach ($path in @($modelPath, $cliPath, $benchPath)) {
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        $file = Get-Item -LiteralPath $path
        Write-Host ("Found {0} ({1:N2} MB)" -f $file.FullName, ($file.Length / 1MB))
    } else {
        Write-Host "Missing: $path"
    }
}

Write-Host 'This diagnostic does not download or install anything.'
