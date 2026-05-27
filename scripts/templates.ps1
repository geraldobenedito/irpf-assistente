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

# Converte string formato pt-BR ("1.234,56") para decimal
function Parse-BRNumber {
    [CmdletBinding()]
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return [decimal]0 }
    return [decimal]::Parse($Value, $script:ptBR)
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

# Gera um item Pagamento (para coleção <pagamentos>)
# Schema descoberto em Pagamento.class (lib-modulos/irpf-negocio-declaracao.jar)
function New-PagamentoItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Indice,                     # ex: "0", "1", "2" (sem leading zeros)
        [Parameter(Mandatory)][ValidateSet('01','02','09','10','11','12','13','14','15','16','17','18','19','20','21','22','26','30','31','33','34','36','37','38','50','60','61','62','66','70','71','72','76','99')]
        [string]$Codigo,
        [Parameter(Mandatory)][string]$NomeBeneficiario,           # max 60 chars (médico, escola, plano)
        [Parameter(Mandatory)][string]$NiBeneficiario,             # CPF ou CNPJ formatado
        [Parameter(Mandatory)][decimal]$ValorPago,
        [ValidateSet('T','D','A')][string]$Tipo = 'T',             # T titular, D dependente, A alimentando
        [decimal]$ParcelaNaoDedutivel = 0,                          # reembolso
        [decimal]$ContribuicaoEntePatrocinador = 0,                # apenas FUNPRESP
        [string]$DependenteOuAlimentando = "",                     # nome max 60
        [string]$CpfDependente = "",                                # se Tipo=D
        [string]$CpfAlimentando = "",                               # se Tipo=A
        [string]$Descricao = "",                                    # max 60
        [string]$Pais = "",                                          # vazio para Brasil
        [string]$NitEmpregadoDomestico = ""                         # apenas cod 50
    )

    # Validações de comprimento
    if ($NomeBeneficiario.Length -gt 60) { Write-Warning "NomeBeneficiario truncado para 60 chars"; $NomeBeneficiario = $NomeBeneficiario.Substring(0,60) }
    if ($DependenteOuAlimentando.Length -gt 60) { $DependenteOuAlimentando = $DependenteOuAlimentando.Substring(0,60) }
    if ($Descricao.Length -gt 60) { $Descricao = $Descricao.Substring(0,60) }

    # Validações de coerência
    $cdsEducacao = @('01','02')
    $cdsExterior = @('02','15','16','17','18','19','20','22','31','34')
    $cdsSemReembolso = @('30','31','33','34','36','37','38','50','60','61','62','66','70','71','72','76')
    $cdsFunpresp = @('37')
    $cdsDomestico = @('50')

    if ($Tipo -eq 'D' -and [string]::IsNullOrWhiteSpace($CpfDependente)) {
        Write-Warning "Tipo=D requer CpfDependente"
    }
    if ($Tipo -eq 'A' -and [string]::IsNullOrWhiteSpace($CpfAlimentando)) {
        Write-Warning "Tipo=A requer CpfAlimentando"
    }
    if ($cdsExterior -contains $Codigo -and [string]::IsNullOrWhiteSpace($Pais)) {
        Write-Warning "Codigo $Codigo (exterior) requer Pais"
    }
    if ($ParcelaNaoDedutivel -gt 0 -and $cdsSemReembolso -contains $Codigo) {
        Write-Warning "Codigo $Codigo nao aceita reembolso (ParcelaNaoDedutivel sera ignorada pelo PGD)"
    }
    if ($ContribuicaoEntePatrocinador -gt 0 -and $cdsFunpresp -notcontains $Codigo) {
        Write-Warning "ContribuicaoEntePatrocinador so se aplica a FUNPRESP (cod 37)"
    }
    if (-not [string]::IsNullOrWhiteSpace($NitEmpregadoDomestico) -and $cdsDomestico -notcontains $Codigo) {
        Write-Warning "NIT empregado domestico so se aplica a cod 50"
    }

    # Defaults vazios formatados
    $cpfDepStr = if ([string]::IsNullOrWhiteSpace($CpfDependente)) { "   .   .   -  " } else { $CpfDependente }
    $cpfAliStr = if ([string]::IsNullOrWhiteSpace($CpfAlimentando)) { "   .   .   -  " } else { $CpfAlimentando }

    $valPagoStr = Format-BRNumber $ValorPago
    $parcStr = Format-BRNumber $ParcelaNaoDedutivel
    $contribStr = Format-BRNumber $ContribuicaoEntePatrocinador

    return '<item codigo="' + $Codigo + '" contribuicaoEntePatrocinador="' + $contribStr + '" cpfAlimentando="' + $cpfAliStr + '" cpfDependente="' + $cpfDepStr + '" dependenteOuAlimentando="' + $DependenteOuAlimentando + '" descricao="' + $Descricao + '" indice="' + $Indice + '" niBeneficiario="' + $NiBeneficiario + '" nitEmpregadoDomestico="' + $NitEmpregadoDomestico + '" nomeBeneficiario="' + $NomeBeneficiario + '" pais="' + $Pais + '" parcelaNaoDedutivel="' + $parcStr + '" tipo="' + $Tipo + '" valorPago="' + $valPagoStr + '"/>'
}

