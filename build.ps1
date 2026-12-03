# build.ps1
#
# PURPOSE:
#   Builds the workflow test project in Release configuration and runs the workflow tests, either all of
#   them (-All, the full local build and test run) or only when a change affects them (-Changed).
#
# USAGE:
#   pwsh ./build.ps1 -Help                     Print the usage text and exit 0
#   pwsh ./build.ps1 -All                      Full local build and all tests
#   pwsh ./build.ps1 -Changed [-Base <ref>]    Only when the changes since <ref> (default origin/main, else main)
#                                              plus uncommitted changes affect the tests
#   pwsh ./build.ps1 -Changed -Property Version=0.0.0-run.123
#                                              Forward MSBuild properties (-p:Name=Value) to every dotnet build and
#                                              dotnet test, with any scope; several as -Property A=1,B=2
#   Add -DryRun to any scope to print the selection (and the properties) without building anything.
#   With no arguments the usage text is printed and the script exits 1 (a scope must be chosen).
#
#   SpdxWorkflows ships SpdxTool workflow YAML files, not compiled code. Its only build is the test project
#   (test/DemaConsulting.SpdxWorkflows.Tests), which runs each workflow file with 'dotnet spdx-tool', so there
#   is no -Project switch. A change to the test project, a root workflow file (through $RuntimeReads), or a
#   file that affects the whole build (solution, project, props/targets, global.json, .editorconfig,
#   nuget.config, tool manifest, this script, scripts/ProjectScripts.psm1) runs the build and tests; other
#   changes, such as documentation, select nothing.
#
#   The tests are platform-specific: like CI, the script runs the AnyOS tests plus the Windows tests on
#   Windows and the Linux tests elsewhere. The test platform is detected from global.json:
#   "test": { "runner": "Microsoft.Testing.Platform" } runs 'dotnet test --project <path> --report-trx',
#   anything else runs VSTest 'dotnet test <path> --logger trx'; results go to artifacts/tests either way.
#
# EXTENSION POINTS:
#   Search for "[PROJECT-SPECIFIC]" comments to find the designated locations
#   for adding project-specific build or test operations.
#
# CUSTOMIZATION:
#   This script belongs to the project: extend it as the project grows. Add steps at the
#   [PROJECT-SPECIFIC] points and add optional parameters that focus a run. The reusable scoping
#   logic lives in scripts/ProjectScripts.psm1, which is delivered by the Agents release zip, is
#   shared across repositories, and must never be edited here.
#   With no arguments the script prints the usage text and exits 1; -All must still build and run
#   the standard test suite (agents rely on that), and never remove or weaken a test step to make
#   it pass.

param(
    # Full local build and all tests.
    [switch]$All,

    # Build and test only when the changed files affect the tests.
    [switch]$Changed,

    # Git reference to compare against for -Changed (default: origin/main, else main).
    [string]$Base,

    # MSBuild properties (Name=Value) forwarded to every dotnet build and dotnet test, e.g. Version=1.2.3.
    [string[]]$Property,

    # Print the selection and exit without building.
    [switch]$DryRun,

    # Print the usage text and exit 0.
    [switch]$Help
)

Import-Module (Join-Path $PSScriptRoot 'scripts/ProjectScripts.psm1') -Force

# [PROJECT-SPECIFIC] The solution the full build restores, builds, and tests. It lives with the test project,
# because the repository has no root solution.
$Solution = 'test/DemaConsulting.SpdxWorkflows.Tests/DemaConsulting.SpdxWorkflows.Tests.sln'

# [PROJECT-SPECIFIC] Repository files that tests read at run time (through the repository root, not through a
# project item), mapped to the test project that reads them. Keep in step with the tests.
#   - Every test runs a root workflow file (Add*.yaml, Get*.yaml, Enhance*.yaml) with 'dotnet spdx-tool'.
$RuntimeReads = [ordered]@{
    '^(Add|Get|Enhance)[A-Za-z]+\.yaml$' = 'DemaConsulting.SpdxWorkflows.Tests'
}

