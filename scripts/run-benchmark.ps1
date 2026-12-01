[CmdletBinding()]
param(
    [string]$ModelPath = 'models/weights/qwen3-0.6b-q4_k_m.gguf',
    [string]$BenchPath = 'runtime/bin/llama-bench.exe',
    [string]$CliPath = 'runtime/bin/llama-cli.exe',
    [int]$PromptTokens = 512,
    [int]$GenerationTokens = 128,
    [int[]]$ThreadConfigurations = @(1, 2, 4, 8),
    [int]$Repetitions = 3,
    [int]$ContextTokens = 2048,
    [int]$GpuLayers = 0,
    [int]$MaxTokensForProfile = 128,
    [string]$ProfilePrompt = 'A shop sells 3 notebooks for 240 shillings. At the same price per notebook, how much do 7 notebooks cost? Show the calculation and answer.',
    [string]$OutputDirectory = ''
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if ($PromptTokens -lt 0 -or $GenerationTokens -lt 0 -or ($PromptTokens -eq 0 -and $GenerationTokens -eq 0)) {
    throw 'PromptTokens and GenerationTokens must be non-negative, and at least one must be positive.'
}
if ($ThreadConfigurations.Count -eq 0 -or @($ThreadConfigurations | Where-Object { $_ -lt 1 }).Count -gt 0) {
    throw 'ThreadConfigurations must contain positive thread counts.'
}
if ($Repetitions -lt 3) {
    throw 'NUC-001 requires at least three benchmark repetitions per thread configuration.'
}
if ($ContextTokens -lt 1 -or $MaxTokensForProfile -lt 1 -or $GpuLayers -ne 0) {
    throw 'ContextTokens and MaxTokensForProfile must be positive; NUC-001 requires GpuLayers = 0.'
}

$modelFullPath = Join-Path $repoRoot $ModelPath
$benchFullPath = Join-Path $repoRoot $BenchPath
$cliFullPath = Join-Path $repoRoot $CliPath
foreach ($requiredFile in @($modelFullPath, $benchFullPath, $cliFullPath)) {
    if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
        throw "Required local file not found: $requiredFile. This script does not download files."
    }
}

$stamp = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmssZ')
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = "experiments/NUC-001/results/benchmark-$stamp"
}
$outputRoot = if ([System.IO.Path]::IsPathRooted($OutputDirectory)) { $OutputDirectory } else { Join-Path $repoRoot $OutputDirectory }
New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null

function Quote-ProcessArgument {
    param([string]$Value)
    if ($Value -notmatch '[\s"]') { return $Value }
    $escaped = [regex]::Replace($Value, '(\\*)"', '$1$1\"')
    $escaped = [regex]::Replace($escaped, '(\\+)$', '$1$1')
    return '"' + $escaped + '"'
}

function Invoke-CapturedProcess {
    param(
        [string]$Executable,
        [string[]]$ArgumentList,
        [string]$StdoutPath,
        [string]$StderrPath
    )

    $argumentLine = (($ArgumentList | ForEach-Object { Quote-ProcessArgument -Value $_ }) -join ' ')
    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    $process = Start-Process -FilePath $Executable -ArgumentList $argumentLine -WorkingDirectory $repoRoot -PassThru -NoNewWindow -RedirectStandardOutput $StdoutPath -RedirectStandardError $StderrPath
    $peakWorkingSet = 0L
    $firstStdoutByteMs = $null

    while ($true) {
        try {
            $process.Refresh()
            if ($process.WorkingSet64 -gt $peakWorkingSet) { $peakWorkingSet = $process.WorkingSet64 }
            if ($null -eq $firstStdoutByteMs -and (Test-Path -LiteralPath $StdoutPath)) {
                if ((Get-Item -LiteralPath $StdoutPath).Length -gt 0) { $firstStdoutByteMs = [math]::Round($watch.Elapsed.TotalMilliseconds, 3) }
            }
            if ($process.HasExited) { break }
        } catch {
            if ($process.HasExited) { break }
        }
        Start-Sleep -Milliseconds 50
    }

    $process.WaitForExit()
    $process.Refresh()
    if ($process.WorkingSet64 -gt $peakWorkingSet) { $peakWorkingSet = $process.WorkingSet64 }
    $watch.Stop()

    [pscustomobject]@{
        exit_code = $process.ExitCode
        wall_time_ms = [math]::Round($watch.Elapsed.TotalMilliseconds, 3)
        peak_working_set_bytes = $peakWorkingSet
        time_to_first_stdout_byte_ms = $firstStdoutByteMs
        stdout_path = [System.IO.Path]::GetFileName($StdoutPath)
        stderr_path = [System.IO.Path]::GetFileName($StderrPath)
        arguments = $ArgumentList
    }
}

