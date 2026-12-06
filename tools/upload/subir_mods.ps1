# subir_mods.ps1 - Sube a Steam Workshop las actualizaciones de nuestros mods de Project Zomboid con SteamCMD.
# Uso: doble clic en subir_mods.bat (o: subir_mods.bat -Todos / subir_mods.bat -Mods BookBinders,RealCoolers)
# Solo actualiza mods que ya tienen pagina en Steam (id= en su workshop.txt). Los mods nuevos se crean
# la primera vez desde el juego, para que tengan su ID.
param(
    [switch]$Todos,
    [string[]]$Mods,
    [string]$Nota
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$Zomboid   = Join-Path $env:USERPROFILE 'Zomboid'
$Workshop  = Join-Path $Zomboid 'Workshop'
$SteamCmdDir = Join-Path $env:USERPROFILE 'steamcmd'
$SteamCmd  = Join-Path $SteamCmdDir 'steamcmd.exe'
$UserFile  = Join-Path $Zomboid 'subir_mods_usuario.txt'
$AppId     = '108600'

# Carpetas de mods retirados que no se deben subir
$Retirados = @('CookAndSortRange','DebugMenuMPRoleFix','DebugMenuRemoveBrushFix','FastForwardNetFix',
               'HasBeenReadSharedMarks','ServerTranslationsFix','ModTemplate','CoolerBackpackMPFix')

# Copia de Steam de cada mod (lo que hay subido ahora), para ver que ha cambiado
$SteamPath = $null
try { $SteamPath = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -Name SteamPath).SteamPath } catch {}
if (-not $SteamPath) { $SteamPath = 'C:\Program Files (x86)\Steam' }
$SteamContent = Join-Path ($SteamPath -replace '/', '\') "steamapps\workshop\content\$AppId"

function Read-WorkshopTxt($file) {
    $info = @{ id = $null; title = $null; desc = New-Object System.Collections.Generic.List[string] }
    foreach ($line in [IO.File]::ReadAllLines($file, [Text.Encoding]::UTF8)) {
        if ($line -match '^id=(\d+)\s*$') { $info.id = $Matches[1] }
        elseif ($line -match '^title=(.*)$') { $info.title = $Matches[1] }
        elseif ($line -match '^description=(.*)$') { $info.desc.Add($Matches[1]) }
    }
    $info.description = ($info.desc -join "`n")
    return $info
}

function Get-TreeHashes($dir) {
    $h = @{}
    if (-not (Test-Path $dir)) { return $h }
    $base = (Resolve-Path $dir).Path.TrimEnd('\') + '\'
    Get-ChildItem -Path $dir -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($base.Length).ToLowerInvariant()
        $h[$rel] = (Get-FileHash -Algorithm SHA256 -LiteralPath $_.FullName).Hash
    }
    return $h
}

function Test-Changed($contents, $id) {
    $steamCopy = Join-Path $SteamContent $id
    if (-not (Test-Path $steamCopy)) { return 'sin copia de Steam' }
    $a = Get-TreeHashes $contents
    $b = Get-TreeHashes $steamCopy
    if ($a.Count -ne $b.Count) { return 'cambiado' }
    foreach ($k in $a.Keys) { if (-not $b.ContainsKey($k) -or $b[$k] -ne $a[$k]) { return 'cambiado' } }
    return 'igual'
}

function Esc($s) { return ($s -replace '\\', '\\' -replace '"', '\"') }

# --- Lista de mods ---
Write-Host "Comprobando mods en $Workshop ..." -ForegroundColor Cyan
$lista = @()
foreach ($d in Get-ChildItem -Path $Workshop -Directory | Sort-Object Name) {
    if ($Retirados -contains $d.Name) { continue }
    $wt = Join-Path $d.FullName 'workshop.txt'
    $contents = Join-Path $d.FullName 'Contents'
    if (-not (Test-Path $wt) -or -not (Test-Path (Join-Path $contents 'mods'))) { continue }
    $info = Read-WorkshopTxt $wt
    if (-not $info.id) { continue }
    $estado = Test-Changed $contents $info.id
    $lista += [pscustomobject]@{ Carpeta = $d.Name; Id = $info.id; Titulo = $info.title;
        Descripcion = $info.description; Contents = $contents; Preview = (Join-Path $d.FullName 'preview.png'); Estado = $estado }
}
if ($lista.Count -eq 0) { Write-Host 'No hay mods con ID de Steam.' -ForegroundColor Yellow; exit 1 }

Write-Host ''
for ($i = 0; $i -lt $lista.Count; $i++) {
    $m = $lista[$i]
    $color = if ($m.Estado -eq 'igual') { 'DarkGray' } else { 'Yellow' }
    Write-Host ("{0,3}. {1,-32} {2,-12} [{3}]" -f ($i + 1), $m.Carpeta, $m.Id, $m.Estado) -ForegroundColor $color
}
Write-Host ''

# --- Elegir que subir ---
$cambiados = @($lista | Where-Object { $_.Estado -ne 'igual' })
if ($Mods) {
    $nombres = $Mods | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }
    $elegidos = @($lista | Where-Object { $nombres -contains $_.Carpeta })
} elseif ($Todos) {
    $elegidos = $cambiados
} else {
    Write-Host 'Pulsa Enter para subir todos los que han cambiado,'
    Write-Host 'o escribe los numeros separados por comas (ej: 3,7), o Q para salir.'
    $r = Read-Host 'Que subo'
    if ($r -match '^\s*[qQ]\s*$') { exit 0 }
    if ([string]::IsNullOrWhiteSpace($r)) { $elegidos = $cambiados }
    else {
        $elegidos = @()
        foreach ($n in ($r -split ',')) {
            $k = 0
            if ([int]::TryParse($n.Trim(), [ref]$k) -and $k -ge 1 -and $k -le $lista.Count) { $elegidos += $lista[$k - 1] }
        }
    }
}
if ($elegidos.Count -eq 0) { Write-Host 'Nada que subir.' -ForegroundColor Green; exit 0 }

