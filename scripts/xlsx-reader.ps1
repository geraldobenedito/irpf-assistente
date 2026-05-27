# XLSX Reader puro (sem dependência de ImportExcel ou COM Excel)
# Funciona em qualquer Windows com PowerShell 5+ e .NET
#
# Uso:
#   . .\xlsx-reader.ps1
#   $extractDir = Expand-XlsxToTemp "C:\path\to\file.xlsx"
#   $sheets = Get-XlsxSheetNames $extractDir
#   $rows = Read-XlsxSheet $extractDir 1
#   $rows[0] -> hashtable da primeira linha (headers): @{ A='Produto'; B='CNPJ'; ... }

function Expand-XlsxToTemp {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$XlsxPath
    )
    if (-not (Test-Path $XlsxPath)) { throw "Arquivo nao encontrado: $XlsxPath" }
    $base = [System.IO.Path]::GetFileNameWithoutExtension($XlsxPath)
    $work = "$env:TEMP\xlsx_$($base)_$(Get-Random)"
    if (Test-Path $work) { Remove-Item $work -Recurse -Force }
    New-Item -ItemType Directory -Path $work | Out-Null
    $zipCopy = "$work.zip"
    Copy-Item $XlsxPath $zipCopy -Force
    Expand-Archive $zipCopy $work -Force
    Remove-Item $zipCopy
    return $work
}

function Get-XlsxSheetNames {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$BaseDir
    )
    $wb = [xml](Get-Content "$BaseDir\xl\workbook.xml" -Raw)
    return $wb.workbook.sheets.sheet | ForEach-Object {
        [PSCustomObject]@{ Index=$_.sheetId; Name=$_.name }
    }
}

function Read-XlsxSheet {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$BaseDir,
        [Parameter(Mandatory)][int]$SheetNum
    )
    # Load shared strings table
    $strings = @()
    $sharedStringsPath = "$BaseDir\xl\sharedStrings.xml"
    if (Test-Path $sharedStringsPath) {
        $ssXml = [xml](Get-Content $sharedStringsPath -Raw)
        $ns = New-Object System.Xml.XmlNamespaceManager $ssXml.NameTable
        $ns.AddNamespace("a","http://schemas.openxmlformats.org/spreadsheetml/2006/main")
        $strings = @($ssXml.SelectNodes("//a:si",$ns) | ForEach-Object {
            $t = $_.SelectSingleNode("a:t",$ns)
            if ($t) { $t.InnerText }
            else { ($_.SelectNodes("a:r/a:t",$ns) | ForEach-Object { $_.InnerText }) -join "" }
        })
    }

    # Load sheet
    $shPath = "$BaseDir\xl\worksheets\sheet$SheetNum.xml"
    if (-not (Test-Path $shPath)) { throw "Sheet $SheetNum nao encontrada: $shPath" }
    $shXml = [xml](Get-Content $shPath -Raw)
    $ns = New-Object System.Xml.XmlNamespaceManager $shXml.NameTable
    $ns.AddNamespace("a","http://schemas.openxmlformats.org/spreadsheetml/2006/main")

    $rows = @()
    foreach ($row in $shXml.SelectNodes("//a:row",$ns)) {
        $rowData = [ordered]@{}
        foreach ($c in $row.SelectNodes("a:c",$ns)) {
            $col = $c.r -replace '[0-9]',''  # A1 -> A
            $type = $c.t
            $v = $c.SelectSingleNode("a:v",$ns)
            if (-not $v) { $rowData[$col] = ""; continue }
            if ($type -eq "s") {
                $idx = [int]$v.InnerText
                $rowData[$col] = if ($idx -lt $strings.Count) { $strings[$idx] } else { "" }
            } elseif ($type -eq "inlineStr") {
                $rowData[$col] = $c.SelectSingleNode("a:is/a:t",$ns).InnerText
            } else {
                $rowData[$col] = $v.InnerText
            }
        }
        $rows += ,$rowData
    }
    return ,$rows
}

# Parse trades B3 file into objects
function Parse-B3Trades {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$XlsxPath
    )
    $dir = Expand-XlsxToTemp -XlsxPath $XlsxPath
    $rows = Read-XlsxSheet -BaseDir $dir -SheetNum 1
    $trades = @()
    for ($i=1; $i -lt $rows.Count; $i++) {
        $r = $rows[$i]
        if (-not $r.A -or $r.A -match "Total" -or $r.A -eq "Data do Negócio") { continue }
        try {
            $dt = [datetime]::ParseExact($r.A, 'dd/MM/yyyy', [System.Globalization.CultureInfo]::InvariantCulture)
        } catch { continue }
        $trades += [PSCustomObject]@{
            Data = $dt
            Tipo = $r.B          # Compra / Venda
            Mercado = $r.C       # Mercado a Vista / etc.
            Prazo = $r.D
            Instituicao = $r.E
            Ticker = $r.F
            Qtd = [decimal]$r.G
            Preco = [decimal]$r.H
            Valor = [decimal]$r.I
        }
    }
    return $trades
}

# Parse position B3 file - returns hashtable per sheet name
function Parse-B3Position {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$XlsxPath
    )
    $dir = Expand-XlsxToTemp -XlsxPath $XlsxPath
    $sheets = Get-XlsxSheetNames -BaseDir $dir
    $result = @{}
    foreach ($s in $sheets) {
        $rows = Read-XlsxSheet -BaseDir $dir -SheetNum ([int]$s.Index)
        $result[$s.Name] = $rows
    }
    return $result
}

# Compute weighted-average PM (preço médio) for tickers
# Returns hashtable: ticker -> @{ qty; cost; pm }
function Compute-PrecoMedio {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Trades,
        [datetime]$CutoffDate = [datetime]::MaxValue
    )
    $sorted = $Trades | Where-Object { $_.Data -le $CutoffDate } | Sort-Object Data
    $state = @{}
    foreach ($t in $sorted) {
        if (-not $state.ContainsKey($t.Ticker)) {
            $state[$t.Ticker] = @{ qty=[decimal]0; cost=[decimal]0 }
        }
        $s = $state[$t.Ticker]
        if ($t.Tipo -eq 'Compra') {
            $s.cost += $t.Valor
            $s.qty += $t.Qtd
        } elseif ($t.Tipo -eq 'Venda' -and $s.qty -gt 0) {
            $pm = $s.cost / $s.qty
            $s.cost -= ($pm * $t.Qtd)
            $s.qty -= $t.Qtd
            if ($s.qty -lt [decimal]"0.001") {
                $s.qty = [decimal]0
                $s.cost = [decimal]0
            }
        }
    }
    # Compute PM for each
    foreach ($k in $state.Keys) {
        $state[$k].pm = if ($state[$k].qty -gt 0) {
            [Math]::Round($state[$k].cost / $state[$k].qty, 4)
        } else { 0 }
    }
    return $state
}
