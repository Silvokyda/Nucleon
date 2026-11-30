[CmdletBinding()]
param(
    [string]$ModelPath = 'models/weights/qwen3-0.6b-q4_k_m.gguf',
    [string]$BenchPath = 'runtime/bin/llama-bench.exe',
    [int]$PromptTokens = 512,
    [int]$GenerationTokens = 128,
    [int]$Threads = 4,
    [string]$OutputPath = ''
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if ($PromptTokens -lt 0 -or $GenerationTokens -lt 0 -or ($PromptTokens -eq 0 -and $GenerationTokens -eq 0) -or $Threads -lt 1) {
    throw 'PromptTokens and GenerationTokens must be non-negative, at least one must be positive, and Threads must be positive.'
}
$modelFullPath = Join-Path $repoRoot $ModelPath
$benchFullPath = Join-Path $repoRoot $BenchPath
if (-not (Test-Path -LiteralPath $modelFullPath -PathType Leaf)) {
    throw "Model file not found: $modelFullPath. Place a verified model there; this script does not download it."
}
if (-not (Test-Path -LiteralPath $benchFullPath -PathType Leaf)) {
    throw "llama-bench.exe not found: $benchFullPath. Obtain and verify a compatible precompiled CPU release; this script does not download it."
}
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $OutputPath = "experiments/NUC-001/results/llama-bench-$stamp.txt"
}
$outputFullPath = Join-Path $repoRoot $OutputPath
$outputDirectory = Split-Path -Parent $outputFullPath
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null

Write-Host "Running llama.cpp CPU benchmark; raw output will be saved to $outputFullPath" -ForegroundColor Cyan
& $benchFullPath -m $modelFullPath -p $PromptTokens -n $GenerationTokens -t $Threads 2>&1 | Tee-Object -FilePath $outputFullPath
$benchmarkExitCode = $LASTEXITCODE
if ($benchmarkExitCode -ne 0) {
    throw "llama-bench exited with code $benchmarkExitCode. Confirm this release supports the supplied options with --help."
}
