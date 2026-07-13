# Nastaví prostředí pro Swift na Windows ARM64 a spustí, co mu předáš.
#
#   .\tools\swift-env.ps1 test          → swift test
#   .\tools\swift-env.ps1 build         → swift build
#
# Proč to není jen `swift test`: Swift na Windows si nepřináší vlastní linker.
# Potřebuje `link.exe` a knihovny z Visual Studio Build Tools + Windows SDK.
# Oficiální `vcvarsall.bat` na téhle mašině selhává (nenajde vswhere.exe),
# tak si cesty nastavíme sami. Je to spolehlivější — nic nehádá.

$ErrorActionPreference = "Stop"

$vsRoot  = "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools"
$sdkRoot = "C:\Program Files (x86)\Windows Kits\10"

# Verze se časem posunou (update Build Tools nebo SDK), tak je hledáme,
# místo abychom je měli napevno.
$msvc = Get-ChildItem "$vsRoot\VC\Tools\MSVC" -Directory |
    Sort-Object Name -Descending | Select-Object -First 1
$sdkVersion = Get-ChildItem "$sdkRoot\Lib" -Directory |
    Sort-Object Name -Descending | Select-Object -First 1

if (-not $msvc)       { throw "MSVC toolchain nenalezen v $vsRoot" }
if (-not $sdkVersion) { throw "Windows SDK nenalezen v $sdkRoot" }

$swiftRoot = "$env:LOCALAPPDATA\Programs\Swift"

$swiftToolchain = Get-ChildItem "$swiftRoot\Toolchains" -Directory |
    Sort-Object Name -Descending | Select-Object -First 1
$swiftRuntime = Get-ChildItem "$swiftRoot\Runtimes" -Directory |
    Sort-Object Name -Descending | Select-Object -First 1
$swiftPlatform = Get-ChildItem "$swiftRoot\Platforms" -Directory |
    Sort-Object Name -Descending | Select-Object -First 1

if (-not $swiftToolchain) { throw "Swift toolchain nenalezen. Nainstaluj: winget install Swift.Toolchain" }
if (-not $swiftPlatform)  { throw "Swift platform SDK nenalezen v $swiftRoot\Platforms" }

$sdk = $sdkVersion.Name
$arch = "arm64"

$developer = "$($swiftPlatform.FullName)\Windows.platform\Developer"

# Bez SDKROOT toolchain nenajde vlastní standardní knihovnu a spadne na
# "unable to load standard library". Není to o Windows SDK — tohle je SDK Swiftu.
$env:SDKROOT = "$developer\SDKs\Windows.sdk"

$env:Path = @(
    "$($msvc.FullName)\bin\Host$arch\$arch"      # link.exe, cl.exe
    "$sdkRoot\bin\$sdk\$arch"                    # rc.exe
    "$($swiftToolchain.FullName)\usr\bin"
    "$($swiftRuntime.FullName)\usr\bin"
    "$developer\Library\XCTest-development\usr\bin"    # DLL pro XCTest
    "$developer\Library\Testing-development\usr\bin"   # DLL pro swift-testing
    $env:Path
) -join ";"

$env:LIB = @(
    "$($msvc.FullName)\lib\$arch"
    "$sdkRoot\Lib\$sdk\ucrt\$arch"
    "$sdkRoot\Lib\$sdk\um\$arch"
) -join ";"

$env:INCLUDE = @(
    "$($msvc.FullName)\include"
    "$sdkRoot\Include\$sdk\ucrt"
    "$sdkRoot\Include\$sdk\shared"
    "$sdkRoot\Include\$sdk\um"
    "$sdkRoot\Include\$sdk\winrt"
) -join ";"

Write-Host "MSVC $($msvc.Name) · SDK $sdk · $($swiftToolchain.Name) · $arch" -ForegroundColor DarkGray

if ($args.Count -gt 0) {
    & swift @args
    exit $LASTEXITCODE
}
