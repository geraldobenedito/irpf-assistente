# Templates para criar elementos XML do IRPF
# Sempre formato pt-BR (1.234,56), UTF-8 sem BOM

$script:ptBR = [System.Globalization.CultureInfo]::GetCultureInfo("pt-BR")

function Format-BRNumber {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Value,
        [int]$Decimals = 2
    )
    return ([decimal]$Value).ToString("N$Decimals", $script:ptBR)
}

# Gera um item Bem (para coleção <bens>)
function New-BemItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Indice,         # ex: "00057"
        [Parameter(Mandatory)][string]$Grupo,          # ex: "07"
        [Parameter(Mandatory)][string]$Codigo,         # ex: "03" (FII)
        [Parameter(Mandatory)][string]$Discriminacao,  # texto livre, max ~200
        [Parameter(Mandatory)][string]$Cpf,            # cpfBeneficiario "012.002.096-30"
        [string]$Cnpj = "",                            # niEmpresa "XX.XXX.XXX/XXXX-XX" ou vazio
        [decimal]$ValorAnterior = 0,
        [decimal]$ValorAtual = 0,
        [string]$Pais = "105",
        [string]$NomePais = "105 - Brasil",
        [string]$Registrado = "2",
        [string]$Tipo = "T"
    )
    $valAntStr = Format-BRNumber $ValorAnterior
    $valAtuStr = Format-BRNumber $ValorAtual

    return '<item agencia="" areaTotal="0,0" atualizadoValorBem="" bairro="" banco="" cep="" cidade="" codigo="' + $Codigo + '" codigoAltcoin="" codigoNegociacao="" codigoStablecoin="" complemento="" conta="" cpfBeneficiario="' + $Cpf + '" dataAquisicao="  /  /    " discriminacao="' + $Discriminacao + '" dvConta="" grupo="' + $Grupo + '" impostoPagoExterior="0,00" impostoPagoExteriorIRRF="0,00" indicadorAutoCustodiante="0" indicadorBemComUsufruto="0" indicadorBemInventariar="0" indicadorContaPagamento="0" indicadorProprietarioUsufrutuario="" indicadorReclassificar="0" indice="' + $Indice + '" indiceAnterior="" logradouro="" lucroPrejuizo="0,00" matricula="" municipio="" negociadoBolsa="0" niEmpresa="' + $Cnpj + '" nomeCartorio="" nomeMunicipio="" nomePais="' + $NomePais + '" numero="" operacao="" pais="' + $Pais + '" registrado="' + $Registrado + '" registroBem="" tipo="' + $Tipo + '" uf="" unidade="2" valorExercicioAnterior="' + $valAntStr + '" valorExercicioAtual="' + $valAtuStr + '" valorRecebido="0,00"><participacoesInventario tipoItens="serpro.ppgd.irpf.negocio.bens.ItemPercentualParticipacaoInventario" totalPercentual="0,00"/><proprietariosUsufrutuariosBem tipoItens="serpro.ppgd.irpf.negocio.bens.ProprietarioUsufrutuarioBem"/></item>'
}

# Gera um item Dívida (para coleção <dividas>)
function New-DividaItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Indice,
        [Parameter(Mandatory)][string]$Codigo,                # 11/12/13/14/16
        [Parameter(Mandatory)][string]$Discriminacao,         # max 120 chars
        [decimal]$ValorAnterior = 0,
        [decimal]$ValorAtual = 0,
        [decimal]$ValorPgtoAnual = 0
    )
    if ($Discriminacao.Length -gt 120) {
        Write-Warning "Discriminacao com $($Discriminacao.Length) chars (max 120) - truncando"
        $Discriminacao = $Discriminacao.Substring(0, 120)
    }
    $valAntStr = Format-BRNumber $ValorAnterior
    $valAtuStr = Format-BRNumber $ValorAtual
    $valPgtoStr = Format-BRNumber $ValorPgtoAnual

    return '<item codigo="' + $Codigo + '" discriminacao="' + $Discriminacao + '" indice="' + $Indice + '" valorExercicioAnterior="' + $valAntStr + '" valorExercicioAtual="' + $valAtuStr + '" valorPgtoAnual="' + $valPgtoStr + '"/>'
}

# Gera um item Rendimento Isento padrão (poupanca, ganhos acoes, indenizacoes, etc.)
function New-RendIsentoItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Cpf,
        [Parameter(Mandatory)][string]$NomeFonte,
        [Parameter(Mandatory)][decimal]$Valor,
        [string]$CnpjEmpresa = "",
        [decimal]$Valor13Salario = 0,
        [string]$TipoBeneficiario = "Titular"
    )
    $valStr = Format-BRNumber $Valor
    $val13Str = Format-BRNumber $Valor13Salario

    return '<item cnpjEmpresa="' + $CnpjEmpresa + '" codBem="00000" cpfAlimentante="   .   .   -  " cpfBeneficiario="' + $Cpf + '" nomeFonte="' + $NomeFonte + '" tipoBeneficiario="' + $TipoBeneficiario + '" valor="' + $valStr + '" valor13Salario="' + $val13Str + '"/>'
}

