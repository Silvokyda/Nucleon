[CmdletBinding()]
param(
    [string]$ModelPath = 'models/weights/qwen3-0.6b-q4_k_m.gguf',
    [string]$CliPath = 'runtime/bin/llama-cli.exe',
    [int]$ContextTokens = 2048,
    [int]$Threads = 4,
    [int]$MaxTokens = 128,
    [string]$Prompt = 'Explain why reproducible experiments matter in one short paragraph.'
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if ($ContextTokens -lt 1 -or $Threads -lt 1 -or $MaxTokens -lt 1) {
    throw 'ContextTokens, Threads, and MaxTokens must be positive integers.'
}
$modelFullPath = Join-Path $repoRoot $ModelPath
$cliFullPath = Join-Path $repoRoot $CliPath
if (-not (Test-Path -LiteralPath $modelFullPath -PathType Leaf)) {
    throw "Model file not found: $modelFullPath. Place a verified model there; this script does not download it."
}
if (-not (Test-Path -LiteralPath $cliFullPath -PathType Leaf)) {
    throw "llama-cli.exe not found: $cliFullPath. Obtain and verify a compatible precompiled CPU release; this script does not download it."
}

Write-Host 'Launching local CPU inference. No server or network fallback is configured.' -ForegroundColor Cyan
Write-Host "Before a research run, record the exact command and verify offline operation as described in docs/BENCHMARK_PROTOCOL.md."
& $cliFullPath -m $modelFullPath -c $ContextTokens -t $Threads -n $MaxTokens -p $Prompt
if ($LASTEXITCODE -ne 0) {
    throw "llama-cli exited with code $LASTEXITCODE. Confirm this release supports the supplied options with --help."
}
