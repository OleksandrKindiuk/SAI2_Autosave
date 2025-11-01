# ======================================
#   SAI2 Manager Pro v3.0 - Enhanced UI
#   Покращена версія інтерфейсу
# ======================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Конфіг
$configPath = Join-Path $PSScriptRoot "sai2_config.json"

function Load-Config {
    if (Test-Path $configPath) {
        try {
            $json = Get-Content $configPath -Raw -Encoding UTF8 | ConvertFrom-Json
            return @{
                sai2_path = $json.sai2_path
                project_files = @($json.project_files)
                last_opened_file = $json.last_opened_file
                autosave_value = $json.autosave_value
                autosave_unit = $json.autosave_unit
                backup_check_value = $json.backup_check_value
                backup_check_unit = $json.backup_check_unit
                auto_open_last = $json.auto_open_last
            }
        } catch {
            return $null
        }
    }
    return $null
}

function Save-Config {
    param($cfg)
    $json = @{
        sai2_path = $cfg.sai2_path
        project_files = $cfg.project_files
        last_opened_file = $cfg.last_opened_file
        autosave_value = $cfg.autosave_value
        autosave_unit = $cfg.autosave_unit
        backup_check_value = $cfg.backup_check_value
        backup_check_unit = $cfg.backup_check_unit
        auto_open_last = $cfg.auto_open_last
    } | ConvertTo-Json -Depth 10
    [System.IO.File]::WriteAllText($configPath, $json, [System.Text.Encoding]::UTF8)
}

$config = Load-Config
if (!$config) {
    $config = @{
        sai2_path = "C:\Program Files\PaintToolSAI2\sai2.exe"
        project_files = @()
        last_opened_file = ""
        autosave_value = 2
        autosave_unit = "хв"
        backup_check_value = 15
        backup_check_unit = "сек"
        auto_open_last = $true
    }
}

# Функція Ctrl+S
Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    public class WinAPI {
        [DllImport("user32.dll")]
        public static extern IntPtr FindWindow(string lpClassName, string lpWindowName);
        [DllImport("user32.dll")]
        public static extern bool SetForegroundWindow(IntPtr hWnd);
        [DllImport("user32.dll")]
        public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, int dwExtraInfo);
        public const int VK_CONTROL = 0x11;
        public const int VK_S = 0x53;
        public const uint KEYEVENTF_KEYUP = 0x0002;
    }
"@

function Send-SaveCommand {
    $process = Get-Process sai2 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($process -and $process.MainWindowHandle -ne 0) {
        [WinAPI]::SetForegroundWindow($process.MainWindowHandle) | Out-Null
        Start-Sleep -Milliseconds 100
        [WinAPI]::keybd_event([WinAPI]::VK_CONTROL, 0, 0, 0)
        Start-Sleep -Milliseconds 50
        [WinAPI]::keybd_event([WinAPI]::VK_S, 0, 0, 0)
        Start-Sleep -Milliseconds 50
        [WinAPI]::keybd_event([WinAPI]::VK_S, 0, [WinAPI]::KEYEVENTF_KEYUP, 0)
        [WinAPI]::keybd_event([WinAPI]::VK_CONTROL, 0, [WinAPI]::KEYEVENTF_KEYUP, 0)
        return $true
    }
    return $false
}

function Convert-ToSeconds {
    param($value, $unit)
    switch ($unit) {
        "сек" { return $value }
        "хв" { return $value * 60 }
        "год" { return $value * 3600 }
    }
    return $value
}

$global:monitoringActive = $false
$global:monitorTimer = $null

# ============= ENHANCED GUI =============

# Створюємо основну форму
$form = New-Object System.Windows.Forms.Form
$form.Text = "🎨 SAI2 Manager Pro v3.0 - Adaptive"
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "Sizable"
$form.MinimumSize = New-Object System.Drawing.Size(700, 500)
$form.Size = New-Object System.Drawing.Size(920, 750)
$form.BackColor = [System.Drawing.Color]::FromArgb(240, 244, 248)
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9)

# Створюємо панель з прокруткою
$scrollPanel = New-Object System.Windows.Forms.Panel
$scrollPanel.Location = New-Object System.Drawing.Point(0, 0)
$scrollPanel.Dock = "Fill"
$scrollPanel.AutoScroll = $true
$scrollPanel.BackColor = [System.Drawing.Color]::FromArgb(240, 244, 248)
$form.Controls.Add($scrollPanel)

# Створюємо контейнер для всіх елементів
$mainPanel = New-Object System.Windows.Forms.Panel
$mainPanel.Location = New-Object System.Drawing.Point(0, 0)
$mainPanel.Size = New-Object System.Drawing.Size(880, 720)
$mainPanel.BackColor = [System.Drawing.Color]::Transparent
$scrollPanel.Controls.Add($mainPanel)

