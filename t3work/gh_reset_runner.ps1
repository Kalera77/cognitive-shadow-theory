$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class DshCredManA {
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
    if (-not [DshCredManA]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) { throw 'no credential' }
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredManA+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
        return (([Text.Encoding]::Unicode.GetString($bytes)) -replace '[^\x21-\x7E]', '')
    } finally { [DshCredManA]::CredFree($ptr) }
}
$token = Get-GhToken
Add-Type -AssemblyName System.Net.Http
$c = New-Object System.Net.Http.HttpClient
$c.DefaultRequestHeaders.Authorization = (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$c.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$c.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')

$runners = $c.GetAsync('https://api.github.com/repos/Kalera77/finaction-guard/actions/runners').Result
$data = $runners.Content.ReadAsStringAsync().Result | ConvertFrom-Json
foreach ($r in $data.runners) {
    "found: $($r.name) id=$($r.id) status=$($r.status)"
    $del = $c.DeleteAsync("https://api.github.com/repos/Kalera77/finaction-guard/actions/runners/$($r.id)").Result
    "  deleted: $([int]$del.StatusCode)"
}

$regResp = $c.PostAsync(
    'https://api.github.com/repos/Kalera77/finaction-guard/actions/runners/registration-token',
    (New-Object System.Net.Http.StringContent(''))).Result
$reg = $regResp.Content.ReadAsStringAsync().Result | ConvertFrom-Json
[IO.File]::WriteAllText('D:\cognitive-shadow-theory\t3work\.runner_token', $reg.token, (New-Object Text.UTF8Encoding($false)))
"new registration token saved (expires $($reg.expires_at))"
