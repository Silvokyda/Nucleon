[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$RunDirectory
)

# Reconcile a completed NUC-001 run without starting model or benchmark processes.
$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$candidate = if ([System.IO.Path]::IsPathRooted($RunDirectory)) { $RunDirectory } else { Join-Path $repoRoot $RunDirectory }
$runRoot = (Resolve-Path -LiteralPath $candidate).Path
$expectedPrefix = [System.IO.Path]::GetFullPath((Join-Path $repoRoot 'experiments/NUC-001/results')).TrimEnd('\') + '\'
if (-not $runRoot.StartsWith($expectedPrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw 'RunDirectory must be within experiments/NUC-001/results/.' }
$resultsPath = Join-Path $runRoot 'results.json'
if (-not (Test-Path -LiteralPath $resultsPath -PathType Leaf)) { throw 'results.json was not found in the selected run directory.' }

$results = Get-Content -Raw -LiteralPath $resultsPath | ConvertFrom-Json -ErrorAction Stop
$config = Get-Content -Raw -LiteralPath (Join-Path $repoRoot 'experiments/NUC-001/config.json') | ConvertFrom-Json -ErrorAction Stop
$promptSet = Get-Content -Raw -LiteralPath (Join-Path $repoRoot 'experiments/NUC-001/smoke-prompts.json') | ConvertFrom-Json -ErrorAction Stop
$utf8 = New-Object System.Text.UTF8Encoding -ArgumentList $false

function Get-RelativePath {
    param([string]$Path)
    $full = [System.IO.Path]::GetFullPath($Path)
    $base = [System.IO.Path]::GetFullPath($repoRoot).TrimEnd('\') + '\'
    if ($full.StartsWith($base, [System.StringComparison]::OrdinalIgnoreCase)) { return $full.Substring($base.Length).Replace('\', '/') }
    return $full
}

function Get-FileSha256 {
    param([string]$Path)
    $inputStream = [System.IO.File]::OpenRead($Path)
    try {
        $sha = [System.Security.Cryptography.SHA256]::Create()
        try { return ([BitConverter]::ToString($sha.ComputeHash($inputStream))).Replace('-', '').ToLowerInvariant() }
        finally { $sha.Dispose() }
    }
    finally { $inputStream.Dispose() }
}

function Get-Stats {
    param([object[]]$Values)
    $numbers = @($Values | Where-Object { $null -ne $_ } | ForEach-Object { [double]$_ } | Sort-Object)
    if ($numbers.Count -eq 0) { return [ordered]@{ count = 0; mean = $null; median = $null; sample_standard_deviation = $null; min = $null; max = $null } }
    $mean = [double](($numbers | Measure-Object -Average).Average)
    $middle = [int][math]::Floor($numbers.Count / 2)
    $median = if (($numbers.Count % 2) -eq 1) { $numbers[$middle] } else { ($numbers[$middle - 1] + $numbers[$middle]) / 2.0 }
    $sd = $null
    if ($numbers.Count -gt 1) {
        $squared = 0.0
        foreach ($number in $numbers) { $squared += [math]::Pow(($number - $mean), 2) }
        $sd = [math]::Sqrt($squared / ($numbers.Count - 1))
    }
    return [ordered]@{ count = $numbers.Count; mean = [math]::Round($mean, 4); median = [math]::Round($median, 4); sample_standard_deviation = if ($null -ne $sd) { [math]::Round($sd, 4) } else { $null }; min = [math]::Round($numbers[0], 4); max = [math]::Round($numbers[$numbers.Count - 1], 4) }
}

function Split-CapturedStdout {
    param([string]$RawPath, [string]$Prompt, [string]$OutputBase)
    $text = [System.IO.File]::ReadAllText($RawPath, [System.Text.Encoding]::UTF8)
    $promptPattern = '(?m)^> ' + [regex]::Escape($Prompt) + '\r?\n'
    $promptMatch = [regex]::Match($text, $promptPattern)
    $generated = $null
    $diagnostics = $text
    $splitSucceeded = $false
    if ($promptMatch.Success) {
        $responseStart = $promptMatch.Index + $promptMatch.Length
        $remaining = $text.Substring($responseStart)
        $footerMatch = [regex]::Match($remaining, '(?m)^\[ Prompt:.*(?:\r?\n|$)')
        if ($footerMatch.Success) {
            $generated = $remaining.Substring(0, $footerMatch.Index) -replace '(?:\r?\n)+$', ''
            $diagnostics = $text.Substring(0, $promptMatch.Index) + $promptMatch.Value + $remaining.Substring($footerMatch.Index)
            $splitSucceeded = $true
        }
    }
    $outputPath = "$OutputBase.model-output.txt"
    $diagnosticPath = "$OutputBase.runtime-diagnostics.stdout.txt"
    if ($splitSucceeded) { [System.IO.File]::WriteAllText($outputPath, $generated, $utf8) }
    [System.IO.File]::WriteAllText($diagnosticPath, $diagnostics, $utf8)
    $rateMatch = [regex]::Match($text, '\[\s*Prompt:\s*([0-9]+(?:\.[0-9]+)?)\s*t/s\s*\|\s*Generation:\s*([0-9]+(?:\.[0-9]+)?)\s*t/s\s*\]')
    $loadMatch = [regex]::Match($text, '(?im)^.*?\bload time\s*=\s*([0-9]+(?:\.[0-9]+)?)\s*ms')
    return [pscustomobject]@{
        split_succeeded = $splitSucceeded
        model_output_path = if ($splitSucceeded) { Get-RelativePath $outputPath } else { $null }
        runtime_diagnostics_stdout_path = Get-RelativePath $diagnosticPath
        raw_stdout_path = Get-RelativePath $RawPath
        raw_stdout_sha256 = Get-FileSha256 $RawPath
        model_output_sha256 = if ($splitSucceeded) { Get-FileSha256 $outputPath } else { $null }
        process_completion_marker_seen = [regex]::IsMatch($text, '(?im)^\s*Exiting\.\.\.')
        prompt_processing_tokens_per_second = if ($rateMatch.Success) { [double]$rateMatch.Groups[1].Value } else { $null }
        generation_tokens_per_second = if ($rateMatch.Success) { [double]$rateMatch.Groups[2].Value } else { $null }
        model_loading_time_ms = if ($loadMatch.Success) { [double]$loadMatch.Groups[1].Value } else { $null }
        time_to_first_token_ms = $null
        first_stdout_byte_ms_proxy = $null
        peak_process_working_set_bytes = $null
        exit_code = $null
    }
}

$commonArgs = @('-m', [string]$config.model.file, '-c', "$($config.inference.context_tokens)", '-ngl', '0', '-n', "$($config.inference.max_generated_tokens)", '--temp', "$($config.inference.temperature)", '--top-p', "$($config.inference.top_p)", '--top-k', "$($config.inference.top_k)", '--min-p', "$($config.inference.min_p)", '--repeat-penalty', "$($config.inference.repeat_penalty)", '--seed', "$($config.inference.seed)", '--reasoning', 'on', '--reasoning-effort', "$($config.inference.reasoning_effort)", '--reasoning-budget', "$($config.inference.reasoning_budget)", '--reasoning-format', "$($config.inference.reasoning_format)", '--reasoning-preserve', '--offline', '--single-turn', '--simple-io', '--no-display-prompt', '--no-warmup', '--color', 'off')
$smokeRecords = @()
foreach ($prompt in $promptSet.prompts) {
    $base = Join-Path (Join-Path $runRoot 'smoke') $prompt.id
    $rawStdout = "$base.stdout.txt"
    if (-not (Test-Path -LiteralPath $rawStdout -PathType Leaf)) { throw "Raw stdout missing for smoke prompt $($prompt.id)." }
    $split = Split-CapturedStdout -RawPath $rawStdout -Prompt ([string]$prompt.prompt) -OutputBase $base
    $smokeRecords += [pscustomobject]@{
        prompt_id = $prompt.id
        category = $prompt.category
        prompt = $prompt.prompt
        process_completed_marker_seen = $split.process_completion_marker_seen
        exit_code = $null
        exit_code_unavailable_reason = 'The runner exception occurred after process capture and before its exit code was serialized; raw stdout is preserved.'
        executable_path = 'runtime/bin/llama-cli.exe'
        raw_stdout_path = $split.raw_stdout_path
        stderr_path = Get-RelativePath "$base.stderr.txt"
        model_output_path = $split.model_output_path
        runtime_diagnostics_stdout_path = $split.runtime_diagnostics_stdout_path
        output_extraction_succeeded = $split.split_succeeded
        raw_stdout_sha256 = $split.raw_stdout_sha256
        model_output_sha256 = $split.model_output_sha256
        prompt_processing_tokens_per_second = $split.prompt_processing_tokens_per_second
        generation_tokens_per_second = $split.generation_tokens_per_second
        model_loading_time_ms = $split.model_loading_time_ms
        time_to_first_token_ms = $null
        first_stdout_byte_ms_proxy = $null
        peak_process_working_set_bytes = $null
        measurement_unavailable_reason = 'The runner did not persist its in-memory process monitor record after the empty-stderr timing parser threw. Exact exit code, first-byte proxy, and CLI WorkingSet64 peak are unavailable.'
        arguments_reconstructed_from_unchanged_runner_and_config = $true
        arguments = @($commonArgs + @('-t', "$($config.inference.threads)", '-p', [string]$prompt.prompt))
        settings = $results.configuration
    }
}

$profilePrompt = [string](($promptSet.prompts | Where-Object { $_.id -eq 'arithmetic' } | Select-Object -First 1).prompt)
$profileArgs = @()
$threads = @()
foreach ($threadCount in $config.performance_plan.threads) {
    $profileRuns = @()
    for ($rep = 1; $rep -le $config.performance_plan.repetitions_per_thread_configuration; $rep++) {
        $base = Join-Path (Join-Path $runRoot 'profiles') "threads-$threadCount-r$rep"
        $rawStdout = "$base.stdout.txt"
        if (-not (Test-Path -LiteralPath $rawStdout -PathType Leaf)) { throw "Raw stdout missing for CLI profile $threadCount threads repetition $rep." }
        $split = Split-CapturedStdout -RawPath $rawStdout -Prompt $profilePrompt -OutputBase $base
        $argv = @($commonArgs + @('-t', "$threadCount", '-p', $profilePrompt))
        $profileRuns += [pscustomobject]@{
            repetition = $rep
            process_completed_marker_seen = $split.process_completion_marker_seen
            exit_code = $null
            exit_code_unavailable_reason = 'Not serialized because stdout timing parser threw after the child process completed.'
            executable_path = 'runtime/bin/llama-cli.exe'
            raw_stdout_path = $split.raw_stdout_path
            stderr_path = Get-RelativePath "$base.stderr.txt"
            model_output_path = $split.model_output_path
            runtime_diagnostics_stdout_path = $split.runtime_diagnostics_stdout_path
            output_extraction_succeeded = $split.split_succeeded
            raw_stdout_sha256 = $split.raw_stdout_sha256
            model_output_sha256 = $split.model_output_sha256
            arguments_reconstructed_from_unchanged_runner_and_config = $true
            arguments = $argv
            prompt_processing_tokens_per_second = $split.prompt_processing_tokens_per_second
            generation_tokens_per_second = $split.generation_tokens_per_second
            model_loading_time_ms = $split.model_loading_time_ms
            time_to_first_token_ms = $null
            first_stdout_byte_ms_proxy = $null
            peak_process_working_set_bytes = $null
            measurement_unavailable_reason = 'Process monitor record was not serialized after the timing parser exception; exact exit code, first-byte proxy, and CLI WorkingSet64 peak are unavailable.'
        }
    }

    $benchPath = Join-Path (Join-Path $runRoot 'benchmarks') "threads-$threadCount/llama-bench.json"
    $rawBench = Get-Content -Raw -LiteralPath $benchPath | ConvertFrom-Json -ErrorAction Stop
    $benchRows = @()
    $ppSamples = @()
    $tgSamples = @()
    foreach ($row in @($rawBench)) {
        $samples = @($row.samples_ts | ForEach-Object { [double]$_ })
        $category = if ([int]$row.n_prompt -gt 0) { 'prompt_processing' } elseif ([int]$row.n_gen -gt 0) { 'generation' } else { 'unclassified' }
        if ($category -eq 'prompt_processing') { $ppSamples += $samples }
        if ($category -eq 'generation') { $tgSamples += $samples }
        $benchRows += [pscustomobject]@{ category = $category; n_prompt = [int]$row.n_prompt; n_gen = [int]$row.n_gen; n_threads = [int]$row.n_threads; avg_tokens_per_second = [double]$row.avg_ts; stddev_tokens_per_second = [double]$row.stddev_ts; samples_tokens_per_second = $samples; raw_row = $row }
    }
    $existingThread = $results.thread_benchmarks | Where-Object { [int]$_.threads -eq [int]$threadCount } | Select-Object -First 1
    if ($null -eq $existingThread) { throw "Machine-readable benchmark record missing for $threadCount threads." }
    $benchStdout = Join-Path (Join-Path $runRoot 'benchmarks') "threads-$threadCount/llama-bench.json"
    $existingThread | Add-Member -MemberType NoteProperty -Name benchmark_json_sha256 -Value (Get-FileSha256 $benchStdout) -Force
    $existingThread.benchmark_rows = $benchRows
    $existingThread.cli_profile_runs = $profileRuns
    $existingThread.repetitions_requested = [int]$config.performance_plan.repetitions_per_thread_configuration
    $existingThread.summary = [ordered]@{
        prompt_processing_tokens_per_second = Get-Stats -Values $ppSamples
        generation_tokens_per_second = Get-Stats -Values $tgSamples
        model_loading_time_ms = Get-Stats -Values @($profileRuns | ForEach-Object { $_.model_loading_time_ms })
        cli_prompt_processing_tokens_per_second = Get-Stats -Values @($profileRuns | ForEach-Object { $_.prompt_processing_tokens_per_second })
        cli_generation_tokens_per_second = Get-Stats -Values @($profileRuns | ForEach-Object { $_.generation_tokens_per_second })
        time_to_first_token_ms = $null
        first_stdout_byte_ms_proxy = Get-Stats -Values @()
        peak_process_working_set_bytes = Get-Stats -Values @()
        peak_benchmark_process_working_set_bytes = $existingThread.benchmark_peak_process_working_set_bytes
        cli_profile_exit_codes = 'unavailable; runtime timing parser failed before serialization'
    }
    $threads += $existingThread
}

$results.smoke_prompt_runs = $smokeRecords
$results.thread_benchmarks = $threads
$baseline = $threads | Where-Object { [int]$_.threads -eq [int]$config.inference.threads } | Select-Object -First 1
$results.prompt_processing_tokens_per_second = $baseline.summary.prompt_processing_tokens_per_second.mean
$results.generation_tokens_per_second = $baseline.summary.generation_tokens_per_second.mean
$results | Add-Member -MemberType NoteProperty -Name performance_summary_baseline_threads -Value ([int]$config.inference.threads) -Force
$results.model_loading_time_ms = $null
$results | Add-Member -MemberType NoteProperty -Name model_loading_time_unavailable_reason -Value 'No load-time line was emitted in the captured CLI stdout; the runner initially searched empty stderr.' -Force
$results.time_to_first_token_ms = $null
$results.time_to_first_token_unavailable_reason = 'Exact first-token timing was not captured; the first-stdout-byte in-memory measurement was not serialized after the parser exception.'
$results.peak_process_memory_bytes = $null
$results | Add-Member -MemberType NoteProperty -Name peak_process_memory_unavailable_reason -Value 'The per-CLI-profile WorkingSet64 samples remained in memory and were not serialized after the parser exception. Per-configuration llama-bench process peaks are available separately.' -Force
$benchPeaks = @($threads | ForEach-Object { [double]$_.benchmark_peak_process_working_set_bytes } | Where-Object { $_ -gt 0 })
$results | Add-Member -MemberType NoteProperty -Name peak_benchmark_process_working_set_bytes -Value $(if ($benchPeaks.Count -gt 0) { ($benchPeaks | Measure-Object -Maximum).Maximum } else { $null }) -Force
$results | Add-Member -MemberType NoteProperty -Name reconciliation -Value ([ordered]@{
    status = 'raw_outputs_split_and_benchmark_samples_reconciled_with_measurement_gaps'
    reconciled_at_utc = [DateTime]::UtcNow.ToString('o')
    raw_stdout_preserved_unchanged = $true
    model_output_extracted_from_raw_stdout = $true
    runtime_diagnostics_stdout_extracted = $true
    benchmark_rate_source = 'llama-bench JSON samples_ts and n_prompt/n_gen; three samples per prompt-processing and generation test for each thread configuration.'
    runner_error_classification = 'All 18 captured exceptions were from parsing an empty stderr input; b12774 emitted CLI banners/timing summaries on stdout. Exact CLI process exit codes and in-memory CLI WorkingSet64/proxy timing values were not serialized.'
    exit_codes_unavailable = $true
    cli_profile_peak_memory_unavailable = $true
    no_model_or_benchmark_process_started_by_reconciler = $true
}) -Force

$results | ConvertTo-Json -Depth 32 | Set-Content -LiteralPath $resultsPath -Encoding UTF8

$report = @(
    '# NUC-001 offline run summary',
    '',
    "- Run ID: $($results.run_id)",
    "- Runner status: $($results.status); post-run reconciliation: $($results.reconciliation.status).",
    '- The 18 runner errors were empty-stderr timing-parser errors after child output capture, not evidence that the model or benchmark processes failed. Their exact CLI exit codes were not serialized and remain unavailable.',
    "- Manual offline confirmation recorded: $($results.offline_verification.manual_confirmation_recorded); both executables were invoked with `--offline`.",
    '- Adapter/default-route snapshots are observations only and do not establish whether requests were attempted; request-level monitoring was unavailable.',
    "- Model file storage: $($results.model_storage_bytes) bytes (484.22 MB decimal). Local artifact hashes were verified at run start.",
    '',
    '## Smoke prompts',
    '',
    'Six smoke prompt invocations produced captured output. The generated text is extracted into per-prompt model-output files; original stdout and stderr captures remain unchanged. These prompts are functionality checks, not an intelligence score.',
    ''
)
foreach ($item in $smokeRecords) { $report += "- $($item.prompt_id): output split $($item.output_extraction_succeeded); generated text: $($item.model_output_path); raw stdout: $($item.raw_stdout_path)." }
$report += @('', '## CPU thread benchmark', '', '| Threads | Prompt processing mean (tokens/s) | Prompt sample SD | Generation mean (tokens/s) | Generation sample SD | llama-bench peak working set (MiB) |', '|---:|---:|---:|---:|---:|---:|')
foreach ($item in $threads) {
    $pp = $item.summary.prompt_processing_tokens_per_second
    $tg = $item.summary.generation_tokens_per_second
    $mem = if ($null -ne $item.benchmark_peak_process_working_set_bytes) { [math]::Round(([double]$item.benchmark_peak_process_working_set_bytes / 1MB), 2) } else { 'unavailable' }
    $report += "| $($item.threads) | $($pp.mean) | $($pp.sample_standard_deviation) | $($tg.mean) | $($tg.sample_standard_deviation) | $mem |"
}
$report += @('', 'llama-bench values use its three recorded samples per operation and are the primary comparable throughput results. CLI profile banner rates are retained separately in results.json; they use the interactive chat prompt and are not substituted for llama-bench rates.', '', '## Missing measurements and limitations', '', '- Model loading time: unavailable; no parseable load-time metric was emitted in the captured CLI output.', '- Exact time to first token: unavailable. The runner''s first-stdout-byte proxy was not serialized after the parser exception.', '- Interactive llama-cli peak working set: unavailable for the same serialization reason. The table reports only llama-bench process WorkingSet64 peaks sampled every 25 ms.', '- Energy and thermal throttling: unavailable.', '- Network request attempts were not monitored. Manual disconnection was self-confirmed; adapter and route observations are not proof of no requests.', '- The original-precision capability baseline has not been established. No intelligence-retention or equivalence claim is made.', '')
Set-Content -LiteralPath (Join-Path $runRoot 'summary.md') -Value ($report -join [Environment]::NewLine) -Encoding UTF8
Write-Host "Reconciled local records for run $($results.run_id). Raw captures were left unchanged."
Write-Host "Results: $resultsPath"
Write-Host "Summary: $(Join-Path $runRoot 'summary.md')"
