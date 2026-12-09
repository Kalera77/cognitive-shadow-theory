$ErrorActionPreference = 'Stop'

$tokenPath = 'D:\cognitive-shadow-theory\t3work\.runner_token'
if (-not (Test-Path $tokenPath)) { throw 'runner token file missing' }
$token = (Get-Content $tokenPath -Raw).Trim()
if (-not $token) { throw 'runner token empty' }

docker rm -f finaction-runner 2>$null | Out-Null

$args = @(
    'run', '-d',
    '--name', 'finaction-runner',
    '--restart', 'unless-stopped',
    '--network', 'host',
    '-e', 'REPO_URL=https://github.com/Kalera77/finaction-guard',
    '-e', 'RUNNER_NAME=fg-linux-docker-2',
    '-e', "RUNNER_TOKEN=$token",
    '-e', 'LABELS=self-hosted,linux,x64',
    '-e', 'RUNNER_WORKDIR=/tmp/repo',
    '-e', 'EPHEMERAL=false',
    '-v', '/var/run/docker.sock:/var/run/docker.sock',
    'myoung34/github-runner:latest'
)

& docker @args | Out-Null
Remove-Item $tokenPath -Force
"container started"
docker ps --filter name=finaction-runner --format '{{.Names}} {{.Status}}'