# Insere item em coleção fechada (self-closing -> com children)
# Útil para primeira inserção em <dividas/>, <quadroAuxiliar/>, etc.
function Convert-SelfClosingToContainer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][string]$TagName,        # ex: "dividas"
        [Parameter(Mandatory)][string]$ItemXml,        # XML do primeiro item
        [hashtable]$NewAttributes = @{}                 # atributos a sobrescrever na tag
    )
    # Find the self-closing tag
    $pattern = '<' + $TagName + ' [^/>]*?/>'
    $m = [regex]::Match($Content, $pattern)
    if (-not $m.Success) { throw "Tag <$TagName ... /> nao encontrada" }

    $oldTag = $m.Value
    # Parse attributes
    $attrs = [ordered]@{}
    $attrMatches = [regex]::Matches($oldTag, '(\w+)="([^"]*)"')
    foreach ($am in $attrMatches) {
        $attrs[$am.Groups[1].Value] = $am.Groups[2].Value
    }
    # Apply overrides
    foreach ($k in $NewAttributes.Keys) {
        $attrs[$k] = $NewAttributes[$k]
    }
    # Build new opening tag
    $attrStr = ($attrs.GetEnumerator() | ForEach-Object { "$($_.Key)=`"$($_.Value)`"" }) -join " "
    $newOpenTag = "<$TagName $attrStr>"
    $newCloseTag = "</$TagName>"

    $newSection = $newOpenTag + $ItemXml + $newCloseTag
    return $Content.Substring(0, $m.Index) + $newSection + $Content.Substring($m.Index + $m.Length)
}

# Insere novo item ANTES de </tagName>
function Add-ItemToCollection {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][string]$TagName,
        [Parameter(Mandatory)][string]$ItemXml
    )
    $closeTag = "</$TagName>"
    $closePos = $Content.IndexOf($closeTag)
    if ($closePos -lt 0) {
        # Self-closing - need to convert
        throw "Tag </$TagName> nao encontrada. Use Convert-SelfClosingToContainer para colecoes vazias."
    }
    return $Content.Substring(0, $closePos) + $ItemXml + $Content.Substring($closePos)
}

# Remove item da coleção por indice
function Remove-ItemByIndice {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][string]$Indice
    )
    $idxPos = $Content.IndexOf("indice=`"$Indice`"")
    if ($idxPos -lt 0) { throw "Item com indice=$Indice nao encontrado" }
    $itemStart = $Content.LastIndexOf('<item ', $idxPos)
    $itemEnd = $Content.IndexOf('</item>', $idxPos)
    if ($itemEnd -lt 0) {
        # Self-closing item
        $itemEnd = $Content.IndexOf('/>', $idxPos) + 2
    } else {
        $itemEnd += 7  # tamanho de '</item>'
    }
    return $Content.Substring(0, $itemStart) + $Content.Substring($itemEnd)
}

# Atualiza atributo de coleção (totalItens, totals, ultimoIndiceGerado)
function Update-CollectionAttributes {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][string]$TagName,
        [Parameter(Mandatory)][hashtable]$Attributes  # name -> new value
    )
    $tagStart = $Content.IndexOf("<$TagName ")
    if ($tagStart -lt 0) { throw "Tag $TagName nao encontrada" }
    $tagEnd = $Content.IndexOf('>', $tagStart) + 1
    $oldTag = $Content.Substring($tagStart, $tagEnd - $tagStart)
    $newTag = $oldTag
    foreach ($k in $Attributes.Keys) {
        $newValue = $Attributes[$k]
        $newTag = $newTag -replace ([regex]::Escape("$k=`"") + '[^"]*' + [regex]::Escape('"')), "$k=`"$newValue`""
    }
    return $Content.Substring(0, $tagStart) + $newTag + $Content.Substring($tagEnd)
}

# Format CNPJ from "00416968000101" to "00.416.968/0001-01"
function Format-CNPJ {
    [CmdletBinding()]
    param([string]$Cnpj)
    $clean = $Cnpj -replace '[^\d]',''
    if ($clean.Length -ne 14) { return $Cnpj }
    return $clean.Substring(0,2) + "." + $clean.Substring(2,3) + "." + $clean.Substring(5,3) + "/" + $clean.Substring(8,4) + "-" + $clean.Substring(12,2)
}

# Format CPF from "01200209630" to "012.002.096-30"
function Format-CPF {
    [CmdletBinding()]
    param([string]$Cpf)
    $clean = $Cpf -replace '[^\d]',''
    if ($clean.Length -ne 11) { return $Cpf }
    return $clean.Substring(0,3) + "." + $clean.Substring(3,3) + "." + $clean.Substring(6,3) + "-" + $clean.Substring(9,2)
}
