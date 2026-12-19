# Build the Windows x64 desktop application with the same options as the Fates build.
[CmdletBinding()]
param(
    [ValidateRange(1, 256)][int]$Jobs = 4,
    [string]$QtRoot
)

$ErrorActionPreference = 'Stop'
$build = Join-Path $PSScriptRoot 'build-fates'
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (!(Test-Path -LiteralPath $vswhere)) {
    throw 'Install Visual Studio 2022 or its Build Tools with Desktop development with C++.'
}
$vs = & $vswhere -latest -products '*' -version '[17.0,18.0)' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'Visual Studio 2022 with the x64 MSVC tools was not found.' }
& "$vs\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation
$env:VSLANG = '1033'
$env:PYTHONDONTWRITEBYTECODE = '1'
foreach ($tool in 'git.exe', 'python.exe', 'cmake.exe', 'ninja.exe') {
    if (!(Get-Command $tool -ErrorAction SilentlyContinue)) { throw "Missing $tool. See README.md for prerequisites." }
}
if (!(Test-Path -LiteralPath "$PSScriptRoot\externals\boost\.git")) {
    throw 'Use Git to clone this branch and run git submodule update --init --recursive.'
}

$options = @(
    '-DCMAKE_BUILD_TYPE=Release', '-DENABLE_TESTS=OFF', '-DENABLE_ROOM_STANDALONE=OFF',
    '-DENABLE_DISCORD_RPC=ON', '-DENABLE_QT_UPDATE_CHECKER=ON', '-DENABLE_OPENGL=ON',
    '-DENABLE_VULKAN=ON', '-DCITRA_WARNINGS_AS_ERRORS=OFF'
)
if ($QtRoot) {
    $qt = (Resolve-Path -LiteralPath $QtRoot).Path.Replace('\', '/')
    if (!(Test-Path -LiteralPath "$qt/bin/windeployqt.exe")) {
        throw 'QtRoot should point to the Qt 6.10.3 msvc2022_64 directory.'
    }
    $env:PATH = "$qt/bin;$env:PATH"
    $options += @('-DUSE_SYSTEM_QT=ON', "-DCMAKE_PREFIX_PATH=$qt", "-DQT_TARGET_PATH=$qt", "-DQT_HOST_PATH=$qt")
} else {
    $options += '-DUSE_SYSTEM_QT=OFF'
}

& cmake.exe -S $PSScriptRoot -B $build -G Ninja @options
if ($LASTEXITCODE) { throw "CMake configuration failed ($LASTEXITCODE)." }
& cmake.exe --build $build --target bundle --parallel $Jobs
if ($LASTEXITCODE) { throw "Build failed ($LASTEXITCODE)." }

$bundle = Join-Path $build 'bundle'
foreach ($file in 'azahar.exe', 'Qt6Widgets.dll', 'plugins\platforms\qwindows.dll', 'qt.conf') {
    if (!(Test-Path -LiteralPath "$bundle\$file" -PathType Leaf)) { throw "Missing bundle file $file." }
}
Copy-Item -LiteralPath "$PSScriptRoot\license.txt" -Destination $bundle -Force
Write-Host "Build complete. Copy the entire $bundle folder to a separate location before playing."
