[CmdletBinding()]
param(
    [switch]$PreflightOnly
)

# Self-contained NUC-001 local runner. It never downloads files or changes network settings.
$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$configPath = Join-Path $repoRoot 'experiments/NUC-001/config.json'
$promptsPath = Join-Path $repoRoot 'experiments/NUC-001/smoke-prompts.json'
$manifestPath = Join-Path $repoRoot 'experiments/NUC-001/artifact-manifest.json'
$runId = (Get-Date).ToString('yyyyMMdd-HHmmss-fff')
$runRoot = Join-Path $repoRoot "experiments/NUC-001/results/run-$runId"
$smokeRoot = Join-Path $runRoot 'smoke'
$benchmarkRoot = Join-Path $runRoot 'benchmarks'
$profileRoot = Join-Path $runRoot 'profiles'
New-Item -ItemType Directory -Path $smokeRoot, $benchmarkRoot, $profileRoot -Force | Out-Null

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    $stream = [System.IO.File]::OpenRead($Path)
    try {
        $algorithm = [System.Security.Cryptography.SHA256]::Create()
        try { return ([BitConverter]::ToString($algorithm.ComputeHash($stream))).Replace('-', '').ToLowerInvariant() }
        finally { $algorithm.Dispose() }
    }
    finally { $stream.Dispose() }
}

function Get-Value {
    param($Object, [string]$Name, $Default = $null)
    if ($null -eq $Object) { return $Default }
    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property -or $null -eq $property.Value) { return $Default }
    return $property.Value
}

function Get-Stats {
    param([object[]]$Values)
    $numbers = @($Values | Where-Object { $null -ne $_ } | ForEach-Object { [double]$_ } | Sort-Object)
    if ($numbers.Count -eq 0) {
        return [ordered]@{ count = 0; mean = $null; median = $null; min = $null; max = $null }
    }
    $middle = [int][math]::Floor($numbers.Count / 2)
    $median = if (($numbers.Count % 2) -eq 1) { $numbers[$middle] } else { ($numbers[$middle - 1] + $numbers[$middle]) / 2.0 }
    return [ordered]@{
        count = $numbers.Count
        mean = [math]::Round((($numbers | Measure-Object -Average).Average), 4)
        median = [math]::Round($median, 4)
        min = [math]::Round($numbers[0], 4)
        max = [math]::Round($numbers[$numbers.Count - 1], 4)
    }
}

