$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class DshCredMan8 {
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
    if (-not [DshCredMan8]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) { throw 'no credential' }
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredMan8+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
        return (([Text.Encoding]::Unicode.GetString($bytes)) -replace '[^\x21-\x7E]', '')
    } finally { [DshCredMan8]::CredFree($ptr) }
}
$token = Get-GhToken
Add-Type -AssemblyName System.Net.Http
$client = New-Object System.Net.Http.HttpClient
$client.DefaultRequestHeaders.Authorization = (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$client.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$client.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')
$runs = $client.GetAsync('https://api.github.com/repos/Kalera77/finaction-guard/actions/runs?per_page=8').Result
$data = $runs.Content.ReadAsStringAsync().Result | ConvertFrom-Json
$ci = $data.workflow_runs | Where-Object { $_.name -eq 'CI' } | Select-Object -First 1
$jobs = $client.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/runs/$($ci.id)/jobs").Result
$jd = $jobs.Content.ReadAsStringAsync().Result | ConvertFrom-Json
$job = $jd.jobs | Where-Object { $_.name -eq 'OpenAPI contract' } | Select-Object -First 1
"job: $($job.name) $($job.conclusion)"
$logResp = $client.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/jobs/$($job.id)/logs").Result
$text = $logResp.Content.ReadAsStringAsync().Result
$lines = $text -split "`n"
$marks = $lines | Select-String -Pattern 'error|Error|Traceback|FAIL|##\[error\]' -Context 0,2 | Select-Object -Last 10
foreach ($m in $marks) { $m.Line }
"--- last 20 lines of last step ---"
$idx = ($lines | Select-String -Pattern 'Run Reproducible|Run Verify' | Select-Object -Last 1).LineNumber
if ($idx) { $lines[($idx-1)..([Math]::Min($idx+24, $lines.Count-1))] } else { $lines | Select-Object -Last 20 }
