param([string]$ZipPath)
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
Set-Location $root
Add-Type -AssemblyName System.IO.Compression.FileSystem
if (-not $ZipPath) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = 'Selecione Forest-Godot4-main.zip'
    $dialog.Filter = 'Projeto ZIP (*.zip)|*.zip'
    if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { exit 1 }
    $ZipPath = $dialog.FileName
}
if (-not (Test-Path -LiteralPath $ZipPath)) { throw 'ZIP nao encontrado.' }
$archive = [IO.Compression.ZipFile]::OpenRead([IO.Path]::GetFullPath($ZipPath))
$utf8 = New-Object System.Text.UTF8Encoding($false)
$staging = Join-Path ([IO.Path]::GetTempPath()) ('MythoriaForest-' + [Guid]::NewGuid())
try {
    $sceneEntry = @($archive.Entries | Where-Object {
        $_.FullName -match '^(?:[^/]+/)?world\.tscn$'
    })
    if ($sceneEntry.Count -ne 1) { throw 'Este ZIP nao e o projeto Forest-Godot4 esperado.' }
    $prefix = $sceneEntry[0].FullName -replace 'world\.tscn$',''
    function Read-EntryText($entry) {
        $reader = New-Object IO.StreamReader($entry.Open())
        try { return $reader.ReadToEnd() } finally { $reader.Dispose() }
    }
    $source = Read-EntryText $sceneEntry[0]
    if ($source -notmatch 'type="Terrain3D"' -or -not $archive.GetEntry($prefix+'terrain_Data/terrain3d_00_00.res')) {
        throw 'Arquivo de terreno ausente.'
    }
    Write-Host 'Preparando a floresta (sem personagem, HUD ou camera do projeto externo)...'
    $sections = [regex]::Split($source,'(?m)(?=^\[(?:gd_scene|ext_resource|sub_resource|node|connection|editable)\b)')
    $resources = [ordered]@{}
    $nodes = New-Object 'System.Collections.Generic.List[string]'
    foreach ($section in $sections) {
        if (-not $section.Trim()) { continue }
        $header = ($section -split '\r?\n',2)[0]
        $idMatch = [regex]::Match($header,'\bid="([^"]+)"')
        if ($header.StartsWith('[ext_resource') -or $header.StartsWith('[sub_resource')) {
            $kind = if ($header.StartsWith('[ext')) {'ExtResource'} else {'SubResource'}
            $resources[$kind+':'+$idMatch.Groups[1].Value] = $section
            continue
        }
        if ($header.StartsWith('[node') -and ($header -match 'parent="(?:Sky3D|Player|CanvasLayer)(?:/[^"]*)?"' -or ($header -match 'name="(?:Sky3D|Player|CanvasLayer)"' -and $header -match 'parent="\."'))) { continue }
        if ($header.StartsWith('[connection') -and $header -match '(?:from|to)="(?:Sky3D|Player|CanvasLayer)(?:/[^"]*)?"') { continue }
        $nodes.Add($section)
    }
    $used = New-Object 'System.Collections.Generic.HashSet[string]'
    function Mark-References([string]$content) {
        foreach ($m in [regex]::Matches($content,'(ExtResource|SubResource)\("([^"]+)"\)')) {
            $key = $m.Groups[1].Value+':'+$m.Groups[2].Value
            if ($used.Add($key)) {
                if (-not $resources.Contains($key)) { throw "Referencia ausente: $key" }
                Mark-References $resources[$key]
            }
        }
    }
    foreach ($section in $nodes) { Mark-References $section }
    $builder = New-Object Text.StringBuilder
    [void]$builder.Append($nodes[0])
    foreach ($key in $resources.Keys) {
        if ($used.Contains($key)) { [void]$builder.Append($resources[$key]) }
    }
    for ($i=1;$i -lt $nodes.Count;$i++) { [void]$builder.Append($nodes[$i]) }
    [IO.Directory]::CreateDirectory($staging) | Out-Null
    [IO.File]::WriteAllText((Join-Path $staging 'forest_world.tscn'),$builder.ToString(),$utf8)
    foreach ($item in $archive.Entries) {
        if (-not $item.FullName.StartsWith($prefix)) { continue }
        $relative = $item.FullName.Substring($prefix.Length)
        if ($relative.EndsWith('/') -or $relative -notmatch '^(addons/terrain_3d/|env models/|terrain mat/|terrain_Data/|\$lib/)' -or $relative.StartsWith('terrain mat/scenes/')) { continue }
        $target = [IO.Path]::GetFullPath((Join-Path $staging $relative))
        if (-not $target.StartsWith($staging+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) { throw 'Caminho inseguro no ZIP.' }
        [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target)) | Out-Null
        [IO.Compression.ZipFileExtensions]::ExtractToFile($item,$target,$true)
    }
    # The OBJ files include stale paths from the author's machine. The rock
    # scenes already use their own textured material overrides.
    foreach ($mtl in Get-ChildItem -LiteralPath (Join-Path $staging 'env models/rocks') -Recurse -Filter '*.mtl') {
        $content = [IO.File]::ReadAllText($mtl.FullName)
        $content = [regex]::Replace($content,'(?m)^map_.*[A-Za-z]:/.*$',{
            param($match)
            $line = $match.Value
            if ($line -match 'Rocks007') { return 'map_Kd ../../../terrain mat/ground text/rock text/Rocks007_1K-JPG_Color.jpg' }
            $variant = if ($line -match 'rock 2/textures/COLOR') {'2'} else {'3'}
            if ($line -match '^map_Kd') { return "map_Kd ../texture/rock $variant base.jpg" }
            if ($line -match '^map_Ns') { return "map_Ns ../texture/rock $variant roughness.jpg" }
            return "map_Bump ../texture/rock $variant normal.jpg"
        })
        if ($mtl.DirectoryName -eq (Join-Path $staging 'env models/rocks')) { $content = $content.Replace('../../../terrain mat/','../../terrain mat/').Replace('../texture/','texture/') }
        [IO.File]::WriteAllText($mtl.FullName,$content,$utf8)
    }
    $creditEntry = $archive.GetEntry($prefix+'!Credits-README!.txt')
    if ($creditEntry) { [IO.Compression.ZipFileExtensions]::ExtractToFile($creditEntry,(Join-Path $staging 'forest_credits.txt'),$true) }
    if (-not (Test-Path (Join-Path $staging 'addons/terrain_3d/bin/libterrain.windows.debug.x86_64.dll'))) { throw 'O complemento Windows do Terrain3D esta ausente.' }
    # This local-only data is intentionally not committed to the public repo.
    foreach ($item in Get-ChildItem -LiteralPath $staging) {
        Copy-Item -LiteralPath $item.FullName -Destination $root -Recurse -Force
    }
    [IO.File]::WriteAllText((Join-Path $root 'forest_local.txt'),'Forest-Godot4 local',$utf8)
    Write-Host 'Floresta instalada. Importando arquivos do Godot...'
    $godot = 'D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe'
    if (-not (Test-Path -LiteralPath $godot)) {
        $cmd = Get-Command godot -ErrorAction SilentlyContinue
        if ($cmd) { $godot = $cmd.Source }
    }
    if (Test-Path -LiteralPath $godot) {
        $proc = Start-Process -FilePath $godot -ArgumentList '--headless','--editor','--import','--path',('"' + $root + '"') -Wait -PassThru
        if ($proc.ExitCode -ne 0) { Write-Warning 'Importacao nao concluiu. Abra o editor Godot e aguarde a importacao.' }
    } else { Write-Host 'Abra project.godot no editor Godot e aguarde a importacao.' }
    Write-Host 'Pronto! Feche o editor e abra Jogar.cmd. Para mapa original, use Jogar_Mapa_Original.cmd.'
} finally {
    $archive.Dispose()
    if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force }
}
