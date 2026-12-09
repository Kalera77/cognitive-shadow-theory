$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public class DshCredMan3 {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct CREDENTIAL {
        public uint Flags;
        public uint Type;
        public string TargetName;
        public string Comment;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastWritten;
        public uint CredentialBlobSize;
        public IntPtr CredentialBlob;
        public uint Persist;
        public uint AttributeCount;
        public IntPtr Attributes;
        public string TargetAlias;
        public string UserName;
    }

    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern bool CredRead(string target, uint type, uint flags, out IntPtr credential);

    [DllImport("advapi32.dll", SetLastError = true)]
    public static extern void CredFree(IntPtr cred);
}
"@

function Get-GhToken {
    $ptr = [IntPtr]::Zero
    if (-not [DshCredMan3]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) {
        throw 'credential not readable'
    }
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredMan3+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
        $raw = [Text.Encoding]::Unicode.GetString($bytes)
        return ($raw -replace '[^\x21-\x7E]', '')
    } finally {
        [DshCredMan3]::CredFree($ptr)
    }
}

$token = Get-GhToken
"token shape ok: $($token -match '^[A-Za-z0-9_]+$') length: $($token.Length)"

Add-Type -AssemblyName System.Net.Http
$client = New-Object System.Net.Http.HttpClient
$client.DefaultRequestHeaders.Authorization =
    (New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token))
$client.DefaultRequestHeaders.UserAgent.ParseAdd('dsh')
$client.DefaultRequestHeaders.Accept.ParseAdd('application/vnd.github+json')

$user = $client.GetAsync('https://api.github.com/user').Result
"GET /user: $([int]$user.StatusCode)"
if (-not $user.IsSuccessStatusCode) { exit 1 }
$userBody = $user.Content.ReadAsStringAsync().Result | ConvertFrom-Json
"login: $($userBody.login)"

$repo = $client.GetAsync('https://api.github.com/repos/Kalera77/finaction-guard').Result
"GET repo: $([int]$repo.StatusCode)"
$repoBody = $repo.Content.ReadAsStringAsync().Result | ConvertFrom-Json
"private: $($repoBody.private) admin: $($repoBody.permissions.admin)"

$reg = $client.PostAsync(
    'https://api.github.com/repos/Kalera77/finaction-guard/actions/runners/registration-token',
    (New-Object System.Net.Http.StringContent(''))
).Result
"POST registration-token: $([int]$reg.StatusCode)"
if (-not $reg.IsSuccessStatusCode) {
    $reg.Content.ReadAsStringAsync().Result
    exit 1
}
$regBody = $reg.Content.ReadAsStringAsync().Result | ConvertFrom-Json
"expires_at: $($regBody.expires_at)"
[IO.File]::WriteAllText('D:\cognitive-shadow-theory\t3work\.runner_token', $regBody.token, (New-Object Text.UTF8Encoding($false)))
'runner registration token saved (scratch, not printed)'