# [PROJECT-SPECIFIC] Folders scanned for projects. pack/ holds only the NuGet packaging project, which CI packs
# separately and which no test references, so it is left out.
$ProjectRoots = @('test')

# [PROJECT-SPECIFIC] The workflow tests are platform-specific (TestCategory AnyOS, Windows, or Linux); run the
# same selection as CI does on this operating system.
$TestFilter = $IsWindows ? 'TestCategory=AnyOS|TestCategory=Windows' : 'TestCategory=AnyOS|TestCategory=Linux'

# Test platform: global.json selects Microsoft.Testing.Platform with "test": { "runner": "Microsoft.Testing.Platform" };
# otherwise VSTest is used. The platform decides the 'dotnet test' arguments (see Invoke-DotnetTest).
$UseTestingPlatform = $false
if (Test-Path global.json) {
    try { $UseTestingPlatform = (Get-Content -Raw global.json | ConvertFrom-Json).test.runner -eq 'Microsoft.Testing.Platform' }
    catch { Write-Host "Warning: global.json could not be read; assuming VSTest." }
}

function Invoke-DotnetTest {
    # Runs the tests of one project or solution against the existing build, limited to this platform's categories
    param([string]$Path)

    if ($UseTestingPlatform) {
        dotnet test --project $Path --no-build --configuration Release @PropertyArgs --filter $TestFilter --report-trx --results-directory artifacts/tests
    } else {
        dotnet test $Path --no-build --configuration Release @PropertyArgs --filter $TestFilter --logger trx --results-directory artifacts/tests
    }
}

# ==============================================================================
# USAGE AND SCOPE VALIDATION
# ==============================================================================