Write-Host ''
Write-Host 'Se van a subir:' -ForegroundColor Cyan
$elegidos | ForEach-Object { Write-Host "  - $($_.Carpeta) ($($_.Id))" }
if (-not $Nota) {
    $Nota = Read-Host 'Nota del cambio para Steam (Enter = "Update")'
    if ([string]::IsNullOrWhiteSpace($Nota)) { $Nota = 'Update' }
}

# --- SteamCMD ---
if (-not (Test-Path $SteamCmd)) {
    Write-Host "Instalando SteamCMD en $SteamCmdDir ..." -ForegroundColor Cyan
    New-Item -ItemType Directory -Force -Path $SteamCmdDir | Out-Null
    $zip = Join-Path $SteamCmdDir 'steamcmd.zip'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri 'https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip' -OutFile $zip -UseBasicParsing
    Expand-Archive -Path $zip -DestinationPath $SteamCmdDir -Force
    Remove-Item $zip
}

if (Test-Path $UserFile) { $usuario = ([IO.File]::ReadAllText($UserFile)).Trim([char]0xFEFF, ' ', "`r", "`n") }
if (-not $usuario) {
    $usuario = Read-Host 'Tu usuario de Steam (el de iniciar sesion, no el apodo)'
    [IO.File]::WriteAllText($UserFile, $usuario, (New-Object System.Text.UTF8Encoding($false)))
}

# --- Ficheros .vdf de cada mod ---
$tmp = Join-Path $env:TEMP 'subir_mods'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false)
$cmdArgs = @('+login', $usuario)
foreach ($m in $elegidos) {
    $vdf = @"
"workshopitem"
{
	"appid" "$AppId"
	"publishedfileid" "$($m.Id)"
	"contentfolder" "$(Esc $m.Contents)"
$(if (Test-Path $m.Preview) { "`t`"previewfile`" `"$(Esc $m.Preview)`"" })
	"title" "$(Esc $m.Titulo)"
	"description" "$(Esc $m.Descripcion)"
	"changenote" "$(Esc $Nota)"
}
"@
    $f = Join-Path $tmp "$($m.Carpeta).vdf"
    [IO.File]::WriteAllText($f, $vdf, $utf8)
    $cmdArgs += @('+workshop_build_item', $f)
}
$cmdArgs += '+quit'

Write-Host ''
Write-Host 'Abriendo SteamCMD. La primera vez te pedira la contrasena y el codigo de Steam Guard;' -ForegroundColor Cyan
Write-Host 'despues la sesion queda guardada.' -ForegroundColor Cyan
Write-Host ''
& $SteamCmd @cmdArgs
$code = $LASTEXITCODE
Write-Host ''
if ($code -eq 0) {
    Write-Host 'Terminado. Revisa arriba que cada mod diga "Success". Steam descargara la version nueva en unos minutos;' -ForegroundColor Green
    Write-Host 'reinicia el servidor para que la cargue.' -ForegroundColor Green
} else {
    Write-Host "SteamCMD termino con codigo $code. Mira los mensajes de arriba." -ForegroundColor Red
    Write-Host "Si el usuario era incorrecto, borra $UserFile y vuelve a lanzarlo." -ForegroundColor Red
}
Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