# ===== GRADIENT HEADER =====
$panelHeader = New-Object System.Windows.Forms.Panel
$panelHeader.Location = New-Object System.Drawing.Point(0, 0)
$panelHeader.Size = New-Object System.Drawing.Size(880, 65)
$panelHeader.BackColor = [System.Drawing.Color]::FromArgb(67, 97, 238)
$mainPanel.Controls.Add($panelHeader)

$labelTitle = New-Object System.Windows.Forms.Label
$labelTitle.Text = "🎨 SAI2 Manager Pro"
$labelTitle.Location = New-Object System.Drawing.Point(20, 10)
$labelTitle.Size = New-Object System.Drawing.Size(600, 30)
$labelTitle.Font = New-Object System.Drawing.Font("Segoe UI", 18, [System.Drawing.FontStyle]::Bold)
$labelTitle.ForeColor = [System.Drawing.Color]::White
$panelHeader.Controls.Add($labelTitle)

$labelSubtitle = New-Object System.Windows.Forms.Label
$labelSubtitle.Text = "⚡ Автозбереження • 📦 Автобекапи • 🎯 Управління проектами"
$labelSubtitle.Location = New-Object System.Drawing.Point(22, 40)
$labelSubtitle.Size = New-Object System.Drawing.Size(600, 20)
$labelSubtitle.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$labelSubtitle.ForeColor = [System.Drawing.Color]::FromArgb(220, 230, 255)
$panelHeader.Controls.Add($labelSubtitle)

$labelVersion = New-Object System.Windows.Forms.Label
$labelVersion.Text = "v3.0"
$labelVersion.Location = New-Object System.Drawing.Point(840, 10)
$labelVersion.Size = New-Object System.Drawing.Size(60, 25)
$labelVersion.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$labelVersion.ForeColor = [System.Drawing.Color]::FromArgb(220, 230, 255)
$labelVersion.TextAlign = "MiddleRight"
$panelHeader.Controls.Add($labelVersion)

$yPos = 75

# ===== SAI2 PATH SECTION =====
$groupSai2 = New-Object System.Windows.Forms.GroupBox
$groupSai2.Text = "  📂 Шлях до SAI2  "
$groupSai2.Location = New-Object System.Drawing.Point(20, $yPos)
$groupSai2.Size = New-Object System.Drawing.Size(880, 60)
$groupSai2.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$groupSai2.ForeColor = [System.Drawing.Color]::FromArgb(55, 71, 133)
$groupSai2.BackColor = [System.Drawing.Color]::White
$mainPanel.Controls.Add($groupSai2)

$textSai2Path = New-Object System.Windows.Forms.TextBox
$textSai2Path.Location = New-Object System.Drawing.Point(15, 25)
$textSai2Path.Size = New-Object System.Drawing.Size(715, 26)
$textSai2Path.Text = $config.sai2_path
$textSai2Path.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$textSai2Path.BorderStyle = "FixedSingle"
$groupSai2.Controls.Add($textSai2Path)

$btnBrowseSai2 = New-Object System.Windows.Forms.Button
$btnBrowseSai2.Text = "📁 Обрати"
$btnBrowseSai2.Location = New-Object System.Drawing.Point(738, 24)
$btnBrowseSai2.Size = New-Object System.Drawing.Size(130, 28)
$btnBrowseSai2.BackColor = [System.Drawing.Color]::FromArgb(67, 97, 238)
$btnBrowseSai2.ForeColor = [System.Drawing.Color]::White
$btnBrowseSai2.FlatStyle = "Flat"
$btnBrowseSai2.FlatAppearance.BorderSize = 0
$btnBrowseSai2.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$btnBrowseSai2.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnBrowseSai2.Add_MouseEnter({
    $btnBrowseSai2.BackColor = [System.Drawing.Color]::FromArgb(87, 117, 255)
})
$btnBrowseSai2.Add_MouseLeave({
    $btnBrowseSai2.BackColor = [System.Drawing.Color]::FromArgb(67, 97, 238)
})
$btnBrowseSai2.Add_Click({
    $openFile = New-Object System.Windows.Forms.OpenFileDialog
    $openFile.Filter = "EXE файли (*.exe)|*.exe"
    $openFile.Title = "Виберіть sai2.exe"
    if ($openFile.ShowDialog() -eq "OK") {
        $textSai2Path.Text = $openFile.FileName
    }
})
$groupSai2.Controls.Add($btnBrowseSai2)

$tooltip = New-Object System.Windows.Forms.ToolTip
$tooltip.SetToolTip($btnBrowseSai2, "Оберіть виконавчий файл SAI2")

$yPos += 70

