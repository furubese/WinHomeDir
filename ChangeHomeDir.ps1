param(
    [string]$UserName
)

# --- 引数が無かったら対話入力 ---
if (-not $UserName -or $UserName.Trim() -eq "") {
    $UserName = Read-Host "対象のユーザー名を入力してください（例：日本語名）"
}

$backup_profile_path = 'C:\Backup_Profile.reg'
$user_dir = 'C:\Users'

# --- SID を取得 ---
$sid = Get-CimInstance Win32_UserProfile | Where-Object {$_.LocalPath -eq "$user_dir\$UserName"} | Select-Object -ExpandProperty SID
if (-not $sid) {
    Write-Error "ユーザー [$UserName] の SID が取得できませんでした。"
    exit 1
}

# --- プロファイルレジストリキー ---
$reg_key = "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$sid"

# --- DIR /X を使って 8.3 名を取得 ---
$dir_output = cmd /c "dir /x `"$user_dir`""
$line = $dir_output | Select-String -Pattern $UserName

# --- 8dot3 名を抽出 ---
$columns = $line.ToString() -split '\s+'
$shortname = $columns[-2]  # 最後から2番目が短い 8.3 名

Write-Host "Short name detected: $shortname"

# --- レジストリのバックアップ ---
reg export "$reg_key" "$backup_profile_path" /y

# --- 新しい ProfileImagePath を設定 ---
$new_path = "$user_dir\$shortname"

Write-Host "Setting ProfileImagePath to: $new_path"

reg add "$reg_key" /v "ProfileImagePath" /t REG_EXPAND_SZ /d "$new_path" /f

Write-Host "DONE: $UserName -> $shortname"

