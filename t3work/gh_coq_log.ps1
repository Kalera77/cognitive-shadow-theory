$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class DshCredMan9 {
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
    if (-not [DshCredMan9]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) { throw 'no credential' }
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredMan9+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
        return (([Text.Encoding]::Unicode.GetString($bytes)) -replace '[^\x21-\x7E]', '')
    } finally { [DshCredMan9]::CredFree($ptr) }
}

$token = Get-GhToken
$client = New-Object System.Net.Http.HttpClient
$client.DefaultRequestHeaders.Authorization =
    (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$client.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$client.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')

$runs = ($client.GetAsync('https://api.github.com/repos/Kalera77/finaction-guard/actions/runs?per_page=1').Result).Content.ReadAsStringAsync().Result | ConvertFrom-Json
$run = $runs.workflow_runs[0]
"run: $($run.name) #$($run.run_number) id=$($run.id) sha=$($run.head_sha.Substring(0,7))"
$jobs = ($client.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/runs/$($run.id)/jobs").Result).Content.ReadAsStringAsync().Result | ConvertFrom-Json
foreach ($job in $jobs.jobs) {
    "job $($job.name): conclusion=$($job.conclusion) started=$($job.started_at) finished=$($job.completed_at)"
}
$failed = $jobs.jobs | Where-Object { $_.conclusion -eq 'failure' } | Select-Object -First 1
if ($failed) {
    "--- failed job: $($failed.name) ---"
    $log = $client.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/jobs/$($failed.id)/logs").Result
    $text = $log.Content.ReadAsStringAsync().Result
    $lines = $text -split "`n"
    $lines | Select-String -Pattern "##\[error\]|Error:|FAILED|Traceback|exit code|ModuleNotFound|command not found|No such file" | Select-Object -Last 25 | ForEach-Object { $_.Line }
    "--- tail ---"
    $lines | Select-Object -Last 40
}