# ===== PROJECT FILES SECTION =====
$groupFiles = New-Object System.Windows.Forms.GroupBox
$groupFiles.Text = "  📁 Проекти (автоматичне сортування за датою)  "
$groupFiles.Location = New-Object System.Drawing.Point(20, $yPos)
$groupFiles.Size = New-Object System.Drawing.Size(880, 210)
$groupFiles.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$groupFiles.ForeColor = [System.Drawing.Color]::FromArgb(55, 71, 133)
$groupFiles.BackColor = [System.Drawing.Color]::White
$mainPanel.Controls.Add($groupFiles)

$listFiles = New-Object System.Windows.Forms.ListView
$listFiles.Location = New-Object System.Drawing.Point(15, 28)
$listFiles.Size = New-Object System.Drawing.Size(850, 140)
$listFiles.View = "Details"
$listFiles.FullRowSelect = $true
$listFiles.GridLines = $true
$listFiles.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$listFiles.BackColor = [System.Drawing.Color]::FromArgb(250, 252, 255)
$listFiles.BorderStyle = "FixedSingle"

[void]$listFiles.Columns.Add("Назва файлу", 260)
[void]$listFiles.Columns.Add("Папка", 430)
[void]$listFiles.Columns.Add("Змінено", 145)

function Update-FileList {
    $listFiles.Items.Clear()
    
    $validFiles = @()
    $fileDataList = @()
    
    foreach ($filePath in $config.project_files) {
        if (Test-Path $filePath) {
            $validFiles += $filePath
            $fileInfo = Get-Item $filePath
            $fileDataList += @{
                Path = $filePath
                Name = $fileInfo.Name
                Directory = $fileInfo.DirectoryName
                LastWrite = $fileInfo.LastWriteTime
            }
        }
    }
    
    if ($validFiles.Count -ne $config.project_files.Count) {
        $config.project_files = $validFiles
        Save-Config $config
    }
    
    $sortedFiles = $fileDataList | Sort-Object LastWrite -Descending
    
    foreach ($fileData in $sortedFiles) {
        $item = New-Object System.Windows.Forms.ListViewItem($fileData.Name)
        $item.SubItems.Add($fileData.Directory) | Out-Null
        $item.SubItems.Add($fileData.LastWrite.ToString("dd.MM.yyyy HH:mm")) | Out-Null
        $item.Tag = $fileData.Path
        $listFiles.Items.Add($item) | Out-Null
    }
    
    if ($config.last_opened_file) {
        foreach ($item in $listFiles.Items) {
            if ($item.Tag -eq $config.last_opened_file) {
                $item.Selected = $true
                $item.EnsureVisible()
                break
            }
        }
    }
}

$groupFiles.Controls.Add($listFiles)

# File buttons
$btnPanel = New-Object System.Windows.Forms.Panel
$btnPanel.Location = New-Object System.Drawing.Point(15, 175)
$btnPanel.Size = New-Object System.Drawing.Size(850, 28)
$btnPanel.BackColor = [System.Drawing.Color]::Transparent
$groupFiles.Controls.Add($btnPanel)

$btnAddFiles = New-Object System.Windows.Forms.Button
$btnAddFiles.Text = "➕ Додати"
$btnAddFiles.Location = New-Object System.Drawing.Point(0, 0)
$btnAddFiles.Size = New-Object System.Drawing.Size(140, 28)
$btnAddFiles.BackColor = [System.Drawing.Color]::FromArgb(46, 204, 113)
$btnAddFiles.ForeColor = [System.Drawing.Color]::White
$btnAddFiles.FlatStyle = "Flat"
$btnAddFiles.FlatAppearance.BorderSize = 0
$btnAddFiles.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$btnAddFiles.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnAddFiles.Add_MouseEnter({
    $btnAddFiles.BackColor = [System.Drawing.Color]::FromArgb(56, 224, 133)
})
$btnAddFiles.Add_MouseLeave({
    $btnAddFiles.BackColor = [System.Drawing.Color]::FromArgb(46, 204, 113)
})
$btnAddFiles.Add_Click({
    $openFile = New-Object System.Windows.Forms.OpenFileDialog
    $openFile.Filter = "SAI2 файли (*.sai2)|*.sai2"
    $openFile.Multiselect = $true
    $openFile.Title = "Виберіть файли проектів"
    if ($openFile.ShowDialog() -eq "OK") {
        foreach ($file in $openFile.FileNames) {
            if ($config.project_files -notcontains $file) {
                $config.project_files += $file
            }
        }
        Update-FileList
        Save-Config $config
    }
})
$btnPanel.Controls.Add($btnAddFiles)

