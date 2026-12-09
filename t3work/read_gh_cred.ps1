$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public class DshCredMan {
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

$ptr = [IntPtr]::Zero
if (-not [DshCredMan]::CredRead('git:https://github.com', 1, 0, [ref]$ptr)) {
    Write-Output 'credential not readable'
    exit 1
}
try {
    $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [type][DshCredMan+CREDENTIAL])
    $bytes = New-Object byte[] $cred.CredentialBlobSize
    [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $cred.CredentialBlobSize)
    $blob = [Text.Encoding]::Unicode.GetString($bytes)

    $parsed = $blob | ConvertFrom-Json
    $token = $parsed.password
    if (-not $token) { $token = $parsed.access_token }
    Write-Output "token found: $([bool]$token) (length $($token.Length))"
    Write-Output "username field: $($parsed.username)"

    $headers = @{ Authorization = "Bearer $token"; 'User-Agent' = 'dsh' }
    $resp = Invoke-WebRequest -Uri 'https://api.github.com/user' -Headers $headers -Method Get
    $scopes = $resp.Headers['X-OAuth-Scopes']
    $login = ($resp.Content | ConvertFrom-Json).login
    Write-Output "api login: $login"
    Write-Output "oauth scopes: $scopes"

    $repo = Invoke-RestMethod -Uri 'https://api.github.com/repos/Kalera77/finaction-guard' -Headers $headers
    Write-Output "repo: $($repo.full_name) private=$($repo.private) admin=$($repo.permissions.admin)"
} finally {
    [DshCredMan]::CredFree($ptr)
}