function Show-Usage {
    Write-ScriptUsage -Script 'build.ps1' -IterateWith '-Changed' `
        -Purpose 'build the workflow test project (Release) and run the workflow tests for this platform.' `
        -Options ([ordered]@{
            '-All'                   = 'Full local build and all tests; cannot be combined with another scope.'
            '-Changed'               = 'Only when files changed since the base, plus uncommitted files, affect the tests.'
            '-Base <ref>'            = 'Base reference for -Changed (default origin/main, else main).'
            '-Property <Name=Value>' = 'MSBuild property for every dotnet build and test; several as A=1,B=2.'
            '-DryRun'                = 'Print what would be built, tested, and skipped, then exit 0 without running anything.'
            '-Help'                  = 'Print this text and exit 0.'
        }) `
        -Examples @('-Changed', '-Changed -DryRun', '-Changed -Property Version=0.0.0-run.123', '-All')
}

if ($Help) { Show-Usage; exit 0 }

$scopeProblems = Test-ScopeArguments -Base $Base -Scopes ([ordered]@{
        All     = $All.IsPresent
        Changed = $Changed.IsPresent
    })
if ($scopeProblems.Count -gt 0) {
    $scopeProblems | ForEach-Object { Write-Host "Error: $_" }
    Write-Host ""
    Show-Usage
    exit 1
}

# MSBuild properties forwarded to every dotnet restore, build, and test as -p:Name=Value
try { $PropertyArgs = ConvertTo-MSBuildPropertyArgs $Property }
catch { Write-Host "Error: $($_.Exception.Message)"; exit 1 }
if ($PropertyArgs.Count -gt 0) { Write-Host "MSBuild properties: $($PropertyArgs -join ' ')" }

$buildError = $false

# ==============================================================================
# SCOPED BUILD (-Changed)
# Selects the affected test projects; falls back to the full build when needed.
# ==============================================================================

$scoped = $false
if (-not $All) {
    $graph = Get-ProjectGraph -Root $ProjectRoots
    $selected = [System.Collections.Generic.HashSet[string]]::new()
    $fullReason = $null

    $changedFiles = Get-ChangedFiles -Base $Base
    if ($null -eq $changedFiles) {
        $fullReason = 'the changed files could not be determined'
    } else {
        Write-Host "Changed files: $($changedFiles.Count)"
        $fullReason = Add-ChangedProjects -Graph $graph -Files $changedFiles -Selected $selected -RuntimeReads $RuntimeReads
    }

    if ($fullReason) {
        Write-Host "Full build required: $fullReason."
    } else {
        Expand-ReferencingProjects -Graph $graph -Selected $selected

        $tests = @($graph.Values | Where-Object { $selected.Contains($_.Name) -and $_.Directory -like 'test/*' })
        if ($tests.Count -eq 0) {
            Write-Host "Nothing to build: no changed file is read by the build."
            exit 0
        }

        Write-Host "Affected test projects (built and tested):"
        $tests | ForEach-Object { Write-Host "  $($_.Name)" }
        if ($DryRun) {
            Write-Host "Test filter: $TestFilter"
            Write-Host "Dry run: nothing was built or tested."
            exit 0
        }

        $scoped = $true

        # [PROJECT-SPECIFIC] The tests run the workflows with the local spdx-tool, so restore the dotnet tools first
        dotnet tool restore
        if ($LASTEXITCODE -ne 0) { $buildError = $true }

        if (-not $buildError) {
            foreach ($entry in $tests) {
                Write-Host "Building $($entry.Name)..."
                dotnet build $entry.Path --configuration Release @PropertyArgs
                if ($LASTEXITCODE -ne 0) { $buildError = $true }
            }
        }

        if (-not $buildError) {
            foreach ($entry in $tests) {
                Write-Host "Running tests: $($entry.Name)..."
                Invoke-DotnetTest $entry.Path
                if ($LASTEXITCODE -ne 0) { $buildError = $true }
            }
        } else {
            Write-Host "Skipping tests: the build failed."
        }
    }
}

if ($DryRun -and -not $scoped) {
    Write-Host "Test filter: $TestFilter"
    Write-Host "Dry run: would run the full build and all tests."
    exit 0
}

# ==============================================================================
# FULL BUILD (-All, or a scoped run that needs everything)
# ==============================================================================

if (-not $scoped) {
    # Each step runs only if the steps before it succeeded, so tests never run against stale binaries
    $failedStep = $null   # the step that failed first, so the skip message names the real cause

    # [PROJECT-SPECIFIC] The tests run the workflows with the local spdx-tool, so restore the dotnet tools first
    Write-Host "Restoring tools..."
    dotnet tool restore
    if ($LASTEXITCODE -ne 0) { $buildError = $true; $failedStep = 'restore' }

    if (-not $buildError) {
        Write-Host "Restoring dependencies..."
        dotnet restore $Solution @PropertyArgs
        if ($LASTEXITCODE -ne 0) { $buildError = $true; $failedStep = 'restore' }
    }

    if (-not $buildError) {
        Write-Host "Building..."
        dotnet build $Solution --no-restore --configuration Release @PropertyArgs
        if ($LASTEXITCODE -ne 0) { $buildError = $true; $failedStep = 'build' }
    }

    if (-not $buildError) {
        Write-Host "Running tests ($TestFilter)..."
        Invoke-DotnetTest $Solution
        if ($LASTEXITCODE -ne 0) { $buildError = $true }
    } elseif ($failedStep -eq 'restore') {
        Write-Host "Skipping build and tests: restore failed."
    } else {
        Write-Host "Skipping tests: the build failed."
    }

    # [PROJECT-SPECIFIC] Add additional build steps here (e.g., packaging, publishing).
    # Guard steps that depend on the build with: if (-not $buildError) { ... }
}

if (-not $buildError) {
    Write-Host "Build and tests completed successfully!"
}

exit ($buildError ? 1 : 0)