$btnRemoveFile = New-Object System.Windows.Forms.Button
$btnRemoveFile.Text = "➖ Видалити"
$btnRemoveFile.Location = New-Object System.Drawing.Point(150, 0)
$btnRemoveFile.Size = New-Object System.Drawing.Size(130, 28)
$btnRemoveFile.BackColor = [System.Drawing.Color]::FromArgb(231, 76, 60)
$btnRemoveFile.ForeColor = [System.Drawing.Color]::White
$btnRemoveFile.FlatStyle = "Flat"
$btnRemoveFile.FlatAppearance.BorderSize = 0
$btnRemoveFile.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$btnRemoveFile.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnRemoveFile.Add_MouseEnter({
    $btnRemoveFile.BackColor = [System.Drawing.Color]::FromArgb(251, 96, 80)
})
$btnRemoveFile.Add_MouseLeave({
    $btnRemoveFile.BackColor = [System.Drawing.Color]::FromArgb(231, 76, 60)
})
$btnRemoveFile.Add_Click({
    if ($listFiles.SelectedItems.Count -gt 0) {
        $selectedPath = $listFiles.SelectedItems[0].Tag
        $config.project_files = $config.project_files | Where-Object { $_ -ne $selectedPath }
        Update-FileList
        Save-Config $config
    }
})
$btnPanel.Controls.Add($btnRemoveFile)

$btnOpenFolder = New-Object System.Windows.Forms.Button
$btnOpenFolder.Text = "📂 Папка"
$btnOpenFolder.Location = New-Object System.Drawing.Point(290, 0)
$btnOpenFolder.Size = New-Object System.Drawing.Size(130, 28)
$btnOpenFolder.BackColor = [System.Drawing.Color]::FromArgb(52, 152, 219)
$btnOpenFolder.ForeColor = [System.Drawing.Color]::White
$btnOpenFolder.FlatStyle = "Flat"
$btnOpenFolder.FlatAppearance.BorderSize = 0
$btnOpenFolder.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$btnOpenFolder.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnOpenFolder.Add_MouseEnter({
    $btnOpenFolder.BackColor = [System.Drawing.Color]::FromArgb(72, 172, 239)
})
$btnOpenFolder.Add_MouseLeave({
    $btnOpenFolder.BackColor = [System.Drawing.Color]::FromArgb(52, 152, 219)
})
$btnOpenFolder.Add_Click({
    if ($listFiles.SelectedItems.Count -gt 0) {
        $filePath = $listFiles.SelectedItems[0].Tag
        $folder = Split-Path $filePath -Parent
        if (Test-Path $folder) {
            Start-Process "explorer.exe" -ArgumentList $folder
        }
    }
})
$btnPanel.Controls.Add($btnOpenFolder)

$btnClearAll = New-Object System.Windows.Forms.Button
$btnClearAll.Text = "🗑 Очистити"
$btnClearAll.Location = New-Object System.Drawing.Point(430, 0)
$btnClearAll.Size = New-Object System.Drawing.Size(130, 28)
$btnClearAll.BackColor = [System.Drawing.Color]::FromArgb(149, 165, 166)
$btnClearAll.ForeColor = [System.Drawing.Color]::White
$btnClearAll.FlatStyle = "Flat"
$btnClearAll.FlatAppearance.BorderSize = 0
$btnClearAll.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$btnClearAll.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnClearAll.Add_MouseEnter({
    $btnClearAll.BackColor = [System.Drawing.Color]::FromArgb(169, 185, 186)
})
$btnClearAll.Add_MouseLeave({
    $btnClearAll.BackColor = [System.Drawing.Color]::FromArgb(149, 165, 166)
})
$btnClearAll.Add_Click({
    $result = [System.Windows.Forms.MessageBox]::Show(
        "Видалити всі файли зі списку?", 
        "Підтвердження", 
        "YesNo", 
        "Question"
    )
    if ($result -eq "Yes") {
        $config.project_files = @()
        Update-FileList
        Save-Config $config
    }
})
$btnPanel.Controls.Add($btnClearAll)

$tooltip.SetToolTip($btnAddFiles, "Додати нові .sai2 файли до списку")
$tooltip.SetToolTip($btnRemoveFile, "Видалити вибраний файл зі списку")
$tooltip.SetToolTip($btnOpenFolder, "Відкрити папку з вибраним файлом")
$tooltip.SetToolTip($btnClearAll, "Очистити весь список файлів")

$yPos += 220

# ===== SETTINGS SECTION =====
$groupSettings = New-Object System.Windows.Forms.GroupBox
$groupSettings.Text = "  ⚙ Налаштування  "
$groupSettings.Location = New-Object System.Drawing.Point(20, $yPos)
$groupSettings.Size = New-Object System.Drawing.Size(880, 85)
$groupSettings.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$groupSettings.ForeColor = [System.Drawing.Color]::FromArgb(55, 71, 133)
$groupSettings.BackColor = [System.Drawing.Color]::White
$mainPanel.Controls.Add($groupSettings)

# Autosave
$labelAutosave = New-Object System.Windows.Forms.Label
$labelAutosave.Text = "💾 Автозбереження кожні:"
$labelAutosave.Location = New-Object System.Drawing.Point(15, 28)
$labelAutosave.Size = New-Object System.Drawing.Size(200, 22)
$labelAutosave.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$labelAutosave.ForeColor = [System.Drawing.Color]::FromArgb(44, 62, 80)
$groupSettings.Controls.Add($labelAutosave)

