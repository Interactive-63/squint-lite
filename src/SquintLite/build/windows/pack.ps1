# Publishes the Windows build and packs it into an installer in bin\packages\Windows.
# Needs the .NET SDK and NSIS (https://nsis.sourceforge.io). -App gives the installed app another name, to try an
# installer beside a real installation.
param([string]$App = 'SquintLite')
$ErrorActionPreference = 'Stop'

$project = Resolve-Path "$PSScriptRoot\..\..\SquintLite.csproj"
$bin = Join-Path (Split-Path $project) 'bin'
$source = Join-Path $bin 'publish-windows'
$packages = Join-Path $bin 'packages\Windows'

$makensis = "${env:ProgramFiles(x86)}\NSIS\makensis.exe"
if (-not (Test-Path $makensis)) { throw 'NSIS is not installed.' }

$version = ([xml](Get-Content $project -Raw)).Project.PropertyGroup.Version | Where-Object { $_ } | Select-Object -First 1
if (-not $version) { throw 'The project has no version.' }

if (Test-Path $source) { Remove-Item $source -Recurse -Force }
New-Item -ItemType Directory -Force $packages | Out-Null

# Ready-to-run code opens the app in about half a second; without it, trimmed, it takes over one.
dotnet publish $project -c Release -r win-x64 --self-contained true -o $source -p:PublishSingleFile=true -p:PublishReadyToRun=true
if ($LASTEXITCODE) { throw 'The publish failed.' }

$output = Join-Path $packages "$App-$version-Windows-x64.exe"
& $makensis /V2 /INPUTCHARSET UTF8 "/DAPP=$App" "/DVERSION=$version" "/DSOURCE=$source" "/DOUTPUT=$output" "$PSScriptRoot\installer.nsi"
if ($LASTEXITCODE) { throw 'The installer was not made.' }

Get-Item $output | Select-Object Name, Length
