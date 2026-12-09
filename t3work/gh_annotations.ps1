$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Net.Http

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class DshCredMan11 {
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
    if (-not [DshCredMan11]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) { throw 'no credential' }
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredMan11+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
        return (([Text.Encoding]::Unicode.GetString($bytes)) -replace '[^\x21-\x7E]', '')
    } finally { [DshCredMan11]::CredFree($ptr) }
}

$token = Get-GhToken
$client = New-Object System.Net.Http.HttpClient
$client.DefaultRequestHeaders.Authorization =
    (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$client.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$client.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')

$sha = '10ad3d0'
$checks = ($client.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/commits/$sha/check-runs").Result).Content.ReadAsStringAsync().Result | ConvertFrom-Json
foreach ($check in $checks.check_runs) {
    if ($check.conclusion -eq 'failure') {
        "check: $($check.name) id=$($check.id) conclusion=$($check.conclusion)"
        if ($check.output.title) { "  title: $($check.output.title)" }
        if ($check.output.summary) { "  summary: $($check.output.summary)" }
        if ($check.output.text) { "  text: $($check.output.text)" }
        $ann = ($client.GetAsync("https://api.github.com/repos/Kalera77/finaction-guard/check-runs/$($check.id)/annotations").Result).Content.ReadAsStringAsync().Result | ConvertFrom-Json
        foreach ($a in $ann) {
            "  annotation [$($a.annotation_level)] $($a.path):$($a.start_line) $($a.message)"
        }
    }
}