$numAutosave = New-Object System.Windows.Forms.NumericUpDown
$numAutosave.Location = New-Object System.Drawing.Point(215, 26)
$numAutosave.Size = New-Object System.Drawing.Size(70, 24)
$numAutosave.Minimum = 1
$numAutosave.Maximum = 999
$numAutosave.Value = $config.autosave_value
$numAutosave.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$numAutosave.BorderStyle = "FixedSingle"
$groupSettings.Controls.Add($numAutosave)

$comboAutosaveUnit = New-Object System.Windows.Forms.ComboBox
$comboAutosaveUnit.Location = New-Object System.Drawing.Point(295, 26)
$comboAutosaveUnit.Size = New-Object System.Drawing.Size(70, 24)
$comboAutosaveUnit.DropDownStyle = "DropDownList"
$comboAutosaveUnit.Items.AddRange(@("сек", "хв", "год"))
$comboAutosaveUnit.SelectedItem = $config.autosave_unit
$comboAutosaveUnit.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$comboAutosaveUnit.FlatStyle = "Flat"
$groupSettings.Controls.Add($comboAutosaveUnit)

# Backup check
$labelBackup = New-Object System.Windows.Forms.Label
$labelBackup.Text = "📦 Перевірка змін кожні:"
$labelBackup.Location = New-Object System.Drawing.Point(400, 28)
$labelBackup.Size = New-Object System.Drawing.Size(200, 22)
$labelBackup.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$labelBackup.ForeColor = [System.Drawing.Color]::FromArgb(44, 62, 80)
$groupSettings.Controls.Add($labelBackup)

$numBackup = New-Object System.Windows.Forms.NumericUpDown
$numBackup.Location = New-Object System.Drawing.Point(600, 26)
$numBackup.Size = New-Object System.Drawing.Size(70, 24)
$numBackup.Minimum = 1
$numBackup.Maximum = 999
$numBackup.Value = $config.backup_check_value
$numBackup.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$numBackup.BorderStyle = "FixedSingle"
$groupSettings.Controls.Add($numBackup)

$comboBackupUnit = New-Object System.Windows.Forms.ComboBox
$comboBackupUnit.Location = New-Object System.Drawing.Point(680, 26)
$comboBackupUnit.Size = New-Object System.Drawing.Size(70, 24)
$comboBackupUnit.DropDownStyle = "DropDownList"
$comboBackupUnit.Items.AddRange(@("сек", "хв", "год"))
$comboBackupUnit.SelectedItem = $config.backup_check_unit
$comboBackupUnit.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$comboBackupUnit.FlatStyle = "Flat"
$groupSettings.Controls.Add($comboBackupUnit)

# Auto-open checkbox
$checkAutoOpen = New-Object System.Windows.Forms.CheckBox
$checkAutoOpen.Text = "🚀 Автоматично відкривати останній файл"
$checkAutoOpen.Location = New-Object System.Drawing.Point(15, 56)
$checkAutoOpen.Size = New-Object System.Drawing.Size(350, 22)
$checkAutoOpen.Checked = $config.auto_open_last
$checkAutoOpen.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$checkAutoOpen.ForeColor = [System.Drawing.Color]::FromArgb(44, 62, 80)
$groupSettings.Controls.Add($checkAutoOpen)

$tooltip.SetToolTip($numAutosave, "Інтервал автоматичного збереження")
$tooltip.SetToolTip($numBackup, "Частота перевірки файлів на зміни")
$tooltip.SetToolTip($checkAutoOpen, "Відкривати останній файл при запуску")

$yPos += 95

# ===== LOG SECTION =====
$labelLog = New-Object System.Windows.Forms.Label
$labelLog.Text = "📋 Журнал подій"
$labelLog.Location = New-Object System.Drawing.Point(20, $yPos)
$labelLog.Size = New-Object System.Drawing.Size(200, 22)
$labelLog.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$labelLog.ForeColor = [System.Drawing.Color]::FromArgb(55, 71, 133)
$mainPanel.Controls.Add($labelLog)

$yPos += 26

$textLog = New-Object System.Windows.Forms.RichTextBox
$textLog.Location = New-Object System.Drawing.Point(20, $yPos)
$textLog.Size = New-Object System.Drawing.Size(880, 110)
$textLog.Font = New-Object System.Drawing.Font("Consolas", 8.5)
$textLog.ReadOnly = $true
$textLog.BackColor = [System.Drawing.Color]::FromArgb(32, 32, 32)
$textLog.ForeColor = [System.Drawing.Color]::FromArgb(220, 220, 220)
$textLog.BorderStyle = "FixedSingle"
$mainPanel.Controls.Add($textLog)

