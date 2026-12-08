Param(
    [string]$Env = "prod",
    [string]$Flavor = "zephyr",
    [string]$Config = "",
    [string]$Project = "zephyr",
    [string]$Credentials = "",
    [switch]$SkipBuild = $false,
    [switch]$SkipNotify = $false,
    [switch]$CheckObs = $false,
    [switch]$DryRun = $false,
    [switch]$NoClean = $false,
    [switch]$AllowExample = $false
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir
Set-Location $ProjectRoot

$AppDisplayName = "Zephyr"

function Import-NotifyEnvFile {
    param([string]$FilePath)
    if (-not (Test-Path $FilePath)) { return }
    foreach ($raw in Get-Content -Path $FilePath -Encoding UTF8) {
        $line = $raw.Trim()
        if (-not $line -or $line.StartsWith("#") -or ($line.IndexOf("=") -lt 1)) { continue }
        $parts = $line.Split("=", 2)
        $key = $parts[0].Trim()
        $val = $parts[1].Trim()
        if ($val.Length -ge 2 -and (($val.StartsWith('"') -and $val.EndsWith('"')) -or ($val.StartsWith("'") -and $val.EndsWith("'")))) {
            $val = $val.Substring(1, $val.Length - 2)
        }
        if ($key -eq "DINGTALK_WEBHOOK_URL" -and -not $env:DINGTALK_WEBHOOK_URL) {
            $env:DINGTALK_WEBHOOK_URL = $val
        } elseif ($key -eq "DINGTALK_AT_MOBILES" -and -not $env:DINGTALK_AT_MOBILES) {
            $env:DINGTALK_AT_MOBILES = $val
        }
    }
}

function Test-PythonHasObs {
    param([string]$PythonExe, [string[]]$BaseArgs = @())
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        & $PythonExe @BaseArgs -c "import obs" *> $null
        return ($LASTEXITCODE -eq 0)
    } finally {
        $ErrorActionPreference = $prevPref
    }
}

function Resolve-BasePython {
    $candidates = @(
        @{ Exe = "python"; Args = @() },
        @{ Exe = "python3"; Args = @() },
        @{ Exe = "py"; Args = @("-3") }
    )
    foreach ($cand in $candidates) {
        if (Get-Command $cand.Exe -ErrorAction SilentlyContinue) {
            return $cand
        }
    }
    Write-Host "❌ 未找到 Python 3，请先安装 Python 3 后再运行。" -ForegroundColor Red
    exit 1
}

function Resolve-ObsPython {
    $candidates = @(
        @{ Exe = "python"; Args = @() },
        @{ Exe = "python3"; Args = @() },
        @{ Exe = "py"; Args = @("-3") }
    )
    $base = $null
    foreach ($cand in $candidates) {
        if (Get-Command $cand.Exe -ErrorAction SilentlyContinue) {
            if (-not $base) { $base = $cand }
            if (Test-PythonHasObs -PythonExe $cand.Exe -BaseArgs $cand.Args) {
                return $cand
            }
        }
    }
    if (-not $base) { $base = Resolve-BasePython }

    $venvDir = Join-Path $ScriptDir ".venv-obs"
    $venvPython = Join-Path $venvDir "Scripts\python.exe"
    if ((Test-Path $venvPython) -and (Test-PythonHasObs -PythonExe $venvPython)) {
        return @{ Exe = $venvPython; Args = @() }
    }

    $reqFile = Join-Path $ScriptDir "requirements-obs.txt"
    Write-Host "📦 正在准备华为云 OBS Python SDK (esdk-obs-python==3.26.6)..." -ForegroundColor Cyan
    & $base.Exe @($base.Args) -m venv $venvDir
    if ($LASTEXITCODE -eq 0 -and (Test-Path $venvPython)) {
        & $venvPython -m pip install --disable-pip-version-check -q -r $reqFile
        if ($LASTEXITCODE -eq 0 -and (Test-PythonHasObs -PythonExe $venvPython)) {
            return @{ Exe = $venvPython; Args = @() }
        }
    }

    & $base.Exe @($base.Args) -m pip install --user --disable-pip-version-check -q -r $reqFile
    if ($LASTEXITCODE -eq 0 -and (Test-PythonHasObs -PythonExe $base.Exe -BaseArgs $base.Args)) {
        return $base
    }

    Write-Host "❌ 自动安装 esdk-obs-python==3.26.6 失败，请手动执行: python -m pip install esdk-obs-python==3.26.6" -ForegroundColor Red
    exit 1
}

switch ($Env.ToLower()) {
    { $_ -in @("prod", "release") } { $Env = "prod"; $EnvLabel = "正式服" }
    "test" { $Env = "test"; $EnvLabel = "测试服" }
    "dev"  { $Env = "dev";  $EnvLabel = "开发服" }
    default { $EnvLabel = $Env }
}

if (-not $Config) {
    $Config = Join-Path $ProjectRoot "config\$Env.json"
}

$BasePython = Resolve-BasePython
$UploadScript = Join-Path $ScriptDir "obs_apk_upload.py"

