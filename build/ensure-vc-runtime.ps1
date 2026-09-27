param([ValidateSet('Check', 'Install')][string]$Mode = 'Check')
$ErrorActionPreference = 'Stop'
# Baseline verified with the packaged native dependencies. Newer v14 is compatible.
$minimumVersion = [version]'14.50.35719.0'

function Test-VcRuntime {
    foreach ($view in @([Microsoft.Win32.RegistryView]::Registry64, [Microsoft.Win32.RegistryView]::Registry32)) {
        $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, $view)
        $key = $null
        try {
            $key = $base.OpenSubKey('SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64')
            if ($key -and $key.GetValue('Installed') -eq 1) {
                $version = [version](([string]$key.GetValue('Version')).TrimStart('v', 'V'))
                if ($version -ge $minimumVersion) { return $true }
            }
        } finally {
            if ($key) { $key.Dispose() }
            $base.Dispose()
        }
    }
    return $false
}

function Install-VcRuntime {
    $destination = Join-Path $PSScriptRoot 'vc_redist.x64.exe'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -UseBasicParsing -Uri 'https://aka.ms/vc14/vc_redist.x64.exe' -OutFile $destination -TimeoutSec 180
    $signature = Get-AuthenticodeSignature -LiteralPath $destination
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch '(^|,\s*)O=Microsoft Corporation(,|$)') {
        throw 'Microsoft signature verification failed. The downloaded installer was not executed.'
    }
    # The Microsoft installer requests elevation itself and displays its licence/UI.
    $process = Start-Process -FilePath $destination -ArgumentList '/install', '/norestart' -WindowStyle Normal -Wait -PassThru
    if ($process.ExitCode -notin @(0, 3010, 1638)) {
        throw "Microsoft runtime installation failed or was cancelled (exit $($process.ExitCode))."
    }
    if (!(Test-VcRuntime)) { throw 'Required x64 runtime was not detected after installation.' }
    if ($process.ExitCode -eq 3010) { return 3010 }
    return 0
}

if ($MyInvocation.InvocationName -ne '.') {
    try {
        if (Test-VcRuntime) { exit 0 }
        if ($Mode -eq 'Check') { exit 10 }
        exit (Install-VcRuntime)
    } catch {
        # NSIS captures this diagnostic and displays it instead of continuing silently.
        [Console]::Error.WriteLine($_.Exception.Message)
        exit 1
    }
}