# Calcula totais agregados de pagamentos por codigo (para atualizar atributos <pagamentos>)
function Compute-PagamentoTotais {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Items   # array de hashtables com codigo, valorPago, parcelaNaoDedutivel
    )
    $cdsMedicas = @('09','10','11','12','13','14','15','16','17','18','19','20','21','22','26')
    $cdsEducacao = @('01','02')
    $cdsPensao = @('30','31')
    $cdsPensaoCart = @('33','34')
    $cdsPrev = @('36','38')   # PGBL e FAPI
    $cdsFunpresp = @('37')
    $cdsDomestico = @('50')

    $tot = @{
        TotalDespesasMedicas = [decimal]0
        TotalDeducoesInstrucao = [decimal]0
        TotalPensao = [decimal]0
        TotalPensaoCartoral = [decimal]0
        TotalContribuicaoPreviPrivada = [decimal]0
        TotalContribuicaoFunpresp = [decimal]0
        TotalContribEmpregadoDomestico = [decimal]0
    }
    foreach ($it in $Items) {
        $cod = $it.codigo
        # Aceita decimal puro ou string em formato pt-BR
        $val = if ($it.valorPago -is [string]) { Parse-BRNumber $it.valorPago } else { [decimal]$it.valorPago }
        $reembolso = if ($it.parcelaNaoDedutivel -is [string]) { Parse-BRNumber $it.parcelaNaoDedutivel } else { [decimal]($it.parcelaNaoDedutivel) }
        $efetivo = $val - $reembolso
        if ($cdsMedicas -contains $cod)   { $tot.TotalDespesasMedicas += $efetivo }
        if ($cdsEducacao -contains $cod)  { $tot.TotalDeducoesInstrucao += $val }   # PGD limita depois
        if ($cdsPensao -contains $cod)    { $tot.TotalPensao += $val }
        if ($cdsPensaoCart -contains $cod){ $tot.TotalPensaoCartoral += $val }
        if ($cdsPrev -contains $cod)      { $tot.TotalContribuicaoPreviPrivada += $val }
        if ($cdsFunpresp -contains $cod)  { $tot.TotalContribuicaoFunpresp += $val }
        if ($cdsDomestico -contains $cod) { $tot.TotalContribEmpregadoDomestico += $val }
    }
    return $tot
}

# ============ RENDA VARIAVEL ============
# Schema descoberto em serpro/ppgd/irpf/negocio/rendavariavel/*.class
# Ver references/renda-variavel-xml.md para detalhes completos
#
# Categorias:
#   - Operacoes Comuns (acoes, ETF, opcoes, futuros): <rendaVariavel><mes><operacoesComuns>
#   - Day-Trade: <rendaVariavel><mes><operacoesDayTrade>
#   - FII: <fundosInvestimentos><mesAbrev>

$script:MesNamesRV = @('janeiro','fevereiro','marco','abril','maio','junho','julho','agosto','setembro','outubro','novembro','dezembro')
$script:MesNamesFII = @('jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov','dez')

