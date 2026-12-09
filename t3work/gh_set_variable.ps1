$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class DshCredMan4 {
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
    if (-not [DshCredMan4]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) { throw 'no credential' }
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredMan4+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
        $raw = [Text.Encoding]::Unicode.GetString($bytes)
        return ($raw -replace '[^\x21-\x7E]', '')
    } finally { [DshCredMan4]::CredFree($ptr) }
}

$token = Get-GhToken
Add-Type -AssemblyName System.Net.Http
$client = New-Object System.Net.Http.HttpClient
$client.DefaultRequestHeaders.Authorization =
    (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$client.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$client.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')

$body = '{"name":"CI_RUNNER","value":"self-hosted"}'
$content = New-Object System.Net.Http.StringContent($body, [Text.Encoding]::UTF8, 'application/json')
$resp = $client.PostAsync(
    'https://api.github.com/repos/Kalera77/finaction-guard/actions/variables', $content).Result
"create variable: $([int]$resp.StatusCode)"
if (-not $resp.IsSuccessStatusCode) { $resp.Content.ReadAsStringAsync().Result }

$runners = $client.GetAsync('https://api.github.com/repos/Kalera77/finaction-guard/actions/runners').Result
$data = $runners.Content.ReadAsStringAsync().Result | ConvertFrom-Json
foreach ($r in $data.runners) { "runner: $($r.name) status=$($r.status) busy=$($r.busy) os=$($r.os)" }
