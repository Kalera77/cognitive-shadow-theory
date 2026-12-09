$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class DshCredMan7 {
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
    if (-not [DshCredMan7]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) { throw 'no credential' }
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredMan7+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
        return (([Text.Encoding]::Unicode.GetString($bytes)) -replace '[^\x21-\x7E]', '')
    } finally { [DshCredMan7]::CredFree($ptr) }
}

$token = Get-GhToken
Add-Type -AssemblyName System.Net.Http
$client = New-Object System.Net.Http.HttpClient
$client.DefaultRequestHeaders.Authorization =
    (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$client.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$client.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')

$runs = $client.GetAsync(
    'https://api.github.com/repos/Kalera77/finaction-guard/actions/runs?per_page=6').Result
$data = $runs.Content.ReadAsStringAsync().Result | ConvertFrom-Json
$ci = $data.workflow_runs | Where-Object { $_.name -eq 'CI' } | Select-Object -First 1
if (-not $ci) { 'no CI run found'; exit 1 }
"CI run #$($ci.run_number) status=$($ci.status) conclusion=$($ci.conclusion) id=$($ci.id)"

$jobs = $client.GetAsync(
    "https://api.github.com/repos/Kalera77/finaction-guard/actions/runs/$($ci.id)/jobs").Result
$jd = $jobs.Content.ReadAsStringAsync().Result | ConvertFrom-Json
foreach ($job in $jd.jobs) {
    "job $($job.name): $($job.status)/$($job.conclusion) id=$($job.id)"
}
$failed = $jd.jobs | Where-Object { $_.conclusion -eq 'failure' }
foreach ($job in $failed) {
    "===== log tail: $($job.name) ====="
    $logResp = $client.GetAsync(
        "https://api.github.com/repos/Kalera77/finaction-guard/actions/jobs/$($job.id)/logs").Result
    if ($logResp.IsSuccessStatusCode) {
        $text = $logResp.Content.ReadAsStringAsync().Result
        ($text -split "`n") | Select-Object -Last 30
    } else {
        "logs unavailable: $([int]$logResp.StatusCode)"
    }
}