if ($CheckObs) {
    $ObsPython = Resolve-ObsPython
    $CheckArgs = @($ObsPython.Args) + @($UploadScript, "--check-config", "--project", $Project)
    if ($Credentials) { $CheckArgs += @("--credentials", $Credentials) }
    $CheckOutput = & $ObsPython.Exe @CheckArgs
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $CheckInfo = ($CheckOutput -join "`n") | ConvertFrom-Json
    Write-Host ("☁️ 华为云 OBS 配置就绪: bucket={0}, prefix={1}/{2}, credentialSource={3}" -f $CheckInfo.bucket, $CheckInfo.prefix, $CheckInfo.project, $CheckInfo.credentialSource) -ForegroundColor Cyan
    exit 0
}

$Channel = "N/A"
$AppId = "N/A"
if (Test-Path $Config) {
    $CfgJson = Get-Content -Path $Config -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($CfgJson.CHANNEL_ANDROID) { $Channel = $CfgJson.CHANNEL_ANDROID }
    if ($CfgJson.APP_ID_ANDROID) { $AppId = $CfgJson.APP_ID_ANDROID }
}

if ($Env -eq "prod" -and -not $SkipBuild) {
    $VerifyScript = Join-Path $ScriptDir "verify_config.py"
    $VerifyArgs = @($BasePython.Args) + @($VerifyScript, "--env", "prod", "--config", $Config)
    if ($AllowExample) { $VerifyArgs += "--allow-example" }
    & $BasePython.Exe @VerifyArgs
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if ($DryRun) {
    $ObsPython = $BasePython
} else {
    $ObsPython = Resolve-ObsPython
    $CheckArgs = @($ObsPython.Args) + @($UploadScript, "--check-config", "--project", $Project)
    if ($Credentials) { $CheckArgs += @("--credentials", $Credentials) }
    $CheckOutput = & $ObsPython.Exe @CheckArgs
    if ($LASTEXITCODE -ne 0) {
        Write-Host "❌ 华为云 OBS 上传配置未就绪，已取消后续操作。" -ForegroundColor Red
        exit $LASTEXITCODE
    }
    $CheckInfo = ($CheckOutput -join "`n") | ConvertFrom-Json
    Write-Host ("☁️ 华为云 OBS 配置就绪: bucket={0}, prefix={1}/{2}, credentialSource={3}" -f $CheckInfo.bucket, $CheckInfo.prefix, $CheckInfo.project, $CheckInfo.credentialSource) -ForegroundColor Cyan
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "🚀 开始处理 $AppDisplayName APK ($EnvLabel | FLAVOR=$Flavor | CHANNEL=$Channel | ID=$AppId)" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

$ApkDir = Join-Path $ProjectRoot "build\app\outputs\apk\$Flavor\release"
$FlutterApkDir = Join-Path $ProjectRoot "build\app\outputs\flutter-apk"
$BuildStartTime = Get-Date

# 1. 编译 APK
if (-not $SkipBuild) {
    Write-Host "📦 正在执行 Flutter 打包 (config=$Config)..."
    if (Test-Path $ApkDir) {
        Remove-Item (Join-Path $ApkDir "*.apk") -Force -ErrorAction SilentlyContinue
    }
    if (-not $NoClean) {
        flutter clean
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }
    flutter pub get
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    flutter build apk --release `
        --flavor $Flavor `
        --target lib/main.dart `
        --dart-define-from-file=$Config `
        --split-debug-info=build/symbols `
        --obfuscate
    if ($LASTEXITCODE -ne 0) {
        Write-Host "❌ flutter build apk 失败 (exit code: $LASTEXITCODE)，已取消上传与通知！" -ForegroundColor Red
        exit $LASTEXITCODE
    }
} else {
    Write-Host "⏭️ 已跳过编译步骤，直接使用最新产物..."
}

# 2. 查找最新 APK 并校验产物有效性
$LatestApk = $null
if (Test-Path $ApkDir) {
    $LatestApk = Get-ChildItem -Path $ApkDir -Filter "*.apk" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
}
if (-not $LatestApk -and (Test-Path $FlutterApkDir)) {
    $LatestApk = Get-ChildItem -Path $FlutterApkDir -Filter "*.apk" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
}
if (-not $LatestApk -or $LatestApk.Length -le 0) {
    Write-Host "❌ 未找到有效的 APK 文件，取消后续操作: $ApkDir" -ForegroundColor Red
    exit 1
}
if (-not $SkipBuild -and ($LatestApk.LastWriteTime -lt $BuildStartTime)) {
    Write-Host "❌ 检测到 APK 并非本次编译新生成产物，取消后续操作！" -ForegroundColor Red
    exit 1
}

$OrigFileName = $LatestApk.Name
$ApkSize = "{0:N1}M" -f ($LatestApk.Length / 1MB)
Write-Host "✅ 找到 APK: $OrigFileName ($ApkSize)" -ForegroundColor Green

# 3. 本地归档备份到 dist/apks
$DistDir = Join-Path $ProjectRoot "dist\apks"
New-Item -ItemType Directory -Force -Path $DistDir | Out-Null

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$PubspecVersion = (Select-String -Path (Join-Path $ProjectRoot "pubspec.yaml") -Pattern "^version:\s*(.+)$").Matches.Groups[1].Value.Trim()
$SafeVersion = $PubspecVersion -replace "\+", "_"
if (-not $SafeVersion) { $SafeVersion = "latest" }

Copy-Item $LatestApk.FullName (Join-Path $DistDir $OrigFileName) -Force
Copy-Item $LatestApk.FullName (Join-Path $DistDir "${Flavor}_${SafeVersion}_${Env}_${Timestamp}.apk") -Force
Copy-Item $LatestApk.FullName (Join-Path $DistDir "${Flavor}_${Env}_latest.apk") -Force

# 4. 上传 APK 至华为云 OBS
Write-Host "☁️ 正在上传 APK 至华为云 OBS (project=$Project)..." -ForegroundColor Cyan
$UploadArgs = @($ObsPython.Args) + @($UploadScript, "--file", $LatestApk.FullName, "--project", $Project)
if ($Credentials) { $UploadArgs += @("--credentials", $Credentials) }
if ($DryRun) { $UploadArgs += "--dry-run" }
$UploadOutput = & $ObsPython.Exe @UploadArgs
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ 华为云 OBS 上传失败，取消发送通知！" -ForegroundColor Red
    exit $LASTEXITCODE
}
$UploadResult = ($UploadOutput -join "`n") | ConvertFrom-Json
$DownloadUrl = $UploadResult.downloadUrl
if (-not $DownloadUrl) {
    Write-Host "❌ 未获取到华为云 OBS 下载地址，取消发送通知！" -ForegroundColor Red
    exit 1
}
Write-Host "✅ OBS 对象名: $($UploadResult.objectKey)" -ForegroundColor Green
Write-Host "🌐 公网下载地址 (华为云 OBS): $DownloadUrl" -ForegroundColor Green

# 5. 发送钉钉通知（可选）
Import-NotifyEnvFile (Join-Path $ScriptDir ".notify.env")
Import-NotifyEnvFile (Join-Path $env:USERPROFILE ".zephyr_notify.env")

if ($SkipNotify -or $DryRun -or -not $env:DINGTALK_WEBHOOK_URL) {
    Write-Host "ℹ️ 未配置 DINGTALK_WEBHOOK_URL 或已跳过通知，跳过钉钉通知。" -ForegroundColor Yellow
    exit 0
}

$GitChanges = ""
$prevPref = $ErrorActionPreference
$ErrorActionPreference = "Continue"
try {
    $gitOutput = & git log -n 3 --pretty=format:"- %s (%h - %an)" 2>&1
    if ($LASTEXITCODE -eq 0 -and $gitOutput) {
        $GitChanges = ($gitOutput | Where-Object { $_ -is [string] }) -join "`n"
    }
} catch {
    $GitChanges = ""
} finally {
    $ErrorActionPreference = $prevPref
}
if (-not $GitChanges) { $GitChanges = "- 暂无 Git 提交记录" }
$BuildTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

$AtMobiles = @()
if ($env:DINGTALK_AT_MOBILES) {
    $AtMobiles = $env:DINGTALK_AT_MOBILES.Split(",") | ForEach-Object { $_.Trim() } | Where-Object { $_ }
}
$AtText = ($AtMobiles | ForEach-Object { "@$_" }) -join " "
$AtBlock = if ($AtText) { "$AtText`n`n" } else { "" }

$MarkdownText = @"
### 🚀 $AppDisplayName APK 打包完成 ($EnvLabel)

$AtBlock- **版本信息**: ``$PubspecVersion`` (``$Channel``)
- **安装包大小**: ``$ApkSize``
- **打包时间**: $BuildTime

#### 📝 最新变更内容 (最近3条提交)
$GitChanges

### 📥 [点击直接下载 APK 安装包]($DownloadUrl)
"@

$Payload = @{
    msgtype = "markdown"
    markdown = @{
        title = "$AppDisplayName APK 构建更新通知 ($EnvLabel)"
        text = $MarkdownText
    }
    at = @{
        atMobiles = $AtMobiles
        isAtAll = $false
    }
} | ConvertTo-Json -Depth 5

$Response = Invoke-RestMethod -Uri $env:DINGTALK_WEBHOOK_URL -Method Post -ContentType "application/json; charset=utf-8" -Body ([System.Text.Encoding]::UTF8.GetBytes($Payload))
Write-Host "📨 钉钉接口返回: $($Response | ConvertTo-Json -Compress)" -ForegroundColor Cyan
if ($null -eq $Response -or $Response.errcode -ne 0) {
    Write-Host "⚠️ 钉钉通知发送失败，请检查机器人安全设置。" -ForegroundColor Red
    exit 1
}
Write-Host "🎉 打包、上传华为云 OBS 并发送钉钉通知全部完成！" -ForegroundColor Green