function Get-RepoRelativePath {
    param([string]$Path)
    $fullPath = [System.IO.Path]::GetFullPath($Path)
    $rootWithSeparator = [System.IO.Path]::GetFullPath($repoRoot).TrimEnd('\') + '\'
    if ($fullPath.StartsWith($rootWithSeparator, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $fullPath.Substring($rootWithSeparator.Length).Replace('\', '/')
    }
    return $fullPath
}

function Get-NetworkSnapshot {
    $adapterRecords = @()
    $routeRecords = @()
    $adapterError = $null
    $routeError = $null
    try {
        $adapterRecords = @(Get-NetAdapter -IncludeHidden -ErrorAction Stop | Select-Object Name, InterfaceDescription, InterfaceIndex, Status, MediaConnectionState, LinkSpeed, MacAddress, Virtual)
    }
    catch {
        $adapterError = $_.Exception.Message
        try { $adapterRecords = @(Get-CimInstance Win32_NetworkAdapter -ErrorAction Stop | Select-Object NetConnectionID, Name, NetEnabled, Availability, Status, MACAddress) }
        catch { $adapterError += '; CIM fallback: ' + $_.Exception.Message }
    }
    try {
        $routeRecords = @(Get-NetRoute -PolicyStore ActiveStore -ErrorAction Stop | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' -or $_.DestinationPrefix -eq '::/0' } | Select-Object DestinationPrefix, NextHop, InterfaceAlias, InterfaceIndex, RouteMetric, State, PolicyStore)
    }
    catch { $routeError = $_.Exception.Message }
    return [ordered]@{
        observed_at_local = (Get-Date).ToString('o')
        adapters = $adapterRecords
        adapters_query_error = $adapterError
        active_store_default_routes = $routeRecords
        routes_query_error = $routeError
        interpretation = 'Read-only adapter and route observations only. These do not establish whether any network request was attempted or prove network isolation.'
    }
}

function Quote-ProcessArgument {
    param([string]$Value)
    if ($Value -notmatch '[\s"]') { return $Value }
    $escaped = [regex]::Replace($Value, '(\\*)"', '$1$1\"')
    $escaped = [regex]::Replace($escaped, '(\\+)$', '$1$1')
    return '"' + $escaped + '"'
}

function Invoke-ObservedProcess {
    param(
        [Parameter(Mandatory = $true)][string]$Executable,
        [Parameter(Mandatory = $true)][string[]]$ArgumentList,
        [Parameter(Mandatory = $true)][string]$StdoutPath,
        [Parameter(Mandatory = $true)][string]$StderrPath,
        [string]$ProgressLabel = 'Local process'
    )
    $argumentLine = (($ArgumentList | ForEach-Object { Quote-ProcessArgument -Value $_ }) -join ' ')
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = $Executable
    $startInfo.Arguments = $argumentLine
    $startInfo.WorkingDirectory = $repoRoot
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $startInfo
    $stdoutStream = [System.IO.File]::Open($StdoutPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::ReadWrite)
    $stderrStream = [System.IO.File]::Open($StderrPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::ReadWrite)
    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        if (-not $process.Start()) { throw "Could not start $Executable" }
        $stdoutTask = $process.StandardOutput.BaseStream.CopyToAsync($stdoutStream)
        $stderrTask = $process.StandardError.BaseStream.CopyToAsync($stderrStream)
        $peakWorkingSet = 0L
        $firstStdoutByteMs = $null
        $nextProgressSeconds = 15.0
        while (-not $process.HasExited) {
            $process.Refresh()
            if ($process.WorkingSet64 -gt $peakWorkingSet) { $peakWorkingSet = $process.WorkingSet64 }
            if ($null -eq $firstStdoutByteMs -and $stdoutStream.Length -gt 0) { $firstStdoutByteMs = [math]::Round($watch.Elapsed.TotalMilliseconds, 3) }
            if ($watch.Elapsed.TotalSeconds -ge $nextProgressSeconds) {
                Write-Host "$ProgressLabel still running; elapsed=$([math]::Round($watch.Elapsed.TotalSeconds, 0))s, sampled working set=$([math]::Round($process.WorkingSet64 / 1MB, 1)) MiB." -ForegroundColor DarkGray
                $nextProgressSeconds += 15.0
            }
            Start-Sleep -Milliseconds 25
        }
        $process.WaitForExit()
        $stdoutTask.Wait()
        $stderrTask.Wait()
        $process.Refresh()
        try { if ($process.WorkingSet64 -gt $peakWorkingSet) { $peakWorkingSet = $process.WorkingSet64 } } catch { }
        $watch.Stop()
        $exitCode = $process.ExitCode
    }
    finally {
        $stdoutStream.Dispose()
        $stderrStream.Dispose()
        $process.Dispose()
    }
    return [pscustomobject]@{
        exit_code = $exitCode
        executable_path = Get-RepoRelativePath -Path $Executable
        working_directory = Get-RepoRelativePath -Path $repoRoot
        wall_time_ms = [math]::Round($watch.Elapsed.TotalMilliseconds, 3)
        peak_process_working_set_bytes = $peakWorkingSet
        first_stdout_byte_ms_proxy = $firstStdoutByteMs
        time_to_first_token_ms = $null
        time_to_first_token_unavailable_reason = 'Exact token emission timing is not exposed by this runner. First stdout byte is retained as an explicitly weaker proxy; process/file buffering can affect it.'
        stdout_path = Get-RepoRelativePath -Path $StdoutPath
        stderr_path = Get-RepoRelativePath -Path $StderrPath
        arguments = $ArgumentList
        argument_line = $argumentLine
    }
}

function Get-CliTimingMetrics {
    param([string]$DiagnosticPath, [string]$StandardOutputPath)
    $text = ''
    foreach ($path in @($StandardOutputPath, $DiagnosticPath)) {
        if (-not [string]::IsNullOrWhiteSpace($path) -and (Test-Path -LiteralPath $path) -and (Get-Item -LiteralPath $path).Length -gt 0) {
            $text += [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8) + "`n"
        }
    }
    $number = '([0-9]+(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?)'
    $loadMatch = [regex]::Match($text, '(?im)^.*?\bload time\s*=\s*' + $number + '\s*ms')
    $promptMatch = [regex]::Match($text, '(?im)^.*?\bprompt eval time\s*=\s*' + $number + '\s*ms\s*/\s*([0-9]+)\s*tokens.*?,\s*' + $number + '\s*tokens per second')
    $generationMatch = [regex]::Match($text, '(?im)^.*?(?<!prompt )\beval time\s*=\s*' + $number + '\s*ms\s*/\s*([0-9]+)\s*(?:tokens|runs).*?,\s*' + $number + '\s*tokens per second')
    $bannerMatch = [regex]::Match($text, '\[\s*Prompt:\s*([0-9]+(?:\.[0-9]+)?)\s*t/s\s*\|\s*Generation:\s*([0-9]+(?:\.[0-9]+)?)\s*t/s\s*\]')
    $promptRate = if ($promptMatch.Success) { [double]$promptMatch.Groups[3].Value } elseif ($bannerMatch.Success) { [double]$bannerMatch.Groups[1].Value } else { $null }
    $generationRate = if ($generationMatch.Success) { [double]$generationMatch.Groups[3].Value } elseif ($bannerMatch.Success) { [double]$bannerMatch.Groups[2].Value } else { $null }
    return [ordered]@{
        model_loading_time_ms = if ($loadMatch.Success) { [double]$loadMatch.Groups[1].Value } else { $null }
        prompt_processing_time_ms = if ($promptMatch.Success) { [double]$promptMatch.Groups[1].Value } else { $null }
        prompt_processing_tokens = if ($promptMatch.Success) { [int]$promptMatch.Groups[2].Value } else { $null }
        prompt_processing_tokens_per_second = $promptRate
        generation_time_ms = if ($generationMatch.Success) { [double]$generationMatch.Groups[1].Value } else { $null }
        generation_tokens = if ($generationMatch.Success) { [int]$generationMatch.Groups[2].Value } else { $null }
        generation_tokens_per_second = $generationRate
    }
}

function Get-ChatTemplateMetadataExcerpt {
    param([string[]]$DiagnosticPaths)
    $lines = @()
    foreach ($path in $DiagnosticPaths) {
        if ((Test-Path -LiteralPath $path -PathType Leaf) -and (Get-Item -LiteralPath $path).Length -gt 0) {
            $lines += [System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8) | Where-Object { $_ -match '(?i)tokenizer\.chat_template' }
        }
    }
    return $lines
}

function Save-CliOutputSections {
    param([string]$RawStdoutPath, [string]$Prompt)
    $base = $RawStdoutPath -replace '\.stdout\.txt$', ''
    $text = [System.IO.File]::ReadAllText($RawStdoutPath, [System.Text.Encoding]::UTF8)
    $promptMatch = [regex]::Match($text, '(?m)^> ' + [regex]::Escape($Prompt) + '\r?\n')
    $split = $false
    $outputPath = "$base.model-output.txt"
    $diagnosticsPath = "$base.runtime-diagnostics.stdout.txt"
    $diagnostics = $text
    if ($promptMatch.Success) {
        $responseStart = $promptMatch.Index + $promptMatch.Length
        $remaining = $text.Substring($responseStart)
        $footerMatch = [regex]::Match($remaining, '(?m)^\[ Prompt:.*(?:\r?\n|$)')
        if ($footerMatch.Success) {
            $generatedText = $remaining.Substring(0, $footerMatch.Index) -replace '(?:\r?\n)+$', ''
            $diagnostics = $text.Substring(0, $promptMatch.Index) + $promptMatch.Value + $remaining.Substring($footerMatch.Index)
            [System.IO.File]::WriteAllText($outputPath, $generatedText, (New-Object System.Text.UTF8Encoding -ArgumentList $false))
            $split = $true
        }
    }
    [System.IO.File]::WriteAllText($diagnosticsPath, $diagnostics, (New-Object System.Text.UTF8Encoding -ArgumentList $false))
    return [pscustomobject]@{ output_path = if ($split) { Get-RepoRelativePath -Path $outputPath } else { $null }; diagnostics_stdout_path = Get-RepoRelativePath -Path $diagnosticsPath; split_succeeded = $split }
}

function Save-RunFiles {
    $results | ConvertTo-Json -Depth 24 | Set-Content -LiteralPath (Join-Path $runRoot 'results.json') -Encoding UTF8
    $lines = @(
        '# NUC-001 offline run summary',
        '',
        "- Run ID: $runId",
        "- Status: $($results.status)",
        "- Model SHA-256 verified at run start: $($results.artifacts.model.local_sha256_verified)",
        "- llama.cpp: $($results.artifacts.runtime.release) ($($results.artifacts.runtime.build_identifier)); CPU, zero GPU layers",
        "- Manual offline confirmation recorded: $($results.offline_verification.manual_confirmation_recorded)",
        '- Adapter/route snapshots are observations only and do not prove no network requests were attempted.',
        '- Exact time to first token: unavailable; first stdout byte is recorded only as a proxy.',
        '- Energy and thermal measurements: unavailable.',
        '- This smoke run is not a statistically meaningful intelligence evaluation. Original-precision capability baseline is not established.',
        '',
        '## Smoke prompts',
        ''
    )
    foreach ($item in $results.smoke_prompt_runs) {
        $lines += "- $($item.prompt_id): exit=$($item.exit_code); stdout=$($item.stdout_path); stderr=$($item.stderr_path)"
    }
    $lines += @('', '## Thread benchmarks', '', '| Threads | Prompt processing (tokens/s) | Generation (tokens/s) | CLI load time median (ms) | First stdout byte proxy median (ms) | Peak CLI working set max (bytes) |', '|---:|---:|---:|---:|---:|---:|')
    foreach ($item in $results.thread_benchmarks) {
        $pp = if ($null -ne $item.summary.prompt_processing_tokens_per_second.mean) { $item.summary.prompt_processing_tokens_per_second.mean } else { 'unavailable' }
        $tg = if ($null -ne $item.summary.generation_tokens_per_second.mean) { $item.summary.generation_tokens_per_second.mean } else { 'unavailable' }
        $load = if ($null -ne $item.summary.model_loading_time_ms.median) { $item.summary.model_loading_time_ms.median } else { 'unavailable' }
        $first = if ($null -ne $item.summary.first_stdout_byte_ms_proxy.median) { $item.summary.first_stdout_byte_ms_proxy.median } else { 'unavailable' }
        $memory = if ($null -ne $item.summary.peak_process_working_set_bytes.max) { $item.summary.peak_process_working_set_bytes.max } else { 'unavailable' }
        $lines += "| $($item.threads) | $pp | $tg | $load | $first | $memory |"
    }
    $lines += @('', 'Rates come from llama-bench JSON where parseable; per-run raw JSON and CLI logs are retained beside this report. Loading and memory are measured by separate repeated llama-cli profile runs. First stdout byte is not exact TTFT. Missing values remain null in results.json.', '')
    Set-Content -LiteralPath (Join-Path $runRoot 'summary.md') -Value ($lines -join [Environment]::NewLine) -Encoding UTF8
}

if (-not (Test-Path -LiteralPath $configPath -PathType Leaf) -or -not (Test-Path -LiteralPath $promptsPath -PathType Leaf) -or -not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw 'NUC-001 config, prompt set, or artifact manifest is missing.' }
$config = Get-Content -Raw -LiteralPath $configPath | ConvertFrom-Json -ErrorAction Stop
$promptSet = Get-Content -Raw -LiteralPath $promptsPath | ConvertFrom-Json -ErrorAction Stop
$manifest = Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json -ErrorAction Stop
$modelPath = [string]$config.model.file
$modelFullPath = Join-Path $repoRoot $modelPath
$cliPath = Join-Path $repoRoot $config.runtime.cli_path
$benchPath = Join-Path $repoRoot $config.runtime.benchmark_path
$archivePath = Join-Path $repoRoot (Join-Path 'runtime/downloads' $config.runtime.archive)
$expectedThreads = @($config.performance_plan.threads | ForEach-Object { [int]$_ })
$minimumRepetitions = [int]$config.performance_plan.repetitions_per_thread_configuration_min
$expectedRepetitions = [int]$config.performance_plan.repetitions_per_thread_configuration
$benchmarkPromptTokens = [int]$config.performance_plan.prompt_tokens
$benchmarkGenerationTokens = [int]$config.performance_plan.generation_tokens
$generationSettings = $config.inference
$smokeSettings = $promptSet.generation_settings

foreach ($path in @($modelFullPath, $cliPath, $benchPath, $archivePath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required verified local artifact missing: $path. This runner will not download or install anything." }
}
if ($expectedThreads.Count -ne 4 -or (($expectedThreads -join ',') -ne '1,2,4,8')) { throw 'NUC-001 requires thread configurations 1,2,4,8 in config.json.' }
if ($expectedRepetitions -lt 3 -or $expectedRepetitions -lt $minimumRepetitions) { throw 'NUC-001 requires at least three repetitions per thread configuration and must meet the configured minimum.' }
if ([int]$generationSettings.gpu_layers -ne 0 -or [int]$generationSettings.context_tokens -ne 2048) { throw 'Expected NUC-001 CPU-only settings (zero GPU layers, context 2048) are absent from config.json.' }
if ($promptSet.prompts.Count -ne 6) { throw 'NUC-001 smoke prompt file must contain exactly the six established prompts.' }
if ([int]$smokeSettings.seed -ne [int]$generationSettings.seed -or [int]$smokeSettings.context_tokens -ne [int]$generationSettings.context_tokens -or [int]$smokeSettings.threads_initial -ne [int]$generationSettings.threads -or [int]$smokeSettings.max_generated_tokens -ne [int]$generationSettings.max_generated_tokens -or [double]$smokeSettings.temperature -ne [double]$generationSettings.temperature -or [double]$smokeSettings.top_p -ne [double]$generationSettings.top_p -or [int]$smokeSettings.top_k -ne [int]$generationSettings.top_k -or [double]$smokeSettings.min_p -ne [double]$generationSettings.min_p -or [double]$smokeSettings.repeat_penalty -ne [double]$generationSettings.repeat_penalty -or [int]$smokeSettings.reasoning_budget -ne [int]$generationSettings.reasoning_budget -or [string]$smokeSettings.reasoning_effort -ne [string]$generationSettings.reasoning_effort -or [string]$smokeSettings.reasoning_format -ne [string]$generationSettings.reasoning_format) { throw 'The smoke-prompts generation settings and experiment config differ; resolve the mismatch before execution.' }

$modelHash = Get-Sha256 -Path $modelFullPath
$runtimeArchiveHash = Get-Sha256 -Path $archivePath
$modelHashMatch = $modelHash -eq $manifest.model.sha256
$runtimeHashMatch = $runtimeArchiveHash -eq $manifest.runtime.available_windows_cpu_build.published_sha256
if (-not $modelHashMatch -or -not $runtimeHashMatch) { throw 'Local artifact checksum mismatch; no inference will run.' }

$hardware = [ordered]@{
    computer = Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer, Model, TotalPhysicalMemory
    processors = @(Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed)
    operating_system = Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, BuildNumber, OSArchitecture, LastBootUpTime
    power_mode = $null
    power_mode_unavailable_reason = 'Not collected by this runner.'
}

$results = [ordered]@{
    experiment_id = 'NUC-001'
    run_id = $runId
    status = 'preflight'
    started_at_local = (Get-Date).ToString('o')
    started_at_utc = [DateTime]::UtcNow.ToString('o')
        run_directory = Get-RepoRelativePath -Path $runRoot
    artifacts = [ordered]@{
        model = [ordered]@{ repository = $manifest.model.repository; revision = $manifest.model.revision; filename = $manifest.model.filename; local_path = $config.model.file; license = $manifest.model.declared_license; quantization = $manifest.model.quantization; size_bytes = (Get-Item $modelFullPath).Length; expected_sha256 = $manifest.model.sha256; local_sha256 = $modelHash; local_sha256_verified = $modelHashMatch }
        runtime = [ordered]@{ repository = $manifest.runtime.stable_release.repository; release = $manifest.runtime.available_windows_cpu_build.tag; prerelease = $manifest.runtime.available_windows_cpu_build.prerelease; build_identifier = $manifest.runtime.available_windows_cpu_build.commit; architecture = $manifest.runtime.available_windows_cpu_build.architecture; archive_size_bytes = (Get-Item $archivePath).Length; archive_expected_sha256 = $manifest.runtime.available_windows_cpu_build.published_sha256; archive_local_sha256 = $runtimeArchiveHash; archive_local_sha256_verified = $runtimeHashMatch; cli_version_output_path = 'preflight/llama-cli-version.stdout.txt'; bench_version_output_path = 'preflight/llama-bench-version.stdout.txt' }
    }
    hardware = $hardware
    configuration = [ordered]@{
        context_tokens = [int]$generationSettings.context_tokens
        initial_threads = [int]$generationSettings.threads
        thread_sweep = $expectedThreads
        repetitions_per_thread_configuration = $expectedRepetitions
        gpu_layers = [int]$generationSettings.gpu_layers
        max_generated_tokens = [int]$generationSettings.max_generated_tokens
        temperature = [double]$generationSettings.temperature
        top_p = [double]$generationSettings.top_p
        top_k = [int]$generationSettings.top_k
        min_p = [double]$generationSettings.min_p
        repeat_penalty = [double]$generationSettings.repeat_penalty
        seed = [int]$generationSettings.seed
        reasoning_mode = 'on'
        reasoning_effort = [string]$generationSettings.reasoning_effort
        reasoning_budget = [int]$generationSettings.reasoning_budget
        reasoning_format = [string]$generationSettings.reasoning_format
        reasoning_trace_preservation = [bool]$generationSettings.reasoning_trace_preservation
        chat_template = [ordered]@{ source = 'embedded model GGUF metadata'; override = $false; template_name = $null; template_content = $null; runtime_metadata_excerpt = @(); note = 'llama.cpp runtime default is used; exact template text/name is not separately extracted by this runner unless emitted in runtime diagnostics.' }
        benchmark_prompt_tokens = $benchmarkPromptTokens
        benchmark_generation_tokens = $benchmarkGenerationTokens
        benchmark_context_tokens = $null
        benchmark_context_unavailable_reason = 'llama-bench b12774 help exposes prompt/generation sizes but no context-size option; CLI profile runs explicitly use the configured 2048-token context.'
        benchmark_method = 'llama-bench prompt-processing and token-generation tests; sampler/chat-template settings are not applicable to llama-bench throughput kernels.'
        smoke_prompt_source = 'experiments/NUC-001/smoke-prompts.json'
        config_source = 'experiments/NUC-001/config.json'
    }
    offline_verification = [ordered]@{
        manual_confirmation_recorded = $false
        confirmation_phrase = $null
        llama_cli_offline_flag_used = $true
        llama_bench_offline_flag_used = $true
        network_adapters_before = Get-NetworkSnapshot
        default_routes_before = $null
        network_adapters_after = $null
        default_routes_after = $null
        network_request_observation = $null
        network_request_observation_unavailable_reason = 'No packet capture, firewall enforcement, or request-level tracing is performed by this runner. Adapter and route state alone do not prove whether network requests were attempted.'
    }
    model_storage_bytes = (Get-Item $modelPath).Length
    prompt_processing_tokens_per_second = $null
    generation_tokens_per_second = $null
    model_loading_time_ms = $null
    time_to_first_token_ms = $null
    time_to_first_token_unavailable_reason = 'Exact first-token timing is not exposed by the selected invocation. A first stdout byte proxy is recorded per process and is not equivalent to TTFT.'
    peak_process_memory_bytes = $null
    energy_measurement = $null
    energy_unavailable_reason = 'No power/energy measurement instrumentation is used.'
    thermal_throttling_observation = $null
    thermal_unavailable_reason = 'No thermal or throttling sensors are queried.'
    smoke_prompt_runs = @()
    thread_benchmarks = @()
    errors = @()
}
$results.offline_verification.default_routes_before = $results.offline_verification.network_adapters_before.active_store_default_routes

$preflightRoot = Join-Path $runRoot 'preflight'
New-Item -ItemType Directory -Path $preflightRoot -Force | Out-Null
$cliVersion = Invoke-ObservedProcess -Executable $cliPath -ArgumentList @('--version') -StdoutPath (Join-Path $preflightRoot 'llama-cli-version.stdout.txt') -StderrPath (Join-Path $preflightRoot 'llama-cli-version.stderr.txt') -ProgressLabel 'llama-cli version check'
$benchVersion = Invoke-ObservedProcess -Executable $benchPath -ArgumentList @('--version') -StdoutPath (Join-Path $preflightRoot 'llama-bench-version.stdout.txt') -StderrPath (Join-Path $preflightRoot 'llama-bench-version.stderr.txt') -ProgressLabel 'llama-bench version check'
$cliVersionText = (Get-Content -Raw (Join-Path $preflightRoot 'llama-cli-version.stdout.txt')) + (Get-Content -Raw (Join-Path $preflightRoot 'llama-cli-version.stderr.txt'))
$benchVersionText = (Get-Content -Raw (Join-Path $preflightRoot 'llama-bench-version.stdout.txt')) + (Get-Content -Raw (Join-Path $preflightRoot 'llama-bench-version.stderr.txt'))
$results.artifacts.runtime.cli_version = $cliVersionText.Trim()
$results.artifacts.runtime.bench_version = $benchVersionText.Trim()
$results.artifacts.runtime.cli_version_exit_code = $cliVersion.exit_code
$results.artifacts.runtime.bench_version_exit_code = $benchVersion.exit_code
Save-RunFiles
if ($cliVersion.exit_code -ne 0 -or $benchVersion.exit_code -ne 0 -or $cliVersionText -notmatch 'build\s+12774' -or $benchVersionText -notmatch 'build\s+12774' -or $cliVersionText -notmatch 'commit\s+171527522' -or $benchVersionText -notmatch 'commit\s+171527522') {
    $results.status = 'failed_runtime_version_preflight'
    Save-RunFiles
    throw "Runtime version preflight failed; captured version strings are in $runRoot/results.json."
}
Save-RunFiles

if ($PreflightOnly) {
    $results.status = 'preflight_only_inference_not_run'
    $results.offline_verification.network_adapters_after = Get-NetworkSnapshot
    $results.offline_verification.default_routes_after = $results.offline_verification.network_adapters_after.active_store_default_routes
    $results.finished_at_local = (Get-Date).ToString('o')
    $results.finished_at_utc = [DateTime]::UtcNow.ToString('o')
    Save-RunFiles
    Write-Host 'Safe preflight complete. No inference or benchmark was run.' -ForegroundColor Green
    Write-Host "Preflight record: $(Join-Path $runRoot 'results.json')"
    exit 0
}

Write-Host ''
Write-Host 'NUC-001 preflight passed. No inference has run yet.' -ForegroundColor Green
Write-Host 'Disconnect Wi-Fi, Ethernet, VPN, tethering, and any other network connection manually.' -ForegroundColor Yellow
Write-Host 'Adapter and route snapshots are observations, not proof that no request was attempted.' -ForegroundColor Yellow
$confirmation = Read-Host 'After you have manually disconnected, type DISCONNECTED exactly to start the offline run'
if ($confirmation -cne 'DISCONNECTED') {
    $results.status = 'cancelled_no_manual_offline_confirmation'
    $results.offline_verification.manual_confirmation_recorded = $false
    $results.offline_verification.network_adapters_after = Get-NetworkSnapshot
    $results.offline_verification.default_routes_after = $results.offline_verification.network_adapters_after.active_store_default_routes
    Save-RunFiles
    Write-Host "No inference was run. Preflight record saved to $runRoot" -ForegroundColor Yellow
    exit 2
}
$results.offline_verification.manual_confirmation_recorded = $true
$results.offline_verification.confirmation_phrase = 'DISCONNECTED'
$results.offline_verification.network_adapters_before = Get-NetworkSnapshot
$results.offline_verification.default_routes_before = $results.offline_verification.network_adapters_before.active_store_default_routes
$results.status = 'running'
Save-RunFiles

$cliCommon = @(
    '-m', $modelPath,
    '-c', "$($generationSettings.context_tokens)",
    '-ngl', "$($generationSettings.gpu_layers)",
    '-n', "$($generationSettings.max_generated_tokens)",
    '--temp', "$($generationSettings.temperature)",
    '--top-p', "$($generationSettings.top_p)",
    '--top-k', "$($generationSettings.top_k)",
    '--min-p', "$($generationSettings.min_p)",
    '--repeat-penalty', "$($generationSettings.repeat_penalty)",
    '--seed', "$($generationSettings.seed)",
    '--reasoning', 'on',
    '--reasoning-effort', "$($generationSettings.reasoning_effort)",
    '--reasoning-budget', "$($generationSettings.reasoning_budget)",
    '--reasoning-format', "$($generationSettings.reasoning_format)",
    $(if ($generationSettings.reasoning_trace_preservation) { '--reasoning-preserve' } else { '--no-reasoning-preserve' }),
    '--offline',
    '--single-turn',
    '--simple-io',
    '--no-display-prompt',
    '--no-warmup',
    '--color', 'off'
)

try {
    $results.status = 'running_smoke_prompts'
    Save-RunFiles
    $smokeIndex = 0
    foreach ($prompt in $promptSet.prompts) {
        $smokeIndex++
        $base = Join-Path $smokeRoot $prompt.id
        $stdout = "$base.stdout.txt"
        $stderr = "$base.stderr.txt"
        $argv = @($cliCommon + @('-t', "$($generationSettings.threads)", '-p', [string]$prompt.prompt))
        Write-Host "Smoke prompt $smokeIndex/$($promptSet.prompts.Count): $($prompt.id)" -ForegroundColor Cyan
        try {
            $run = Invoke-ObservedProcess -Executable $cliPath -ArgumentList $argv -StdoutPath $stdout -StderrPath $stderr -ProgressLabel "Smoke prompt $($prompt.id)"
            $sections = Save-CliOutputSections -RawStdoutPath $stdout -Prompt ([string]$prompt.prompt)
            $metrics = Get-CliTimingMetrics -DiagnosticPath $stderr -StandardOutputPath $stdout
            if ($results.configuration.chat_template.runtime_metadata_excerpt.Count -eq 0) {
                $templateExcerpt = Get-ChatTemplateMetadataExcerpt -DiagnosticPaths @($stdout, $stderr)
                if ($templateExcerpt.Count -gt 0) {
                    $results.configuration.chat_template.runtime_metadata_excerpt = $templateExcerpt
                    $results.configuration.chat_template.note = 'Template source is embedded GGUF metadata and no override is supplied; runtime diagnostic excerpt is preserved when emitted.'
                }
            }
            $results.smoke_prompt_runs += [pscustomobject]@{ prompt_id = $prompt.id; category = $prompt.category; prompt = $prompt.prompt; exit_code = $run.exit_code; executable_path = $run.executable_path; working_directory = $run.working_directory; stdout_path = $run.stdout_path; stderr_path = $run.stderr_path; model_output_path = $sections.output_path; runtime_diagnostics_stdout_path = $sections.diagnostics_stdout_path; output_extraction_succeeded = $sections.split_succeeded; arguments = $run.arguments; argument_line = $run.argument_line; wall_time_ms = $run.wall_time_ms; model_loading_time_ms = $metrics.model_loading_time_ms; prompt_processing_tokens_per_second = $metrics.prompt_processing_tokens_per_second; generation_tokens_per_second = $metrics.generation_tokens_per_second; time_to_first_token_ms = $null; first_stdout_byte_ms_proxy = $run.first_stdout_byte_ms_proxy; peak_process_working_set_bytes = $run.peak_process_working_set_bytes }
            if ($run.exit_code -ne 0) { $results.errors += "Smoke prompt $($prompt.id) exited $($run.exit_code)." }
            Write-Host "Smoke prompt $($prompt.id) complete (exit $($run.exit_code))." -ForegroundColor Green
        }
        catch { $results.errors += "Smoke prompt $($prompt.id) failed to launch/capture: $($_.Exception.Message)" }
        Save-RunFiles
    }

    $profilePrompt = [string](($promptSet.prompts | Where-Object { $_.id -eq 'arithmetic' } | Select-Object -First 1).prompt)
    $results.status = 'running_thread_benchmarks'
    Save-RunFiles
    $threadIndex = 0
    foreach ($threadCount in $expectedThreads) {
        $threadIndex++
        $threadDir = Join-Path $benchmarkRoot "threads-$threadCount"
        New-Item -ItemType Directory -Path $threadDir -Force | Out-Null
        $benchStdout = Join-Path $threadDir 'llama-bench.json'
        $benchStderr = Join-Path $threadDir 'llama-bench.stderr.txt'
        $benchArgs = @('-m', $modelPath, '-p', "$benchmarkPromptTokens", '-n', "$benchmarkGenerationTokens", '-t', "$threadCount", '-r', "$expectedRepetitions", '-ngl', '0', '--offline', '--no-warmup', '-o', 'json')
        Write-Host "Thread configuration $threadIndex/$($expectedThreads.Count): llama-bench, threads=$threadCount, repetitions=$expectedRepetitions." -ForegroundColor Cyan
        $benchRun = $null
        $benchRows = @()
        try {
            $benchRun = Invoke-ObservedProcess -Executable $benchPath -ArgumentList $benchArgs -StdoutPath $benchStdout -StderrPath $benchStderr -ProgressLabel "llama-bench threads=$threadCount"
            if ($benchRun.exit_code -ne 0) { throw "llama-bench exit code $($benchRun.exit_code)" }
            $rawBench = Get-Content -Raw -LiteralPath $benchStdout | ConvertFrom-Json -ErrorAction Stop
            foreach ($row in @($rawBench)) {
                $avgTs = Get-Value $row 'avg_ts'
                $nPrompt = [int](Get-Value $row 'n_prompt' 0)
                $nGen = [int](Get-Value $row 'n_gen' 0)
                $testName = if ($nPrompt -gt 0) { "pp$nPrompt" } elseif ($nGen -gt 0) { "tg$nGen" } else { 'unclassified' }
                $benchRows += [pscustomobject]@{ test = $testName; avg_tokens_per_second = if ($null -ne $avgTs) { [double]$avgTs } else { $null }; stddev_tokens_per_second = Get-Value $row 'stddev_ts'; samples_tokens_per_second = Get-Value $row 'samples_ts'; prompt_tokens = Get-Value $row 'n_prompt'; generation_tokens = Get-Value $row 'n_gen'; thread_count = Get-Value $row 'n_threads'; raw_row = $row }
            }
        }
        catch { $results.errors += "llama-bench $threadCount threads: $($_.Exception.Message)" }

        $profileRuns = @()
        for ($repetition = 1; $repetition -le $expectedRepetitions; $repetition++) {
            $profileBase = Join-Path $profileRoot "threads-$threadCount-r$repetition"
            $profileOut = "$profileBase.stdout.txt"
            $profileErr = "$profileBase.stderr.txt"
            $profileArgs = @($cliCommon + @('-t', "$threadCount", '-p', $profilePrompt))
            Write-Host "Thread configuration $threadIndex/$($expectedThreads.Count): CLI profile $repetition/$expectedRepetitions, threads=$threadCount." -ForegroundColor Cyan
            try {
                $profile = Invoke-ObservedProcess -Executable $cliPath -ArgumentList $profileArgs -StdoutPath $profileOut -StderrPath $profileErr -ProgressLabel "CLI profile threads=$threadCount repetition=$repetition"
                $profileSections = Save-CliOutputSections -RawStdoutPath $profileOut -Prompt $profilePrompt
                $timing = Get-CliTimingMetrics -DiagnosticPath $profileErr -StandardOutputPath $profileOut
                $profileRecord = [pscustomobject]@{ repetition = $repetition; exit_code = $profile.exit_code; executable_path = $profile.executable_path; working_directory = $profile.working_directory; stdout_path = $profile.stdout_path; stderr_path = $profile.stderr_path; model_output_path = $profileSections.output_path; runtime_diagnostics_stdout_path = $profileSections.diagnostics_stdout_path; output_extraction_succeeded = $profileSections.split_succeeded; arguments = $profile.arguments; argument_line = $profile.argument_line; wall_time_ms = $profile.wall_time_ms; model_loading_time_ms = $timing.model_loading_time_ms; prompt_processing_time_ms = $timing.prompt_processing_time_ms; prompt_processing_tokens = $timing.prompt_processing_tokens; prompt_processing_tokens_per_second = $timing.prompt_processing_tokens_per_second; generation_time_ms = $timing.generation_time_ms; generation_tokens = $timing.generation_tokens; generation_tokens_per_second = $timing.generation_tokens_per_second; time_to_first_token_ms = $null; first_stdout_byte_ms_proxy = $profile.first_stdout_byte_ms_proxy; peak_process_working_set_bytes = $profile.peak_process_working_set_bytes }
                $profileRuns += $profileRecord
                if ($profile.exit_code -ne 0) { $results.errors += "CLI profile $threadCount threads repetition $repetition exited $($profile.exit_code)." }
                Write-Host "CLI profile threads=$threadCount repetition=$repetition complete (exit $($profile.exit_code))." -ForegroundColor Green
            }
            catch { $results.errors += "CLI profile $threadCount threads repetition $repetition failed: $($_.Exception.Message)" }
        }
        $ppValues = @($benchRows | Where-Object { $_.test -match '^pp' -and $null -ne $_.avg_tokens_per_second } | ForEach-Object { $_.avg_tokens_per_second })
        $tgValues = @($benchRows | Where-Object { $_.test -match '^tg' -and $null -ne $_.avg_tokens_per_second } | ForEach-Object { $_.avg_tokens_per_second })
        $threadResult = [pscustomobject]@{
            threads = $threadCount
            repetitions_requested = $expectedRepetitions
            gpu_layers = 0
            context_tokens_cli_profiles = [int]$generationSettings.context_tokens
            benchmark_prompt_tokens = $benchmarkPromptTokens
            benchmark_generation_tokens = $benchmarkGenerationTokens
            benchmark_stdout_path = Get-RepoRelativePath -Path $benchStdout
            benchmark_stderr_path = Get-RepoRelativePath -Path $benchStderr
            benchmark_exit_code = if ($null -ne $benchRun) { $benchRun.exit_code } else { $null }
            benchmark_executable_path = if ($null -ne $benchRun) { $benchRun.executable_path } else { Get-RepoRelativePath -Path $benchPath }
            benchmark_arguments = $benchArgs
            benchmark_peak_process_working_set_bytes = if ($null -ne $benchRun) { $benchRun.peak_process_working_set_bytes } else { $null }
            benchmark_rows = $benchRows
            cli_profile_runs = $profileRuns
            summary = [ordered]@{
                prompt_processing_tokens_per_second = Get-Stats -Values $ppValues
                generation_tokens_per_second = Get-Stats -Values $tgValues
                model_loading_time_ms = Get-Stats -Values @($profileRuns | ForEach-Object { $_.model_loading_time_ms })
                cli_prompt_processing_tokens_per_second = Get-Stats -Values @($profileRuns | ForEach-Object { $_.prompt_processing_tokens_per_second })
                cli_generation_tokens_per_second = Get-Stats -Values @($profileRuns | ForEach-Object { $_.generation_tokens_per_second })
                time_to_first_token_ms = $null
                first_stdout_byte_ms_proxy = Get-Stats -Values @($profileRuns | ForEach-Object { $_.first_stdout_byte_ms_proxy })
                peak_process_working_set_bytes = Get-Stats -Values @($profileRuns | ForEach-Object { $_.peak_process_working_set_bytes })
                peak_benchmark_process_working_set_bytes = if ($null -ne $benchRun) { $benchRun.peak_process_working_set_bytes } else { $null }
            }
        }
        $results.thread_benchmarks += $threadResult
        Save-RunFiles
    }
}
catch {
    $results.status = 'failed'
    $results.errors += $_.Exception.ToString()
}
finally {
    $results.offline_verification.network_adapters_after = Get-NetworkSnapshot
    $results.offline_verification.default_routes_after = $results.offline_verification.network_adapters_after.active_store_default_routes
    $results.finished_at_local = (Get-Date).ToString('o')
    $results.finished_at_utc = [DateTime]::UtcNow.ToString('o')
    if ($results.status -eq 'running_thread_benchmarks' -or $results.status -eq 'running_smoke_prompts') {
        $results.status = if ($results.errors.Count -gt 0) { 'completed_with_errors' } else { 'completed' }
    }
    $loading = @($results.thread_benchmarks | ForEach-Object { $_.summary.model_loading_time_ms.median } | Where-Object { $null -ne $_ })
    $memory = @($results.thread_benchmarks | ForEach-Object { $_.summary.peak_process_working_set_bytes.max } | Where-Object { $null -ne $_ })
    $results.model_loading_time_ms = if ($loading.Count -gt 0) { [math]::Round((($loading | Measure-Object -Average).Average), 4) } else { $null }
    $results.peak_process_memory_bytes = if ($memory.Count -gt 0) { ($memory | Measure-Object -Maximum).Maximum } else { $null }
    $results.measurement_notes = @(
        'llama-bench JSON raw rows are preserved; parsed avg_ts values are reported only when present in the runtime output.',
        'Model loading is parsed from llama-cli runtime diagnostics; null means no recognized timing line was available.',
        'Process WorkingSet64 is sampled every 25 ms; peaks shorter than the polling interval can be missed.',
        'First stdout byte is an approximate output-latency proxy, not exact time to first token; exact TTFT remains null.',
        'Adapter and active default-route snapshots before/after are read-only observations; request-level traffic is not monitored.',
        'No inference network call is intended: both executables receive --offline. Manual disconnection is self-confirmed, not independently enforced.',
        'Energy and thermal metrics are unavailable. Smoke prompts establish basic runtime functionality only; no original-precision capability baseline exists.'
    )
    Save-RunFiles
}

Write-Host "NUC-001 run status: $($results.status)" -ForegroundColor Cyan
Write-Host "Results: $(Join-Path $runRoot 'results.json')"
Write-Host "Summary: $(Join-Path $runRoot 'summary.md')"
