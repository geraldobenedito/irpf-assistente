# PPGD Hash Functions
# Algoritmo: hash[i] = (SHA1(arquivo)[i] << 1) XOR (SHA1("GO!PPGD" ISO-8859-1)[i] >> 1)
# Saída: 40 chars hex uppercase
#
# Uso:
#   . .\ppgd-hash.ps1
#   $hash = Compute-PpgdHash "C:\path\to\file.xml"
#   Save-PpgdHash "C:\path\to\file.xml" "C:\path\to\file.conf"
#   $valid = Test-PpgdHash "C:\path\to\file.xml" "C:\path\to\file.conf"

function Compute-PpgdHash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$XmlPath,
        [string]$PpgdId = "GO!PPGD"
    )
    if (-not (Test-Path $XmlPath)) { throw "Arquivo nao encontrado: $XmlPath" }
    $data = [System.IO.File]::ReadAllBytes($XmlPath)
    $sha1 = [System.Security.Cryptography.SHA1]::Create()
    try {
        $dataDigest = $sha1.ComputeHash($data)
        $ppgdIdBytes = [System.Text.Encoding]::GetEncoding("ISO-8859-1").GetBytes($PpgdId)
        $ppgdIdDigest = $sha1.ComputeHash($ppgdIdBytes)
    } finally {
        $sha1.Dispose()
    }
    $xorBytes = New-Object byte[] 20
    for ($i = 0; $i -lt 20; $i++) {
        # Java: (byte)((dataDigest[i] << 1) XOR (ppgdIdDigest[i] >> 1))
        # Left shift: byte shifts truncate naturally; only lower 8 bits matter
        $dataShl = (($dataDigest[$i] -shl 1) -band 0xFF)
        # Right shift ARITHMETIC (sign-extending) for byte:
        $idVal = $ppgdIdDigest[$i]
        if ($idVal -band 0x80) {
            # MSB set: sign-extend - top bit stays 1
            $idShr = (0x80 -bor (($idVal -shr 1) -band 0x7F)) -band 0xFF
        } else {
            $idShr = ($idVal -shr 1) -band 0xFF
        }
        $xorBytes[$i] = [byte](($dataShl -bxor $idShr) -band 0xFF)
    }
    return ([BitConverter]::ToString($xorBytes).Replace("-",""))
}

function Save-PpgdHash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$XmlPath,
        [Parameter(Mandatory)][string]$ConfPath
    )
    $hash = Compute-PpgdHash -XmlPath $XmlPath
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($ConfPath, $hash, $utf8NoBom)
    return $hash
}

function Test-PpgdHash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$XmlPath,
        [Parameter(Mandatory)][string]$ConfPath
    )
    if (-not (Test-Path $ConfPath)) { return $false }
    $expected = (Get-Content $ConfPath -Raw).Trim()
    $calculated = Compute-PpgdHash -XmlPath $XmlPath
    return @{
        Match = ($expected -eq $calculated)
        Expected = $expected
        Calculated = $calculated
    }
}

function Test-PgdRunning {
    [CmdletBinding()]
    param()
    $running = Get-Process -ErrorAction SilentlyContinue | Where-Object {
        $_.MainWindowTitle -match 'IRPF' -or
        ($_.Name -eq 'javaw' -and ($_.Path -match 'IRPF' -or $_.MainWindowTitle -match 'IRPF'))
    }
    return $running
}

function Save-IrpfBackup {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$CpfDir
    )
    if (-not (Test-Path $CpfDir)) { throw "Diretorio nao existe: $CpfDir" }
    $timestamp = Get-Date -Format yyyyMMdd_HHmmss
    $backupDir = "$CpfDir`_BACKUP_$timestamp"
    Copy-Item -LiteralPath $CpfDir -Destination $backupDir -Recurse
    return $backupDir
}

# Helper para edicao segura: verifica PGD fechado, faz backup, retorna paths
function Initialize-IrpfEdit {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$CpfDir
    )
    # 1. Check PGD not running
    $pgd = Test-PgdRunning
    if ($pgd) {
        $pgdInfo = ($pgd | ForEach-Object { "$($_.Name) (PID $($_.Id))" }) -join ', '
        throw "PGD esta rodando: $pgdInfo. Feche antes de continuar."
    }
    # 2. Find files
    $xmlFiles = Get-ChildItem "$CpfDir\*.xml" -ErrorAction SilentlyContinue
    if ($xmlFiles.Count -ne 1) { throw "Esperado exatamente 1 .xml em $CpfDir, encontrado $($xmlFiles.Count)" }
    $xmlPath = $xmlFiles[0].FullName
    $confPath = $xmlPath -replace '\.xml$', '.conf'
    $bkpPath = $xmlPath -replace '\.xml$', '.BKP'
    # 3. Validate current hash
    $check = Test-PpgdHash -XmlPath $xmlPath -ConfPath $confPath
    if (-not $check.Match) {
        throw "Hash atual nao bate. Algoritmo pode ter mudado. Esperado: $($check.Expected), Calculado: $($check.Calculated)"
    }
    # 4. Backup
    $backup = Save-IrpfBackup -CpfDir $CpfDir
    return @{
        XmlPath = $xmlPath
        ConfPath = $confPath
        BkpPath = $bkpPath
        BackupDir = $backup
    }
}

# Helper para finalizar edit: grava XML, recalcula hash, valida
function Complete-IrpfEdit {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$XmlPath,
        [Parameter(Mandatory)][string]$ConfPath,
        [Parameter(Mandatory)][string]$Content
    )
    # 1. Validate XML parseable
    try { [xml]$Content | Out-Null }
    catch { throw "XML invalido apos edits: $_" }
    # 2. Write XML (UTF-8 no BOM)
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($XmlPath, $Content, $utf8NoBom)
    # 3. Compute and save new hash
    $newHash = Save-PpgdHash -XmlPath $XmlPath -ConfPath $ConfPath
    # 4. Verify round-trip
    $check = Test-PpgdHash -XmlPath $XmlPath -ConfPath $ConfPath
    if (-not $check.Match) {
        throw "Hash round-trip falhou. Esperado: $($check.Expected), Calculado: $($check.Calculated)"
    }
    return $newHash
}
