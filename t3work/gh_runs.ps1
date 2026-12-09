$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class DshCredMan5 {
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
    if (-not [DshCredMan5]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) { throw 'no credential' }
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredMan5+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
        return (([Text.Encoding]::Unicode.GetString($bytes)) -replace '[^\x21-\x7E]', '')
    } finally { [DshCredMan5]::CredFree($ptr) }
}

$token = Get-GhToken
Add-Type -AssemblyName System.Net.Http
$client = New-Object System.Net.Http.HttpClient
$client.DefaultRequestHeaders.Authorization =
    (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$client.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$client.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')

$resp = $client.GetAsync(
    'https://api.github.com/repos/Kalera77/finaction-guard/actions/runs?per_page=6').Result
$data = $resp.Content.ReadAsStringAsync().Result | ConvertFrom-Json
foreach ($run in $data.workflow_runs) {
    "run $($run.name) #$($run.run_number): status=$($run.status) conclusion=$($run.conclusion) sha=$($run.head_sha.Substring(0,7))"
    if ($run.status -eq 'in_progress' -or $run.status -eq 'queued') {
        $jobs = $client.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/runs/$($run.id)/jobs").Result
        $jd = $jobs.Content.ReadAsStringAsync().Result | ConvertFrom-Json
        foreach ($job in $jd.jobs) {
            "   job $($job.name): status=$($job.status) conclusion=$($job.conclusion)"
        }
    }
}