function Add-Log {
    param($message)
    $timestamp = Get-Date -Format "HH:mm:ss"
    
    # Додаємо колір залежно від типу повідомлення
    $color = [System.Drawing.Color]::FromArgb(220, 220, 220) # Default
    
    if ($message -match "^✅") {
        $color = [System.Drawing.Color]::FromArgb(82, 190, 128) # Green
    }
    elseif ($message -match "^⚠|^❌") {
        $color = [System.Drawing.Color]::FromArgb(255, 107, 107) # Red
    }
    elseif ($message -match "^💾|^📦|^🎨") {
        $color = [System.Drawing.Color]::FromArgb(108, 156, 255) # Blue
    }
    elseif ($message -match "^⚡|^🚀") {
        $color = [System.Drawing.Color]::FromArgb(255, 184, 76) # Orange
    }
    elseif ($message -match "^📊|^━━━") {
        $color = [System.Drawing.Color]::FromArgb(189, 147, 249) # Purple
    }
    elseif ($message -match "^💡") {
        $color = [System.Drawing.Color]::FromArgb(255, 215, 0) # Gold
    }
    
    $textLog.SelectionStart = $textLog.TextLength
    $textLog.SelectionLength = 0
    $textLog.SelectionColor = [System.Drawing.Color]::FromArgb(120, 120, 120)
    $textLog.AppendText("[$timestamp] ")
    
    $textLog.SelectionStart = $textLog.TextLength
    $textLog.SelectionLength = 0
    $textLog.SelectionColor = $color
    $textLog.AppendText("$message`r`n")
    
    $textLog.SelectionColor = $textLog.ForeColor
    $textLog.ScrollToCaret()
}

$yPos += 120

# ===== STATUS =====
$labelStatus = New-Object System.Windows.Forms.Label
$labelStatus.Text = "⏸ Статус: Очікування"
$labelStatus.Location = New-Object System.Drawing.Point(20, $yPos)
$labelStatus.Size = New-Object System.Drawing.Size(880, 26)
$labelStatus.Font = New-Object System.Drawing.Font("Segoe UI", 11, [System.Drawing.FontStyle]::Bold)
$labelStatus.ForeColor = [System.Drawing.Color]::FromArgb(149, 165, 166)
$labelStatus.TextAlign = "MiddleCenter"
$labelStatus.BackColor = [System.Drawing.Color]::FromArgb(236, 240, 241)
$mainPanel.Controls.Add($labelStatus)

$yPos += 35

# ===== CONTROL BUTTONS =====
$script:lastAutoSave = Get-Date
$script:saveCounts = 0
$script:backupCounts = @{}

