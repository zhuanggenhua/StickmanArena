param(
    [ValidateSet('Install', 'Start', 'Stop', 'Status')]
    [string]$Action = 'Status'
)

$ErrorActionPreference = 'Stop'
$taskName = 'StickmanArena Preview'
$serverScript = Join-Path $PSScriptRoot 'preview_server.py'
$serverArguments = '-B "' + $serverScript + '"'
$healthUrl = 'http://127.0.0.1:8766/__preview_health__'

function Get-PreviewHealth {
    try {
        $result = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 2
    } catch {
        return $null
    }
    if ($result.service -ne 'StickmanArenaPreview' -or $result.root -ne $PSScriptRoot) {
        throw 'Port 8766 belongs to another service or workspace. No process was stopped.'
    }
    return $result
}

function Get-PreviewTask {
    $task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($task -and ($task.Actions.Count -ne 1 -or $task.Actions[0].Arguments -ne $serverArguments)) {
        throw 'The scheduled task belongs to another workspace. No task was changed.'
    }
    return $task
}

function Start-Preview {
    $task = Get-PreviewTask
    if (-not $task) { throw 'Run preview-service.ps1 Install first.' }
    if (Get-PreviewHealth) { return }
    $listener = Get-NetTCPConnection -LocalPort 8766 -State Listen -ErrorAction SilentlyContinue
    if ($listener) { throw 'Port 8766 is already occupied. No process was stopped.' }
    Start-ScheduledTask -InputObject $task
    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        Start-Sleep -Milliseconds 300
        if (Get-PreviewHealth) { return }
    }
    throw "Preview did not start. Check task '$taskName' and $env:LOCALAPPDATA/StickmanArena/preview/server.log."
}

switch ($Action) {
    'Install' {
        $null = Get-PreviewTask
        $null = Get-PreviewHealth
        $python = (Get-Command python.exe -ErrorAction Stop).Source
        $pythonw = Join-Path (Split-Path $python) 'pythonw.exe'
        if (-not (Test-Path -LiteralPath $pythonw -PathType Leaf)) {
            throw "Windowless Python is required: $pythonw"
        }
        $user = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
        $taskAction = New-ScheduledTaskAction -Execute $pythonw -Argument $serverArguments -WorkingDirectory $PSScriptRoot
        $trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
        $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
        $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
            -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) `
            -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -MultipleInstances IgnoreNew
        $null = Register-ScheduledTask -TaskName $taskName -Action $taskAction -Trigger $trigger `
            -Principal $principal -Settings $settings -Force `
            -Description 'Local StickmanArena previews on 127.0.0.1:8766. Independent of GPT sessions.'
        Start-Preview
    }
    'Start' { Start-Preview }
    'Stop' {
        $task = Get-PreviewTask
        if ($task) {
            Stop-ScheduledTask -InputObject $task
            for ($attempt = 0; $attempt -lt 20; $attempt++) {
                if (-not (Get-PreviewHealth)) { break }
                Start-Sleep -Milliseconds 300
            }
            if (Get-PreviewHealth) { throw 'The scheduled task has not stopped its preview server.' }
        }
    }
}

$task = Get-PreviewTask
$health = Get-PreviewHealth
[pscustomobject]@{
    Task = $taskName
    State = if ($task) { [string]$task.State } else { 'NotInstalled' }
    Healthy = [bool]$health
    ProcessId = if ($health) { $health.pid } else { $null }
    Url = 'http://127.0.0.1:8766/outputs/character-action-preview.html'
    Log = "$env:LOCALAPPDATA/StickmanArena/preview/server.log"
}
