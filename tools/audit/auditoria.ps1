# Crea C:\Users\FiuRy\Zomboid\auditoria.zip con los textos (lua, json, txt, mod.info) del juego base
# y de los mods del servidor, para revisar traducciones e iconos. Solo lee; no cambia nada.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$zom  = "$env:USERPROFILE\Zomboid"
$game = 'C:\Program Files (x86)\Steam\steamapps\common\ProjectZomboid'
$ws   = 'C:\Program Files (x86)\Steam\steamapps\workshop\content\108600'
$out  = "$zom\auditoria.zip"
$ini  = Get-Content "$zom\Server\servertest.ini" -Encoding UTF8
$ids  = (($ini | Where-Object { $_ -like 'WorkshopItems=*' }) -replace '^WorkshopItems=','').Split(';') | Where-Object { $_ -ne '' }
if (Test-Path $out) { Remove-Item $out }
$zip = [System.IO.Compression.ZipFile]::Open($out, 'Create')
$ext = @('.lua','.json','.txt','.info')
function Add($file, $name) {
  [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file, $name, 'Optimal')
}
$tex = New-Object System.Collections.Generic.List[string]
$info = New-Object System.Collections.Generic.List[string]
# juego base
foreach ($sub in 'media\lua','media\scripts') {
  Get-ChildItem "$game\$sub" -Recurse -File | Where-Object { $ext -contains $_.Extension.ToLower() } | ForEach-Object {
    Add $_.FullName ('game/' + $_.FullName.Substring($game.Length + 1).Replace('\','/'))
  }
}
Get-ChildItem "$game\media\ui","$game\media\textures" -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
  $tex.Add('game/' + $_.FullName.Substring($game.Length + 1).Replace('\','/'))
}
# mods del servidor (copia del cliente)
foreach ($id in $ids) {
  $d = Join-Path $ws $id
  if (-not (Test-Path $d)) { $info.Add("$id`tFALTA`t"); continue }
  Get-ChildItem $d -Recurse -File | ForEach-Object {
    $rel = $_.FullName.Substring($ws.Length + 1).Replace('\','/')
    if ($ext -contains $_.Extension.ToLower()) { Add $_.FullName ('ws/' + $rel) }
    elseif ('.png','.pack' -contains $_.Extension.ToLower()) { $tex.Add('ws/' + $rel) }
    if ($_.Name -eq 'mod.info') {
      $mid = (Get-Content -LiteralPath $_.FullName | Where-Object { $_ -match '^\s*id\s*=' } | Select-Object -First 1) -replace '^\s*id\s*=\s*',''
      $info.Add("$id`t$rel`t$mid")
    }
  }
}
$e = $zip.CreateEntry('textures_list.txt'); $w = New-Object System.IO.StreamWriter($e.Open()); $tex | ForEach-Object { $w.WriteLine($_) }; $w.Close()
$e = $zip.CreateEntry('modinfo.tsv'); $w = New-Object System.IO.StreamWriter($e.Open()); $info | ForEach-Object { $w.WriteLine($_) }; $w.Close()
$zip.Dispose()
Write-Host "Hecho: $out ($([math]::Round((Get-Item $out).Length/1MB,1)) MB)"
