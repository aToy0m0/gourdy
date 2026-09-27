const {test}=require('node:test');
const {execFileSync}=require('node:child_process');
const path=require('node:path');
test('VC prerequisite rejects unsigned downloads, cancellation and absent post-install runtime',{skip:process.platform!=='win32'},()=>{
 const script=path.resolve('build/ensure-vc-runtime.ps1').replaceAll("'","''");
 execFileSync('powershell.exe',['-NoProfile','-NonInteractive','-Command',`
 $ErrorActionPreference='Stop'
 . '${script}'
 function Invoke-WebRequest {}
 $script:status='Valid'; $script:publisher='O=Microsoft Corporation'; $script:code=0; $script:installed=$true; $script:runs=0
 function Get-AuthenticodeSignature { @{Status=$script:status; SignerCertificate=@{Subject=$script:publisher}} }
 function Start-Process { $script:runs++; @{ExitCode=$script:code} }
 function Test-VcRuntime { $script:installed }
 function ExpectFailure { try { Install-VcRuntime; throw 'UNEXPECTED_SUCCESS' } catch { if($_.Exception.Message -eq 'UNEXPECTED_SUCCESS'){throw} } }
 $script:status='NotSigned'; ExpectFailure
 $script:status='Valid'; $script:publisher='O=Unknown'; ExpectFailure
 if($script:runs -ne 0){throw 'Untrusted executable was launched'}
 $script:publisher='O=Microsoft Corporation'; $script:code=1602; ExpectFailure
 $script:code=0; $script:installed=$false; ExpectFailure
 $script:installed=$true
 if((Install-VcRuntime) -ne 0){throw 'Success rejected'}
 $script:code=3010
 if((Install-VcRuntime) -ne 3010){throw 'Reboot status lost'}
 $script:code=1638
 if((Install-VcRuntime) -ne 0){throw 'Verified newer runtime rejected'}
 `],{stdio:'pipe'});
});