function Get-Median {
    param([double[]]$Values)
    if ($Values.Count -eq 0) { return $null }
    $sorted = @($Values | Sort-Object)
    $middle = [int][math]::Floor($sorted.Count / 2)
    if (($sorted.Count % 2) -eq 1) { return [double]$sorted[$middle] }
    return ([double]$sorted[$middle - 1] + [double]$sorted[$middle]) / 2.0
}

function Get-Mean {
    param([double[]]$Values)
    if ($Values.Count -eq 0) { return $null }
    return (($Values | Measure-Object -Average).Average)
}

$threadResults = @()
foreach ($threadCount in $ThreadConfigurations) {
    $benchStdout = Join-Path $outputRoot "llama-bench-t$threadCount.json"
    $benchStderr = Join-Path $outputRoot "llama-bench-t$threadCount.stderr.txt"
    $benchArgs = @(
        '-m', $modelFullPath,
        '-p', "$PromptTokens",
        '-n', "$GenerationTokens",
        '-t', "$threadCount",
        '-r', "$Repetitions",
        '-ngl', '0',
        '--offline',
        '-o', 'json'
    )

    Write-Host "llama-bench: threads=$threadCount repetitions=$Repetitions" -ForegroundColor Cyan
    $benchRun = Invoke-CapturedProcess -Executable $benchFullPath -ArgumentList $benchArgs -StdoutPath $benchStdout -StderrPath $benchStderr
    if ($benchRun.exit_code -ne 0) {
        throw "llama-bench failed for $threadCount threads (exit $($benchRun.exit_code)); see $benchStderr."
    }
    $benchJson = Get-Content -Raw -LiteralPath $benchStdout | ConvertFrom-Json -ErrorAction Stop

    $profileRuns = @()
    for ($repetition = 1; $repetition -le $Repetitions; $repetition++) {
        $profileStdout = Join-Path $outputRoot "llama-cli-t$threadCount-r$repetition.stdout.txt"
        $profileStderr = Join-Path $outputRoot "llama-cli-t$threadCount-r$repetition.stderr.txt"
        $profileArgs = @(
            '-m', $modelFullPath,
            '-c', "$ContextTokens",
            '-t', "$threadCount",
            '-ngl', '0',
            '-n', "$MaxTokensForProfile",
            '--temp', '0.7',
            '--top-p', '0.8',
            '--top-k', '20',
            '--min-p', '0',
            '--repeat-penalty', '1.0',
            '--reasoning', 'on',
            '--reasoning-budget', '-1',
            '--reasoning-format', 'none',
            '--offline',
            '--single-turn',
            '--simple-io',
            '--no-display-prompt',
            '--no-warmup',
            '--color', 'off',
            '-p', $ProfilePrompt
        )

        Write-Host "llama-cli profile: threads=$threadCount repetition=$repetition/$Repetitions"
        $profileRun = Invoke-CapturedProcess -Executable $cliFullPath -ArgumentList $profileArgs -StdoutPath $profileStdout -StderrPath $profileStderr
        if ($profileRun.exit_code -ne 0) {
            throw "llama-cli profiling run failed for $threadCount threads, repetition $repetition (exit $($profileRun.exit_code)); see $profileStderr."
        }
        $timingText = Get-Content -Raw -LiteralPath $profileStderr
        $loadMatch = [regex]::Match($timingText, '(?im)^\s*load time\s*=\s*([0-9]+(?:\.[0-9]+)?)\s*ms')
        $promptMatch = [regex]::Match($timingText, '(?im)^\s*prompt eval time\s*=\s*([0-9]+(?:\.[0-9]+)?)\s*ms')
        $evalMatch = [regex]::Match($timingText, '(?im)^\s*eval time\s*=\s*([0-9]+(?:\.[0-9]+)?)\s*ms')
        $profileRun | Add-Member -NotePropertyName model_loading_time_ms -NotePropertyValue $(if ($loadMatch.Success) { [double]$loadMatch.Groups[1].Value } else { $null })
        $profileRun | Add-Member -NotePropertyName prompt_processing_time_ms -NotePropertyValue $(if ($promptMatch.Success) { [double]$promptMatch.Groups[1].Value } else { $null })
        $profileRun | Add-Member -NotePropertyName generation_time_ms -NotePropertyValue $(if ($evalMatch.Success) { [double]$evalMatch.Groups[1].Value } else { $null })
        $profileRuns += $profileRun
    }

    $loadingValues = @($profileRuns | Where-Object { $null -ne $_.model_loading_time_ms } | ForEach-Object { [double]$_.model_loading_time_ms })
    $ttftValues = @($profileRuns | Where-Object { $null -ne $_.time_to_first_stdout_byte_ms } | ForEach-Object { [double]$_.time_to_first_stdout_byte_ms })
    $memoryValues = @($profileRuns | ForEach-Object { [double]$_.peak_working_set_bytes })

    $threadResults += [pscustomobject]@{
        threads = $threadCount
        repetitions = $Repetitions
        gpu_layers = 0
        context_tokens_for_cli_profile = $ContextTokens
        prompt_tokens_for_llama_bench = $PromptTokens
        generation_tokens = $GenerationTokens
        benchmark_json_path = [System.IO.Path]::GetFileName($benchStdout)
        benchmark_stderr_path = [System.IO.Path]::GetFileName($benchStderr)
        benchmark_process_peak_working_set_bytes = $benchRun.peak_working_set_bytes
        benchmark_json = $benchJson
        cli_profile_runs = $profileRuns
        summary = [ordered]@{
            model_loading_time_ms_median = Get-Median -Values $loadingValues
            model_loading_time_ms_mean = Get-Mean -Values $loadingValues
            time_to_first_stdout_byte_ms_median = Get-Median -Values $ttftValues
            time_to_first_stdout_byte_ms_mean = Get-Mean -Values $ttftValues
            peak_working_set_bytes_median = Get-Median -Values $memoryValues
            peak_working_set_bytes_max = if ($memoryValues.Count -gt 0) { ($memoryValues | Measure-Object -Maximum).Maximum } else { $null }
        }
    }
}

$summary = [ordered]@{
    experiment_id = 'NUC-001'
    status = 'measured'
    timestamp_utc = [DateTime]::UtcNow.ToString('o')
    runtime = 'llama.cpp b12774 Windows x64 CPU'
    model_path = 'models/weights/qwen3-0.6b-q4_k_m.gguf'
    offline_mode = 'llama.cpp --offline; user manually disconnects networking before the run'
    repetitions_per_configuration = $Repetitions
    thread_configurations = $threadResults
    measurement_notes = @(
        'Peak process memory is sampled WorkingSet64 at 50 ms intervals; brief unsampled peaks may be missed.',
        'Time to first token is operationally measured as time to first byte in redirected stdout; buffering may make this an upper-bound proxy.',
        'Prompt processing and generation throughput are taken from each llama-bench JSON result; retain raw JSON and stderr files.',
        'If the CLI does not emit a parseable model load timing line, model_loading_time_ms remains null and stderr is the source record.'
    )
}
$summaryPath = Join-Path $outputRoot 'summary.json'
$summary | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $summaryPath -Encoding UTF8
Write-Host "Benchmark data and per-thread summaries saved under $outputRoot" -ForegroundColor Green
Write-Host "Machine-readable summary: $summaryPath"
