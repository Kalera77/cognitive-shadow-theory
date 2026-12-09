$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Net.Http

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class DshCredMan10 {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct CREDENTIAL {
        public uint Flags; public uint Type; public string TargetName; public string Comment;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastWritten;
        public uint CredentialBlobSize; public IntPtr CredentialBlob;
        public uint Persist; public uint AttributeCount; public IntPtr Attributes;
        public string TargetAlias; public string UserName;
    }
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern bool CredRead(string target, uint type, uint flags, out IntPtr credential);
    [DllImport("advapi32.dll", SetLastError = true)]
    public static extern void CredFree(IntPtr cred);
}
"@

function Get-GhToken {
    $ptr = [IntPtr]::Zero
    if (-not [DshCredMan10]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) { throw 'no credential' }
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredMan10+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
        return (([Text.Encoding]::Unicode.GetString($bytes)) -replace '[^\x21-\x7E]', '')
    } finally { [DshCredMan10]::CredFree($ptr) }
}

$token = Get-GhToken
$client = New-Object System.Net.Http.HttpClient
$client.DefaultRequestHeaders.Authorization =
    (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$client.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$client.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')

$runs = ($client.GetAsync('https://api.github.com/repos/Kalera77/finaction-guard/actions/runs?per_page=10').Result).Content.ReadAsStringAsync().Result | ConvertFrom-Json
$run = $runs.workflow_runs | Where-Object { $_.name -eq 'Formal' } | Select-Object -First 1
"run: $($run.name) #$($run.run_number) id=$($run.id) sha=$($run.head_sha.Substring(0,7))"
$jobs = ($client.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/runs/$($run.id)/jobs").Result).Content.ReadAsStringAsync().Result | ConvertFrom-Json
foreach ($job in $jobs.jobs) {
    "job $($job.name): conclusion=$($job.conclusion)"
    foreach ($step in $job.steps) {
        if ($step.conclusion -ne 'success' -and $step.conclusion -ne 'skipped') {
            "   step $($step.number) $($step.name): $($step.conclusion)"
        }
    }
}
$failed = $jobs.jobs | Where-Object { $_.conclusion -eq 'failure' } | Select-Object -First 1
if ($failed) {
    $zip = Join-Path $env:TEMP "joblog_$($failed.id).zip"
    $resp = $client.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/jobs/$($failed.id)/logs").Result
    [IO.File]::WriteAllBytes($zip, $resp.Content.ReadAsByteArrayAsync().Result)
    $dir = Join-Path $env:TEMP "joblog_$($failed.id)"
    if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
    Expand-Archive -Path $zip -DestinationPath $dir -Force
    $files = Get-ChildItem $dir -Recurse -File
    "--- log files: $($files.Count) ---"
    $text = ($files | ForEach-Object { Get-Content $_.FullName -Raw }) -join "`n"
    ($text -split "`n") | Select-String -Pattern "##\[error\]|Error:|FAILED|Traceback|ModuleNotFound|command not found|No such file|Process completed with exit" | Select-Object -Last 30 | ForEach-Object { $_.Line }
}
