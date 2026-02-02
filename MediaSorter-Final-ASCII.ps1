Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ================== VEILIGE DUPLICATENMAP ==================
$Global:TrashFolder = Join-Path $env:USERPROFILE "Desktop\MediaSorter_Duplicates"
New-Item -ItemType Directory -Path $Global:TrashFolder -Force | Out-Null

# ================== FORM ==================
$form = New-Object System.Windows.Forms.Form
$form.Text = "MediaSorter - Duplicaten en Sorteren"
$form.Size = New-Object System.Drawing.Size(820,700)
$form.StartPosition = "CenterScreen"

$tabs = New-Object System.Windows.Forms.TabControl
$tabs.Dock = 'Top'
$tabs.Height = 540

# ================== TAB 1: DUPLICATEN ==================
$tab1 = New-Object System.Windows.Forms.TabPage
$tab1.Text = "Duplicaten opschonen"

$btnAddFolder = New-Object System.Windows.Forms.Button
$btnAddFolder.Text = "Map toevoegen"
$btnAddFolder.Location = '10,10'
$btnAddFolder.Size = '160,28'

$lbFolders = New-Object System.Windows.Forms.ListBox
$lbFolders.Location = '10,45'
$lbFolders.Size = '780,120'

$btnScan = New-Object System.Windows.Forms.Button
$btnScan.Text = "Zoek duplicaten"
$btnScan.Location = '10,175'
$btnScan.Size = '160,28'

$dgDupes = New-Object System.Windows.Forms.DataGridView
$dgDupes.Location = '10,210'
$dgDupes.Size = '780,250'
$dgDupes.ReadOnly = $true
$dgDupes.AllowUserToAddRows = $false
$dgDupes.AutoSizeColumnsMode = 'Fill'

$btnMoveDupes = New-Object System.Windows.Forms.Button
$btnMoveDupes.Text = "Verplaats duplicaten (houd 1)"
$btnMoveDupes.Location = '10,470'
$btnMoveDupes.Size = '350,30'

$tab1.Controls.AddRange(@(
    $btnAddFolder,$lbFolders,$btnScan,$dgDupes,$btnMoveDupes
))

# ================== TAB 2: SORTEREN ==================
$tab2 = New-Object System.Windows.Forms.TabPage
$tab2.Text = "Sorteren en Kopieren"

$lblSrc = New-Object System.Windows.Forms.Label
$lblSrc.Text = "Bronmap:"
$lblSrc.Location = '10,10'

$tbSrc = New-Object System.Windows.Forms.TextBox
$tbSrc.Location = '100,10'
$tbSrc.Size = '520,25'
$tbSrc.ReadOnly = $true

$btnSrc = New-Object System.Windows.Forms.Button
$btnSrc.Text = "Bladeren"
$btnSrc.Location = '630,10'
$btnSrc.Size = '160,25'

$cbSub = New-Object System.Windows.Forms.CheckBox
$cbSub.Text = "Submappen meenemen"
$cbSub.Location = '10,45'

$lblDst = New-Object System.Windows.Forms.Label
$lblDst.Text = "Doelmap:"
$lblDst.Location = '10,80'

$tbDst = New-Object System.Windows.Forms.TextBox
$tbDst.Location = '100,80'
$tbDst.Size = '520,25'
$tbDst.ReadOnly = $true

$btnDst = New-Object System.Windows.Forms.Button
$btnDst.Text = "Bladeren"
$btnDst.Location = '630,80'
$btnDst.Size = '160,25'

$dgPrev = New-Object System.Windows.Forms.DataGridView
$dgPrev.Location = '10,120'
$dgPrev.Size = '780,300'
$dgPrev.ReadOnly = $true
$dgPrev.AllowUserToAddRows = $false
$dgPrev.AutoSizeColumnsMode = 'Fill'

$btnCopy = New-Object System.Windows.Forms.Button
$btnCopy.Text = "Kopieer en hernoem op datum"
$btnCopy.Location = '10,430'
$btnCopy.Size = '350,30'

$tab2.Controls.AddRange(@(
    $lblSrc,$tbSrc,$btnSrc,
    $cbSub,
    $lblDst,$tbDst,$btnDst,
    $dgPrev,$btnCopy
))

$tabs.Controls.AddRange(@($tab1,$tab2))
$form.Controls.Add($tabs)

