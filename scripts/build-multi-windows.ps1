#requires -Version 7.3
param([Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
Set-Location "$PSScriptRoot/.."
$source = [version](Get-Content -Raw package.json | ConvertFrom-Json).version
if ($Version -ne "$($source.Major).$($source.Minor).$($source.Build + 4)") {
    throw "Multi version does not match upstream $source"
}

# Keep the upstream version in Git. Only the build uses the Multi patch offset.
$originals = @{}
try {
    foreach ($path in 'package.json', 'src-tauri/tauri.conf.json', 'src-tauri/Cargo.toml', 'src-tauri/Cargo.lock') {
        $originals[$path] = Get-Content -LiteralPath $path -Raw
        $prefix = if ($path.EndsWith('.json')) { '(?m)^  "version": "' } else { '(?m)^name = "cc-switch"\r?\nversion = "' }
        $pattern = "($prefix)$([regex]::Escape($source.ToString()))`""
        if ([regex]::Matches($originals[$path], $pattern).Count -ne 1) { throw "Unexpected version in $path" }
        $stamped = $originals[$path] -creplace $pattern, ('${1}' + $Version + '"')
        Set-Content -LiteralPath $path -NoNewline -Value $stamped -Encoding utf8NoBOM
    }
    pnpm.cmd install --frozen-lockfile
    pnpm.cmd typecheck
    $env:TZ = 'Asia/Tokyo'
    pnpm.cmd test:unit tests/lib/usageRange.test.ts tests/components/DeviceUsage.test.ts tests/components/UsageDashboard.smoke.test.tsx tests/components/UsageTrendChart.test.ts tests/components/UsageDateRangePicker.test.tsx tests/components/UsageHeatmap.monthLabels.test.ts tests/components/UsageHeatmap.selection.test.tsx tests/components/RequestDetailPanel.test.tsx tests/components/RequestLogTable.test.tsx tests/contexts/UpdateContext.autoUpdate.test.tsx tests/components/AutoUpdatePrompt.test.tsx tests/components/TrayPanelUsageTab.test.tsx tests/components/UsageDashboard.test.tsx tests/components/UsageExportDialog.test.tsx
    pnpm.cmd tauri build --ci --bundles msi -- --locked

    $env:CARGO_PROFILE_TEST_DEBUG = '0'
    $env:CARGO_PROFILE_TEST_INCREMENTAL = 'false'
    cargo.exe test --locked --manifest-path src-tauri/Cargo.toml --lib -- commands::device_sync:: database::dao::usage_rollup:: services::usage_export::tests:: services::usage_stats::tests::test_get_daily_trends services::usage_stats::tests::test_get_first_usage_date services::usage_stats::tests::test_get_usage_summary_excludes_partial_rollup stepcode_migration_adds_enabled_stepcode_to_v31_and_fresh_databases

    $target = $env:CARGO_TARGET_DIR ?? 'src-tauri/target'
    $app = Get-Item -LiteralPath "$target/release/cc-switch.exe"
    if ($app.VersionInfo.ProductName -ne 'CC Switch Multi' -or $app.VersionInfo.ProductVersion -ne $Version) {
        throw 'Windows executable identity mismatch'
    }
    $msi = @(Get-ChildItem -Path "$target/release/bundle/msi/CC Switch Multi_${Version}_x64_*.msi")
    if ($msi.Count -ne 1) { throw "Expected one Windows x64 MSI for $Version" }
    $installer = New-Object -ComObject WindowsInstaller.Installer
    $db = $installer.OpenDatabase($msi[0].FullName, 0)
    $properties = @{ProductName='CC Switch Multi'; ProductVersion=$Version; UpgradeCode='{825D390A-8075-5815-89F9-041922C60480}'}
    foreach ($key in $properties.Keys) {
        $view = $db.OpenView("SELECT Value FROM Property WHERE Property='$key'")
        $view.Execute()
        if ($view.Fetch().StringData(1) -ne $properties[$key]) { throw "MSI $key mismatch" }
        $view.Close()
    }
    New-Item -ItemType Directory -Force -Path out | Out-Null
    $name = "CC-Switch-Multi-$Version-Windows-x64.msi"
    Copy-Item -LiteralPath $msi[0].FullName -Destination "out/$name"
    $hash = (Get-FileHash -LiteralPath "out/$name" -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath out/SHA256SUMS.txt -Encoding ascii -NoNewline -Value "$hash  $name`n"
    Write-Output "Verified $name ($hash)"
} finally {
    foreach ($path in $originals.Keys) {
        Set-Content -LiteralPath $path -NoNewline -Value $originals[$path] -Encoding utf8NoBOM
    }
}