# Atualiza atributo de um elemento de mes em <rendaVariavel>
# Categoria: 'Comuns' ou 'DayTrade'
# AtribAtivo: nome do atributo do mercado (mercadoVistaAcoes, mercadoOpcoesAcoes, etc.)
function Set-RendaVariavelMes {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][ValidateRange(1,12)][int]$Mes,
        [Parameter(Mandatory)][ValidateSet('Comuns','DayTrade')][string]$Categoria,
        [Parameter(Mandatory)][string]$AtribAtivo,    # e.g. mercadoVistaAcoes
        [Parameter(Mandatory)][decimal]$Valor          # negativo = prejuizo
    )
    $mesName = $script:MesNamesRV[$Mes - 1]
    $opTag = if ($Categoria -eq 'Comuns') { 'operacoesComuns' } else { 'operacoesDayTrade' }

    # Localizar <mesName ...> dentro de <rendaVariavel>
    $rvStart = $Content.IndexOf('<rendaVariavel ')
    if ($rvStart -lt 0) { throw "Tag <rendaVariavel> nao encontrada" }
    $mesStart = $Content.IndexOf("<$mesName ", $rvStart)
    if ($mesStart -lt 0) { throw "<$mesName> nao encontrado dentro de <rendaVariavel>" }
    # Localizar <opTag dentro deste mes
    $opStart = $Content.IndexOf("<$opTag ", $mesStart)
    $opEnd = $Content.IndexOf('/>', $opStart) + 2
    $opTag_full = $Content.Substring($opStart, $opEnd - $opStart)
    # Substituir o atributo
    $newValor = Format-BRNumber $Valor
    $newOpTag = $opTag_full -replace ([regex]::Escape("$AtribAtivo=`"") + '[^"]*' + [regex]::Escape('"')), "$AtribAtivo=`"$newValor`""
    if ($newOpTag -eq $opTag_full) {
        Write-Warning "Atributo $AtribAtivo nao encontrado em $opTag (mes $mesName)"
        return $Content
    }
    return $Content.Substring(0, $opStart) + $newOpTag + $Content.Substring($opEnd)
}

# Atualiza atributo de um elemento de mes em <fundosInvestimentos> (FII)
# Atrib: resultLiquidoMes, impostoRetidoFonte, impostoPago
function Set-FundosInvestimentosMes {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][ValidateRange(1,12)][int]$Mes,
        [Parameter(Mandatory)][string]$Atrib,
        [Parameter(Mandatory)][decimal]$Valor
    )
    $mesName = $script:MesNamesFII[$Mes - 1]
    $fiStart = $Content.IndexOf('<fundosInvestimentos')
    if ($fiStart -lt 0) { throw "<fundosInvestimentos> nao encontrado" }
    $mesStart = $Content.IndexOf("<$mesName ", $fiStart)
    if ($mesStart -lt 0) { throw "<$mesName> (abrev) nao encontrado dentro de <fundosInvestimentos>" }
    $mesEnd = $Content.IndexOf('/>', $mesStart) + 2
    $mesTag = $Content.Substring($mesStart, $mesEnd - $mesStart)
    $newValor = Format-BRNumber $Valor
    $newMesTag = $mesTag -replace ([regex]::Escape("$Atrib=`"") + '[^"]*' + [regex]::Escape('"')), "$Atrib=`"$newValor`""
    if ($newMesTag -eq $mesTag) {
        Write-Warning "Atributo $Atrib nao encontrado em <$mesName> de fundosInvestimentos"
        return $Content
    }
    return $Content.Substring(0, $mesStart) + $newMesTag + $Content.Substring($mesEnd)
}

# Aplica resultado consolidado mensal (de Compute-RvApuracao) na ficha RV
# Categoria: 'Acao' (mercadoVistaAcoes Comuns), 'FII' (fundosInvestimentos), 'ETF' (mercadoVistaAcoes Comuns), 'DayTrade'
function Apply-RvMonthlyResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][ValidateRange(1,12)][int]$Mes,
        [Parameter(Mandatory)][ValidateSet('Acao','FII','ETF','DayTrade')][string]$Categoria,
        [Parameter(Mandatory)][decimal]$ResultadoLiquido
    )
    switch ($Categoria) {
        'Acao' { return Set-RendaVariavelMes -Content $Content -Mes $Mes -Categoria Comuns -AtribAtivo 'mercadoVistaAcoes' -Valor $ResultadoLiquido }
        'ETF'  { return Set-RendaVariavelMes -Content $Content -Mes $Mes -Categoria Comuns -AtribAtivo 'mercadoVistaAcoes' -Valor $ResultadoLiquido }
        'DayTrade' { return Set-RendaVariavelMes -Content $Content -Mes $Mes -Categoria DayTrade -AtribAtivo 'mercadoVistaAcoes' -Valor $ResultadoLiquido }
        'FII'  { return Set-FundosInvestimentosMes -Content $Content -Mes $Mes -Atrib 'resultLiquidoMes' -Valor $ResultadoLiquido }
    }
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