# ================== LOG ==================
$log = New-Object System.Windows.Forms.TextBox
$log.Location = '10,560'
$log.Size = '780,100'
$log.Multiline = $true
$log.ReadOnly = $true
$log.ScrollBars = 'Vertical'
$form.Controls.Add($log)

function Log($m){ $log.AppendText("$m`r`n") }

# ================== HELPERS ==================
$ext = "*.jpg","*.jpeg","*.png","*.heic","*.mp4","*.mov","*.avi","*.mkv"

function GetFiles($folders){
    $out = @()
    foreach($f in $folders){
        if(Test-Path $f){
            $out += Get-ChildItem $f -Recurse -File -Include $ext
        }
    }
    $out
}

# ================== EVENTS ==================

$btnAddFolder.Add_Click({
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    if($d.ShowDialog() -eq "OK"){
        if($lbFolders.Items -notcontains $d.SelectedPath){
            $lbFolders.Items.Add($d.SelectedPath)
        }
    }
})

$btnScan.Add_Click({
    $files = GetFiles $lbFolders.Items
    $groups = $files | Group-Object { $_.Name.ToLower() } | Where-Object Count -gt 1

    $data = foreach($g in $groups){
        [PSCustomObject]@{
            Bestandsnaam = $g.Name
            Aantal = $g.Count
            Paden = ($g.Group | ForEach-Object FullName) -join "`n"
        }
    }

    $dgDupes.DataSource = $data
    Log("Duplicaten gevonden: $($data.Count)")
})

# 🔐 VEILIG VERPLAATSEN (GEEN ADMIN NODIG)
$btnMoveDupes.Add_Click({
    if(-not $dgDupes.DataSource){
        Log("Geen duplicaten om te verwerken")
        return
    }

    foreach($row in $dgDupes.DataSource){
        $paths = ($row.Paden -split "`n") | ForEach-Object { $_.Trim() }
        if($paths.Count -lt 2){ continue }

        Log("Behouden: $($paths[0])")

        foreach($p in $paths[1..($paths.Count-1)]){
            if(Test-Path $p){
                try{
                    $dest = Join-Path $Global:TrashFolder (Split-Path $p -Leaf)
                    $i = 1
                    while(Test-Path $dest){
                        $dest = Join-Path $Global:TrashFolder ("$i-" + (Split-Path $p -Leaf))
                        $i++
                    }
                    Move-Item -LiteralPath $p -Destination $dest -Force
                    Log("Verplaatst: $p")
                } catch {
                    Log("FOUT bij verplaatsen: $p")
                }
            }
        }
    }

    [System.Windows.Forms.MessageBox]::Show(
        "Duplicaten zijn veilig verplaatst naar:`n$Global:TrashFolder",
        "Klaar"
    )
})

# ================== SORTEREN ==================
$btnSrc.Add_Click({
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    if($d.ShowDialog() -eq "OK"){ $tbSrc.Text = $d.SelectedPath }
})

$btnDst.Add_Click({
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.ShowNewFolderButton = $true
    if($d.ShowDialog() -eq "OK"){ $tbDst.Text = $d.SelectedPath }
})

$btnCopy.Add_Click({
    if(!(Test-Path $tbSrc.Text) -or !(Test-Path $tbDst.Text)){
        Log("Bron of doelmap ontbreekt")
        return
    }

    $files = Get-ChildItem $tbSrc.Text -Recurse:$cbSub.Checked -File -Include $ext |
             Sort-Object CreationTime

    $prev = @()
    for($i=0;$i -lt $files.Count;$i++){
        $name = "{0:D4}_{1:yyyy-MM-dd_HH-mm-ss}{2}" -f ($i+1),$files[$i].CreationTime,$files[$i].Extension
        $prev += [PSCustomObject]@{ Oud=$files[$i].Name; Nieuw=$name }
    }

    $dgPrev.DataSource = $prev

    if([System.Windows.Forms.MessageBox]::Show("Bestanden kopieren?","Bevestigen","YesNo") -eq "Yes"){
        for($i=0;$i -lt $files.Count;$i++){
            Copy-Item $files[$i].FullName (Join-Path $tbDst.Text $prev[$i].Nieuw) -Force
        }
        Log("Kopieren en hernoemen voltooid")
    }
})

$form.ShowDialog()
