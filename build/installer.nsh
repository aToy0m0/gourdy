; Keep user documents/history, but remove BYOK secrets on a real uninstall.
; An installer upgrade invokes the old uninstaller with /updated: keep keys then.
!macro customInit
  InitPluginsDir
  SetOutPath "$PLUGINSDIR"
  File /oname=ensure-vc-runtime.ps1 "${BUILD_RESOURCES_DIR}\ensure-vc-runtime.ps1"
  nsExec::ExecToStack '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\ensure-vc-runtime.ps1" -Mode Check'
  Pop $0
  Pop $1
  ${If} $0 == 10
    IfSilent gourdyVcSilent
    MessageBox MB_OKCANCEL|MB_ICONINFORMATION "Gourdyに必要なMicrosoft Visual C++ v14 x64ランタイムをMicrosoft公式サイトから取得します。続いてMicrosoftのインストール画面と管理者権限の確認が表示されます。" IDOK gourdyVcInstall
    SetErrorLevel 1602
    Quit
    gourdyVcSilent:
    MessageBox MB_OK|MB_ICONSTOP "必要なVisual C++ v14 x64ランタイムがありません。通常のインストーラーを起動するか、ランタイムを先に導入してください。" /SD IDOK
    SetErrorLevel 1603
    Quit
    gourdyVcInstall:
    nsExec::ExecToStack '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\ensure-vc-runtime.ps1" -Mode Install'
    Pop $0
    Pop $1
  ${EndIf}
  ${If} $0 == 3010
    SetRebootFlag true
    MessageBox MB_OK|MB_ICONINFORMATION "ランタイムの更新にはWindowsの再起動が必要です。Gourdyは再起動後に起動してください。" /SD IDOK
  ${ElseIf} $0 != 0
    MessageBox MB_OK|MB_ICONSTOP "Visual C++ランタイムの確認・導入に失敗したため、インストールを中止します。ネット接続と管理者権限を確認してください。$\r$\n$1$\r$\n終了コード: $0" /SD IDOK
    SetErrorLevel 1603
    Quit
  ${EndIf}
  SetOutPath "$INSTDIR"
!macroend

!ifndef GOURDY_CREDENTIAL_DIR
  !define GOURDY_CREDENTIAL_DIR "$APPDATA\local-dictation-streaming\credentials"
!endif
!macro GourdyDeleteCredentials
  Delete "${GOURDY_CREDENTIAL_DIR}\openai.key"
  Delete "${GOURDY_CREDENTIAL_DIR}\gemini.key"
  Delete "${GOURDY_CREDENTIAL_DIR}\openai.key.tmp"
  Delete "${GOURDY_CREDENTIAL_DIR}\gemini.key.tmp"
  !insertmacro GourdyCheckRemoved "openai.key"
  !insertmacro GourdyCheckRemoved "gemini.key"
  !insertmacro GourdyCheckRemoved "openai.key.tmp"
  !insertmacro GourdyCheckRemoved "gemini.key.tmp"
  RMDir "${GOURDY_CREDENTIAL_DIR}"
!macroend
!macro GourdyCheckRemoved name
  IfFileExists "${GOURDY_CREDENTIAL_DIR}\${name}" 0 +3
    MessageBox MB_OK|MB_ICONSTOP "Gourdyの保存APIキーを削除できませんでした。ファイルのアクセス権を確認してから、アンインストールをやり直してください。" /SD IDOK
    Abort
!macroend
!macro customUnInstall
  ${ifNot} ${isUpdated}
    !insertmacro GourdyDeleteCredentials
  ${endIf}
!macroend
