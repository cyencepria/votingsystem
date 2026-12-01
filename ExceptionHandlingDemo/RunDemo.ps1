param([switch]$NoPause, [switch]$WaitForDebugger)

$ErrorActionPreference = 'Stop'
$project = Join-Path $PSScriptRoot 'ExceptionHandlingDemo.csproj'
$webProject = Join-Path $PSScriptRoot '..\STIVotingSystem.csproj'
$run = Join-Path $env:LOCALAPPDATA ('Temp\opencode\IT1811_ExceptionDemo_' + [Guid]::NewGuid().ToString('N'))
$webBuild = Join-Path $run 'web-build'
$demoBuild = Join-Path $run 'demo-build'

$msbuild = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\MSBuild.exe'
if (!(Test-Path -LiteralPath $msbuild)) {
    $msbuild = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\MSBuild.exe'
}
if (!(Test-Path -LiteralPath $msbuild)) { throw '.NET Framework MSBuild is not installed.' }

# Compile current source and matching PDBs outside the running site's bin/obj.
# No IIS requests, SQL commands, migrations, configuration changes, or deployment.
New-Item -ItemType Directory -Path $webBuild, $demoBuild -Force | Out-Null
& $msbuild $webProject /t:Build /p:Configuration=Debug "/p:OutputPath=$webBuild\" "/p:IntermediateOutputPath=$run\web-obj\" /nologo /verbosity:minimal
if ($LASTEXITCODE -ne 0) { throw 'Isolated application build failed.' }
$dll = Join-Path $webBuild 'STIVotingSystem.dll'
& $msbuild $project /t:Build /p:Configuration=Debug "/p:STIVotingSystemDllPath=$dll" "/p:OutputPath=$demoBuild\" "/p:IntermediateOutputPath=$run\demo-obj\" /nologo /verbosity:minimal
if ($LASTEXITCODE -ne 0) { throw 'Isolated demo build failed.' }

$exe = Join-Path $demoBuild 'ExceptionHandlingDemo.exe'
Write-Host "Isolated demo: $exe"
$demoArguments = @()
if ($NoPause) { $demoArguments += '--no-pause' }
if ($WaitForDebugger) { $demoArguments += '--wait-for-debugger' }
& $exe @demoArguments
if ($LASTEXITCODE -ne 0) { throw 'Exception handling demo reported FAIL.' }
