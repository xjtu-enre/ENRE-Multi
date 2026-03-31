param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("build", "run")]
    [string]$Action,

    [Parameter(Mandatory = $true, Position = 1)]
    [ValidateSet("java", "cpp", "ts")]
    [string]$Language,

    [Parameter(ValueFromRemainingArguments = $true, Position = 2)]
    [string[]]$AnalyzerArgs = @()
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot

function Get-JavaJar {
    $targetJar = Get-ChildItem -Path (Join-Path $RepoRoot "analyzers/java/target") -Filter "*jar-with-dependencies.jar" -File -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending |
        Select-Object -First 1
    if ($targetJar) {
        return $targetJar.FullName
    }

    $bundledJar = Get-ChildItem -Path (Join-Path $RepoRoot "analyzers/java/jar") -Filter "enre_java*.jar" -File -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending |
        Select-Object -First 1
    if ($bundledJar) {
        return $bundledJar.FullName
    }

    return $null
}

function Get-CppJar {
    return Get-ChildItem -Path (Join-Path $RepoRoot "analyzers/cpp/target") -Filter "*jar-with-dependencies.jar" -File -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending |
        Select-Object -First 1
}

function Invoke-Checked {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,

        [Parameter()]
        [string[]]$Arguments = @(),

        [string]$WorkingDirectory
    )

    if ($WorkingDirectory) {
        Push-Location $WorkingDirectory
    }

    try {
        & $FilePath @Arguments
        if ($LASTEXITCODE -ne 0) {
            exit $LASTEXITCODE
        }
    }
    finally {
        if ($WorkingDirectory) {
            Pop-Location
        }
    }
}

switch ($Action) {
    "build" {
        switch ($Language) {
            "java" {
                Invoke-Checked -FilePath "mvn" -Arguments @(
                    "-f", (Join-Path $RepoRoot "analyzers/java/pom.xml"),
                    "clean", "package", "assembly:single", "-DskipTests"
                )
            }
            "cpp" {
                Invoke-Checked -FilePath "mvn" -Arguments @(
                    "-f", (Join-Path $RepoRoot "analyzers/cpp/pom.xml"),
                    "clean", "package", "assembly:single", "-DskipTests"
                )
            }
            "ts" {
                $tsRoot = Join-Path $RepoRoot "analyzers/ts"
                Invoke-Checked -FilePath "npm" -Arguments @("install") -WorkingDirectory $tsRoot
                Invoke-Checked -FilePath "npm" -Arguments @("run", "build") -WorkingDirectory $tsRoot
            }
        }
    }
    "run" {
        switch ($Language) {
            "java" {
                $jar = Get-JavaJar
                if (-not $jar) {
                    throw "No runnable Java jar found. Build it first with './scripts/enre.ps1 build java'."
                }

                Invoke-Checked -FilePath "java" -Arguments (@("-jar", $jar) + $AnalyzerArgs)
            }
            "cpp" {
                $jar = Get-CppJar
                if (-not $jar) {
                    throw "No runnable Cpp jar found under analyzers/cpp/target. Build it first with './scripts/enre.ps1 build cpp'."
                }

                Invoke-Checked -FilePath "java" -Arguments (@("-jar", $jar.FullName) + $AnalyzerArgs)
            }
            "ts" {
                $tsRoot = Join-Path $RepoRoot "analyzers/ts"
                $cli = Join-Path $tsRoot "packages/enre-cli/lib/index.js"
                if (-not (Test-Path $cli)) {
                    throw "TypeScript CLI build output is missing. Build it first with './scripts/enre.ps1 build ts'."
                }

                Invoke-Checked -FilePath "node" -Arguments (@("--experimental-specifier-resolution=node", $cli) + $AnalyzerArgs) -WorkingDirectory $tsRoot
            }
        }
    }
}
