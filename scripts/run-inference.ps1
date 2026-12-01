[CmdletBinding()]
param(
    [string]$ModelPath = 'models/weights/qwen3-0.6b-q4_k_m.gguf',
    [string]$CliPath = 'runtime/bin/llama-cli.exe',
    [string]$PromptId = 'manual',
    [string]$OutputPath = '',
    [int]$ContextTokens = 2048,
    [int]$Threads = 4,
    [int]$GpuLayers = 0,
    [int]$MaxTokens = 128,
    [double]$Temperature = 0.7,
    [double]$TopP = 0.8,
    [int]$TopK = 20,
    [double]$MinP = 0.0,
    [double]$RepeatPenalty = 1.0,
    [ValidateSet('on', 'off', 'auto')]
    [string]$Reasoning = 'on',
    [int]$ReasoningBudget = -1,
    [string]$Prompt = 'Explain why reproducible experiments matter in one short paragraph.'
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if ($ContextTokens -lt 1 -or $Threads -lt 1 -or $GpuLayers -lt 0 -or $MaxTokens -lt 1) {
    throw 'ContextTokens, Threads, and MaxTokens must be positive; GpuLayers must be non-negative.'
}
if ($ReasoningBudget -lt -1) {
    throw 'ReasoningBudget must be -1 (unrestricted) or a non-negative token count.'
}

$modelFullPath = Join-Path $repoRoot $ModelPath
$cliFullPath = Join-Path $repoRoot $CliPath
if (-not (Test-Path -LiteralPath $modelFullPath -PathType Leaf)) {
    throw "Model file not found: $modelFullPath. Place the verified model there; this script does not download it."
}
if (-not (Test-Path -LiteralPath $cliFullPath -PathType Leaf)) {
    throw "llama-cli.exe not found: $cliFullPath. Place the verified CPU runtime there; this script does not download it."
}

$stamp = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmssZ')
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $safePromptId = $PromptId -replace '[^A-Za-z0-9_-]', '_'
    $OutputPath = "experiments/NUC-001/results/smoke-$safePromptId-$stamp.stdout.txt"
}
$outputFullPath = if ([System.IO.Path]::IsPathRooted($OutputPath)) { $OutputPath } else { Join-Path $repoRoot $OutputPath }
$outputDirectory = Split-Path -Parent $outputFullPath
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
$stderrFullPath = "$outputFullPath.stderr.txt"
$metadataFullPath = "$outputFullPath.meta.json"

$arguments = @(
    '-m', $modelFullPath,
    '-c', "$ContextTokens",
    '-t', "$Threads",
    '-ngl', "$GpuLayers",
    '-n', "$MaxTokens",
    '--temp', "$Temperature",
    '--top-p', "$TopP",
    '--top-k', "$TopK",
    '--min-p', "$MinP",
    '--repeat-penalty', "$RepeatPenalty",
    '--reasoning', $Reasoning,
    '--reasoning-budget', "$ReasoningBudget",
    '--reasoning-format', 'none',
    '--offline',
    '--single-turn',
    '--simple-io',
    '--no-display-prompt',
    '--no-warmup',
    '--color', 'off',
    '-p', $Prompt
)

$metadata = [ordered]@{
    experiment_id = 'NUC-001'
    prompt_id = $PromptId
    timestamp_utc = [DateTime]::UtcNow.ToString('o')
    model_path = 'models/weights/qwen3-0.6b-q4_k_m.gguf'
    runtime_path = 'runtime/bin/llama-cli.exe'
    runtime_build = 'llama.cpp b12774, Windows x64 CPU'
    prompt = $Prompt
    argv = $arguments
    settings = [ordered]@{
        context_tokens = $ContextTokens
        threads = $Threads
        gpu_layers = $GpuLayers
        max_generated_tokens = $MaxTokens
        temperature = $Temperature
        top_p = $TopP
        top_k = $TopK
        min_p = $MinP
        repeat_penalty = $RepeatPenalty
        reasoning = $Reasoning
        reasoning_budget = $ReasoningBudget
        reasoning_format = 'none'
        network_mode = 'llama.cpp --offline; verify by manually disconnecting network before run'
    }
    stdout_path = [System.IO.Path]::GetFileName($outputFullPath)
    stderr_path = [System.IO.Path]::GetFileName($stderrFullPath)
}

Write-Host "Running local CPU inference; raw stdout: $outputFullPath" -ForegroundColor Cyan
Write-Host "Full command arguments and settings: $metadataFullPath"
& $cliFullPath @arguments 2> $stderrFullPath | Tee-Object -FilePath $outputFullPath
$inferenceExitCode = $LASTEXITCODE
$metadata.exit_code = $inferenceExitCode
$metadata | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $metadataFullPath -Encoding UTF8
if ($inferenceExitCode -ne 0) {
    throw "llama-cli exited with code $inferenceExitCode. See $stderrFullPath and the saved runtime help for details."
}