$btnStart = New-Object System.Windows.Forms.Button
$btnStart.Text = "▶ ЗАПУСТИТИ"
$btnStart.Location = New-Object System.Drawing.Point(20, $yPos)
$btnStart.Size = New-Object System.Drawing.Size(425, 48)
$btnStart.BackColor = [System.Drawing.Color]::FromArgb(46, 204, 113)
$btnStart.ForeColor = [System.Drawing.Color]::White
$btnStart.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$btnStart.FlatStyle = "Flat"
$btnStart.FlatAppearance.BorderSize = 0
$btnStart.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnStart.Add_MouseEnter({
    if ($btnStart.Enabled) {
        $btnStart.BackColor = [System.Drawing.Color]::FromArgb(56, 224, 133)
    }
})
$btnStart.Add_MouseLeave({
    if ($btnStart.Enabled) {
        $btnStart.BackColor = [System.Drawing.Color]::FromArgb(46, 204, 113)
    }
})
$btnStart.Add_Click({
    $config.sai2_path = $textSai2Path.Text
    $config.autosave_value = $numAutosave.Value
    $config.autosave_unit = $comboAutosaveUnit.SelectedItem
    $config.backup_check_value = $numBackup.Value
    $config.backup_check_unit = $comboBackupUnit.SelectedItem
    $config.auto_open_last = $checkAutoOpen.Checked
    Save-Config $config
    
    if (!(Test-Path $config.sai2_path)) {
        [System.Windows.Forms.MessageBox]::Show(
            "❌ Файл SAI2 не знайдено!`nПеревірте шлях: $($config.sai2_path)", 
            "Помилка", 
            "OK", 
            "Error"
        )
        return
    }
    
    if ($config.project_files.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            "❌ Додайте файли проектів!", 
            "Помилка", 
            "OK", 
            "Error"
        )
        return
    }
    
    $fileToOpen = $null
    if ($config.auto_open_last -and $config.last_opened_file -and (Test-Path $config.last_opened_file)) {
        $fileToOpen = $config.last_opened_file
    } elseif ($listFiles.SelectedItems.Count -gt 0) {
        $fileToOpen = $listFiles.SelectedItems[0].Tag
    } elseif ($config.project_files.Count -gt 0) {
        $fileToOpen = $config.project_files[0]
    }
    
    if ($fileToOpen -and (Test-Path $fileToOpen)) {
        Start-Process $config.sai2_path -ArgumentList "`"$fileToOpen`""
        $config.last_opened_file = $fileToOpen
        Add-Log "🎨 Відкрито: $(Split-Path $fileToOpen -Leaf)"
    } else {
        Start-Process $config.sai2_path
        Add-Log "🎨 SAI2 запущено"
    }
    
    Save-Config $config
    Start-Sleep -Seconds 2
    
    $global:monitoringActive = $true
    $btnStart.Enabled = $false
    $btnStop.Enabled = $true
    $labelStatus.Text = "✅ Статус: АКТИВНИЙ - моніторинг працює"
    $labelStatus.ForeColor = [System.Drawing.Color]::FromArgb(39, 174, 96)
    $labelStatus.BackColor = [System.Drawing.Color]::FromArgb(212, 239, 223)
    
    $autosaveSec = Convert-ToSeconds $config.autosave_value $config.autosave_unit
    $backupSec = Convert-ToSeconds $config.backup_check_value $config.backup_check_unit
    
    Add-Log "⚡ Моніторинг активовано!"
    Add-Log "📁 Файлів у списку: $($config.project_files.Count)"
    Add-Log "💾 Автозбереження: кожні $($config.autosave_value) $($config.autosave_unit)"
    Add-Log "📦 Перевірка змін: кожні $($config.backup_check_value) $($config.backup_check_unit)"
    Add-Log "💡 Бекапи зберігаються НАЗАВЖДИ в папці 'bak'"
    Add-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    $script:fileStates = @{}
    Update-FileList
    foreach ($file in $config.project_files) {
        if (Test-Path $file) {
            $fileInfo = Get-Item $file
            $script:fileStates[$file] = "$($fileInfo.LastWriteTime.Ticks)_$($fileInfo.Length)"
        }
    }
    
    $global:monitorTimer = New-Object System.Windows.Forms.Timer
    $global:monitorTimer.Interval = ($backupSec * 1000)
    $global:monitorTimer.Add_Tick({
        if (!$global:monitoringActive) {
            $global:monitorTimer.Stop()
            return
        }
        
        $sai2Running = Get-Process sai2 -ErrorAction SilentlyContinue
        if (!$sai2Running) {
            Add-Log "🛑 SAI2 закрито - автостоп моніторингу"
            $btnStop.PerformClick()
            return
        }
        
        $now = Get-Date
        $autosaveSec = Convert-ToSeconds $config.autosave_value $config.autosave_unit
        $timeSince = ($now - $script:lastAutoSave).TotalSeconds
        
        if ($timeSince -ge $autosaveSec) {
            if (Send-SaveCommand) {
                $script:saveCounts++
                Add-Log "💾 Автозбереження #$script:saveCounts виконано"
                $script:lastAutoSave = $now
            }
        }
        
        $validFiles = @()
        foreach ($filePath in $config.project_files) {
            if (!(Test-Path $filePath)) {
                $fileName = Split-Path $filePath -Leaf
                $desktop = "$env:USERPROFILE\Desktop"
                $found = Get-ChildItem -Path $desktop -Filter $fileName -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
                
                if ($found) {
                    $filePath = $found.FullName
                    Add-Log "📍 Знайдено переміщений файл: $fileName"
                } else {
                    Add-Log "⚠ Файл не знайдено, пропуск: $fileName"
                    continue
                }
            }
            
            $validFiles += $filePath
            
            try {
                $fileInfo = Get-Item $filePath
                $currentHash = "$($fileInfo.LastWriteTime.Ticks)_$($fileInfo.Length)"
                
                if ($script:fileStates.ContainsKey($filePath)) {
                    if ($script:fileStates[$filePath] -ne $currentHash) {
                        $script:fileStates[$filePath] = $currentHash
                        
                        $backupFolder = Join-Path $fileInfo.DirectoryName "bak"
                        if (!(Test-Path $backupFolder)) {
                            New-Item -ItemType Directory -Path $backupFolder -Force | Out-Null
                            Add-Log "📁 Створено папку бекапів: $backupFolder"
                        }
                        
                        $timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
                        $backupName = "$($fileInfo.BaseName)_$timestamp$($fileInfo.Extension)"
                        $backupPath = Join-Path $backupFolder $backupName
                        
                        Start-Sleep -Milliseconds 300
                        Copy-Item -Path $filePath -Destination $backupPath -Force
                        
                        if (!$script:backupCounts.ContainsKey($fileInfo.Name)) {
                            $script:backupCounts[$fileInfo.Name] = 0
                        }
                        $script:backupCounts[$fileInfo.Name]++
                        
                        $size = [math]::Round($fileInfo.Length / 1KB, 2)
                        Add-Log "✅ БЕКАП #$($script:backupCounts[$fileInfo.Name]): $($fileInfo.Name) ($size KB)"
                        
                        $logFile = Join-Path $backupFolder "backup_log.txt"
                        $logEntry = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $backupName ($size KB)"
                        Add-Content -Path $logFile -Value $logEntry -Encoding UTF8
                    }
                } else {
                    $script:fileStates[$filePath] = $currentHash
                }
            } catch {
                Add-Log "⚠ Помилка обробки файлу: $_"
            }
        }
        
        if ($validFiles.Count -ne $config.project_files.Count) {
            $config.project_files = $validFiles
        }
    })
    
    $global:monitorTimer.Start()
})
$mainPanel.Controls.Add($btnStart)

$btnStop = New-Object System.Windows.Forms.Button
$btnStop.Text = "⏹ ЗУПИНИТИ"
$btnStop.Location = New-Object System.Drawing.Point(475, $yPos)
$btnStop.Size = New-Object System.Drawing.Size(425, 48)
$btnStop.BackColor = [System.Drawing.Color]::FromArgb(231, 76, 60)
$btnStop.ForeColor = [System.Drawing.Color]::White
$btnStop.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$btnStop.FlatStyle = "Flat"
$btnStop.FlatAppearance.BorderSize = 0
$btnStop.Enabled = $false
$btnStop.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnStop.Add_MouseEnter({
    if ($btnStop.Enabled) {
        $btnStop.BackColor = [System.Drawing.Color]::FromArgb(251, 96, 80)
    }
})
$btnStop.Add_MouseLeave({
    if ($btnStop.Enabled) {
        $btnStop.BackColor = [System.Drawing.Color]::FromArgb(231, 76, 60)
    }
})
$btnStop.Add_Click({
    $global:monitoringActive = $false
    if ($global:monitorTimer) {
        $global:monitorTimer.Stop()
        $global:monitorTimer.Dispose()
    }
    $btnStart.Enabled = $true
    $btnStop.Enabled = $false
    $labelStatus.Text = "⏸ Статус: Зупинено"
    $labelStatus.ForeColor = [System.Drawing.Color]::FromArgb(243, 156, 18)
    $labelStatus.BackColor = [System.Drawing.Color]::FromArgb(254, 242, 207)
    
    Add-Log "⏸ Моніторинг зупинено"
    Add-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    Add-Log "📊 СТАТИСТИКА СЕСІЇ:"
    Add-Log "   💾 Автозбережень виконано: $script:saveCounts"
    
    if ($script:backupCounts.Count -gt 0) {
        Add-Log "   📦 Бекапів створено:"
        $totalBackups = 0
        foreach ($name in $script:backupCounts.Keys) {
            Add-Log "      • $name - $($script:backupCounts[$name]) шт"
            $totalBackups += $script:backupCounts[$name]
        }
        Add-Log "   📊 ВСЬОГО БЕКАПІВ: $totalBackups"
    } else {
        Add-Log "   📦 Бекапів не створено (файли не змінювались)"
    }
    Add-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
})
$mainPanel.Controls.Add($btnStop)

Update-FileList

Add-Log "🎨 SAI2 Manager Pro v3.0 - Adaptive готовий!"
Add-Log "💡 Налаштуйте параметри та натисніть 'Запустити'"
Add-Log "⚡ Покращений інтерфейс з сучасним дизайном"
Add-Log "📱 Адаптивний: змінюйте розмір вікна як потрібно!"
Add-Log "🖱 Прокрутка: використовуйте колесо миші для навігації"
Add-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Обробник зміни розміру форми для адаптивності
$form.Add_Resize({
    $newWidth = $form.ClientSize.Width - 20
    if ($newWidth -lt 680) { $newWidth = 680 }
    
    $mainPanel.Width = $newWidth
    
    # Оновлюємо ширину елементів
    $panelHeader.Width = $newWidth
    $groupSai2.Width = $newWidth
    $groupFiles.Width = $newWidth
    $groupSettings.Width = $newWidth
    $textLog.Width = $newWidth
    $labelStatus.Width = $newWidth
    
    # Оновлюємо ширину списку файлів
    $listFiles.Width = $newWidth - 45
    
    # Оновлюємо ширину текстбоксу SAI2
    $textSai2Path.Width = $newWidth - 180
    $btnBrowseSai2.Location = New-Object System.Drawing.Point(($newWidth - 145), 24)
    
    # Оновлюємо ширину кнопок Start/Stop
    $buttonWidth = [Math]::Floor(($newWidth - 30) / 2)
    $btnStart.Width = $buttonWidth
    $btnStop.Width = $buttonWidth
    $btnStop.Location = New-Object System.Drawing.Point((25 + $buttonWidth), $btnStop.Location.Y)
})

[void]$form.ShowDialog()