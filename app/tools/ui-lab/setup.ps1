$ErrorActionPreference='Stop'
Push-Location "$PSScriptRoot/../.."
try {
  foreach($entry in (Get-Content "$PSScriptRoot/sources.json" -Raw | ConvertFrom-Json)){
    $dir="third_party/ui-sources/"+$entry.repo.Split('/')[1]
    if(!(Test-Path $dir)){
      git init -q $dir
      git -C $dir fetch --depth 1 "https://github.com/$($entry.repo).git" $entry.commit
      if($LASTEXITCODE){throw $dir}
      git -C $dir checkout --detach FETCH_HEAD
    }
    if((git -C $dir rev-parse HEAD) -ne $entry.commit){throw "Check existing checkout $dir"}
  }
  npm.cmd ci --prefix $PSScriptRoot --ignore-scripts --no-audit --no-fund
  if($LASTEXITCODE){throw 'npm ci failed'}
} finally { Pop-Location }
