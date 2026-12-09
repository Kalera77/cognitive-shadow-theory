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
Add-Type -AssemblyName System.Net.Http
$c = New-Object System.Net.Http.HttpClient
$c.DefaultRequestHeaders.Authorization = (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$c.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$c.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')

$runs = $c.GetAsync('https://api.github.com/repos/Kalera77/finaction-guard/actions/runs?per_page=10').Result
$data = $runs.Content.ReadAsStringAsync().Result | ConvertFrom-Json
$ci = $data.workflow_runs | Where-Object { $_.name -eq 'CI' } | Sort-Object created_at -Descending | Select-Object -First 1
"latest CI: #$($ci.run_number) sha=$($ci.head_sha.Substring(0,7)) status=$($ci.status) conclusion=$($ci.conclusion)"
$jobs = $c.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/runs/$($ci.id)/jobs").Result
$jd = $jobs.Content.ReadAsStringAsync().Result | ConvertFrom-Json
foreach ($j in $jd.jobs) { "  $($j.name): $($j.status)/$($j.conclusion)" }
$pg = $jd.jobs | Where-Object { $_.name -eq 'Postgres 16' } | Select-Object -First 1
if ($pg -and $pg.conclusion -eq 'failure') {
    $log = $c.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/jobs/$($pg.id)/logs").Result
    $lines = ($log.Content.ReadAsStringAsync().Result) -split "`n"
    ($lines | Select-String -Pattern 'Error response|port is|##\[error\]|refused|FATAL|Error:' | Select-Object -Last 8).Line
}
