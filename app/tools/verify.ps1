param(
  [Parameter(Mandatory=$true)][ValidateSet('analyze','test','windows','web','doctor')][string]$Check,
  [string]$Stage='final'
)
$ErrorActionPreference='Stop'
Set-Location -LiteralPath 'D:/hieu/app'
$env:GIT_CONFIG_COUNT='1'
$env:GIT_CONFIG_KEY_0='safe.directory'
$env:GIT_CONFIG_VALUE_0='D:/flutter'
$env:FLUTTER_SUPPRESS_ANALYTICS='true'
[string[]]$arguments = switch($Check) {
  'analyze' { @('analyze') }
  'test' { @('test','-r','expanded') }
  'windows' { @('build','windows','--debug') }
  'web' { @('build','web','--release','--no-web-resources-cdn') }
  'doctor' { @('doctor','-v') }
}
$evidence = Join-Path 'docs/evidence' $Stage
New-Item -ItemType Directory -Path $evidence -Force | Out-Null
$started = (Get-Date).ToUniversalTime().ToString('o')
$log = Join-Path $evidence "$Check.log"
$prevEap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
& flutter @arguments 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath $log
$code = $LASTEXITCODE
$ErrorActionPreference = $prevEap
$ended = (Get-Date).ToUniversalTime().ToString('o')
[ordered]@{command="flutter $($arguments -join ' ')";cwd=(Get-Location).Path;startedUtc=$started;endedUtc=$ended;exitCode=$code;log=$log} |
  ConvertTo-Json | Set-Content -LiteralPath (Join-Path $evidence "$Check.result.json") -Encoding utf8
$sourceFiles = if (Get-Command rg -ErrorAction SilentlyContinue) {
  @(rg --files lib test assets windows web android ios tools -g '!ephemeral/**' -g '!local.properties' -g '!browser/node_modules/**' -g '!browser/.npm-cache/**')
} else {
  @(Get-ChildItem -Path lib,test,assets,windows,web,android,ios,tools -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '\\(ephemeral|node_modules|\.npm-cache)\\|local\.properties$' } |
    ForEach-Object { (Resolve-Path -Relative $_.FullName) -replace '^\.[\\/]', '' -replace '\\', '/' })
}
$sourceFiles += @('pubspec.yaml','pubspec.lock','analysis_options.yaml','l10n.yaml')
$sourceFiles | Sort-Object -Unique | ForEach-Object {
  if(Test-Path -LiteralPath $_ -PathType Leaf) { $h=Get-FileHash -LiteralPath $_ -Algorithm SHA256; [ordered]@{path=$_;sha256=$h.Hash} }
} | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $evidence "$Check.sources.json") -Encoding utf8
exit $code

