# Modelo Simplificado vs Completo - Calculadora
#
# Funcoes:
#   Get-RendimentosFromXml $xmlPath              -> hashtable com todos os totais relevantes
#   Apply-TabelaProgressiva $baseCalculo $ano    -> IR devido pela tabela progressiva
#   Compute-IRSimplificado $rendimentos $irrf    -> hashtable com base, ir devido, ir final
#   Compute-IRCompleto $rendimentos $deducoes $irrf -> hashtable
#   Compare-Modelos $xmlPath                     -> apresenta comparativo formatado
#   Set-TipoDeclaracao $xmlPath $tipo            -> atualiza atributo no XML
#
# Carregar com: . "$env:USERPROFILE\.claude\skills\irpf-assistente\scripts\modelo-calc.ps1"

# Requer carregamento previo de templates.ps1 (Format-BRNumber, Parse-BRNumber)

# === TABELAS POR ANO ===
# Cada entrada: bracket (limite superior), aliquota, parcela_a_deduzir
$script:TabelasProgressivasAnuais = @{
    2026 = @(  # ano-base 2025
        @{ Limite=26963.20;  Aliquota=0.000; Parcela=0.00 }
        @{ Limite=33919.80;  Aliquota=0.075; Parcela=2022.24 }
        @{ Limite=45012.60;  Aliquota=0.150; Parcela=4566.23 }
        @{ Limite=55976.16;  Aliquota=0.225; Parcela=7942.17 }
        @{ Limite=[decimal]::MaxValue; Aliquota=0.275; Parcela=10740.98 }
    )
}

$script:LimitesPorAno = @{
    2026 = @{
        DescontoSimplificadoMax = 16754.34
        DescontoSimplificadoPct = 0.20
        DeducaoPorDependente = 2275.08
        DeducaoEducacaoPorPessoa = 3561.50
        PgblPctMax = 0.12
    }
}

function Get-LimitesAno {
    [CmdletBinding()]
    param([int]$Ano)
    if ($script:LimitesPorAno.ContainsKey($Ano)) { return $script:LimitesPorAno[$Ano] }
    Write-Warning "Limites para ano $Ano nao definidos. Usando 2026 como fallback."
    return $script:LimitesPorAno[2026]
}

function Get-TabelaProgressiva {
    [CmdletBinding()]
    param([int]$Ano)
    if ($script:TabelasProgressivasAnuais.ContainsKey($Ano)) { return $script:TabelasProgressivasAnuais[$Ano] }
    Write-Warning "Tabela progressiva $Ano nao definida. Usando 2026."
    return $script:TabelasProgressivasAnuais[2026]
}

function Apply-TabelaProgressiva {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][decimal]$BaseCalculo,
        [int]$Ano = 2026
    )
    if ($BaseCalculo -le 0) { return [decimal]0 }
    $tabela = Get-TabelaProgressiva -Ano $Ano
    foreach ($faixa in $tabela) {
        if ($BaseCalculo -le $faixa.Limite) {
            $ir = ($BaseCalculo * [decimal]$faixa.Aliquota) - [decimal]$faixa.Parcela
            return [Math]::Max([decimal]0, [Math]::Round($ir, 2))
        }
    }
    return [decimal]0  # nao deve chegar aqui
}

# Le do XML todos os valores relevantes para o calculo do IR.
# Fonte primaria: <calculoImposto> e <rendimentosTributaveisDeducoes> (ja preenchidos pelo PGD).
# Fallback se ausentes: somar manualmente das colecoes individuais.
function Get-RendimentosFromXml {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$XmlPath)

    if (-not (Test-Path $XmlPath)) { throw "XML nao encontrado: $XmlPath" }
    $x = [xml](Get-Content $XmlPath -Raw)

    function _br($v) { if ([string]::IsNullOrWhiteSpace($v)) { return [decimal]0 } return Parse-BRNumber $v }

    $result = [ordered]@{}

    # === FONTE PRIMARIA: <calculoImposto> e <rendimentosTributaveisDeducoes> dentro de <resumo> ===
    $ci = $x.classe.resumo.calculoImposto
    $rtd = $x.classe.resumo.rendimentosTributaveisDeducoes

    if ($ci -and $rtd) {
        # Valores ja consolidados pelo PGD
        $rendPJ = (_br $ci.rendPJRecebidoTitular) + (_br $ci.rendPJRecebidoDependentes)
        $rendPFExt = (_br $ci.rendPFEXTRecebidoTitular) + (_br $ci.rendPFEXTRecebidoDependentes)
        $rendAcm = (_br $ci.rendAcmTitular) + (_br $ci.rendAcmDependentes)
        $carneLeao = (_br $ci.carneLeaoTitular) + (_br $ci.carneLeaoDependentes)
        $rendARTrib = _br $ci.resultadoTributavelAR

        $result.RendimentosTributaveisPJ = $rendPJ
        $result.RendimentosTributaveisPF = $rendPFExt + $carneLeao
        $result.RendAcumulados = $rendAcm
        $result.RendAtividadeRural = $rendARTrib
        $result.RendimentosTributaveisTotal = _br $ci.totalResultadosTributaveis

        $result.IRRFRendPJ = (_br $ci.impostoRetidoFonteTitular) + (_br $ci.impostoRetidoFonteDependentes)
        $result.CarneLeaoPago = $carneLeao
        $result.IRRFTotal = _br $ci.totalImpostoPago

        $result.ContribuicaoPrevOficial = _br $rtd.previdenciaOficial
        $result.PagamentoSaude = _br $rtd.despesasMedicas
        $result.PagamentoEducacao = _br $rtd.despesasInstrucao
        $result.PagamentoPensaoJudicial = (_br $rtd.pensaoAlimenticia) + (_br $rtd.pensaoCartoral)
        $result.PagamentoPrevPrivada = _br $rtd.previdencia
        $result.LivroCaixa = _br $rtd.livroCaixa
        $result.DependentesValor = _br $rtd.dependentes  # ja o valor da deducao
        $result.TotalDeducoesCompleto = _br $rtd.totalDeducoes

        # PGD ja calculou estes:
        $result.DescontoSimplificadoCalc = _br $ci.descontoSimplificado
        $result.BaseCalculoCalc = _br $ci.baseCalculo
        $result.ImpostoCalc = _br $ci.imposto
        $result.ImpostoDevidoCalc = _br $ci.impostoDevido
        $result.ImpostoRestituirCalc = _br $ci.impostoRestituir
        $result.SaldoImpostoPagarCalc = _br $ci.saldoImpostoPagar
        $result.AliquotaEfetivaCalc = _br $ci.aliquotaEfetiva
        $result.DeducaoIncentivo = _br $ci.deducaoIncentivo
    }

    # === Dependentes (numero) ===
    $numDep = 0
    if ($x.classe.dependentes -and $x.classe.dependentes.item) {
        $numDep = @($x.classe.dependentes.item).Count
    }
    $result.NumeroDependentes = $numDep

    # === Tipo declaracao atual (em <identificadorDec> dentro de <resumo>/<calculoImposto>) ===
    $idDec = $null
    foreach ($n in $x.classe.resumo.calculoImposto.identificadorDec) { $idDec = $n; break }
    if ($idDec) {
        $result.TipoDeclaracao = $idDec.tipoDeclaracao      # 1=Original, 2=Retificadora
        $result.TipoDeclaracaoAES = $idDec.tipoDeclaracaoAES  # A=Ajuste, E=Espolio, S=Saida
        $result.Transmitida = $idDec.transmitida
        $result.NumReciboTransmitido = $idDec.numReciboTransmitido
    } else {
        $result.TipoDeclaracao = "?"
    }

    return $result
}

function Compute-IRSimplificado {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Rend,    # output de Get-RendimentosFromXml
        [int]$Ano = 2026
    )
    $lim = Get-LimitesAno -Ano $Ano
    $rendTrib = [decimal]$Rend.RendimentosTributaveisTotal

    $descPct = $rendTrib * [decimal]$lim.DescontoSimplificadoPct
    $desconto = [Math]::Min($descPct, [decimal]$lim.DescontoSimplificadoMax)
    $base = [Math]::Max([decimal]0, $rendTrib - $desconto)
    $irDevido = Apply-TabelaProgressiva -BaseCalculo $base -Ano $Ano
    $irFinal = $irDevido - [decimal]$Rend.IRRFTotal

    return [ordered]@{
        Modelo = 'Simplificado'
        RendimentosTributaveis = $rendTrib
        DescontoSimplificado = [Math]::Round($desconto, 2)
        LimiteAtingido = ($descPct -gt $lim.DescontoSimplificadoMax)
        BaseCalculo = [Math]::Round($base, 2)
        IRDevido = $irDevido
        IRRFTotal = [decimal]$Rend.IRRFTotal
        IRFinal = [Math]::Round($irFinal, 2)   # negativo = restituir, positivo = pagar
    }
}

function Compute-IRCompleto {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Rend,
        [int]$Ano = 2026
    )
    $lim = Get-LimitesAno -Ano $Ano
    $rendTrib = [decimal]$Rend.RendimentosTributaveisTotal

    # Deducoes
    $depTotal = [decimal]$Rend.NumeroDependentes * [decimal]$lim.DeducaoPorDependente
    $saude = [decimal]$Rend.PagamentoSaude
    # Educacao: aplicar limite por pessoa = (1 titular + N dependentes) * R$ 3.561,50
    $maxEduc = (1 + [decimal]$Rend.NumeroDependentes) * [decimal]$lim.DeducaoEducacaoPorPessoa
    $educacao = [Math]::Min([decimal]$Rend.PagamentoEducacao, $maxEduc)
    # PGBL: limite 12% da renda bruta
    $maxPrev = $rendTrib * [decimal]$lim.PgblPctMax
    $prevPriv = [Math]::Min([decimal]$Rend.PagamentoPrevPrivada, $maxPrev)
    $pensaoJud = [decimal]$Rend.PagamentoPensaoJudicial
    $contribOf = [decimal]$Rend.ContribuicaoPrevOficial

    $totalDeducoes = $depTotal + $saude + $educacao + $prevPriv + $pensaoJud + $contribOf
    $base = [Math]::Max([decimal]0, $rendTrib - $totalDeducoes)
    $irDevido = Apply-TabelaProgressiva -BaseCalculo $base -Ano $Ano
    $irFinal = $irDevido - [decimal]$Rend.IRRFTotal

    return [ordered]@{
        Modelo = 'Completo'
        RendimentosTributaveis = $rendTrib
        Deducoes = [ordered]@{
            ContribuicaoPrevOficial = $contribOf
            Dependentes = $depTotal
            Saude = $saude
            Educacao = $educacao
            EducacaoLimitada = ($Rend.PagamentoEducacao -gt $maxEduc)
            PrevPrivada = $prevPriv
            PrevPrivadaLimitada = ($Rend.PagamentoPrevPrivada -gt $maxPrev)
            PensaoJudicial = $pensaoJud
        }
        TotalDeducoes = [Math]::Round($totalDeducoes, 2)
        BaseCalculo = [Math]::Round($base, 2)
        IRDevido = $irDevido
        IRRFTotal = [decimal]$Rend.IRRFTotal
        IRFinal = [Math]::Round($irFinal, 2)
    }
}

function Compare-Modelos {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$XmlPath,
        [int]$Ano = 2026
    )
    $rend = Get-RendimentosFromXml -XmlPath $XmlPath
    $simpl = Compute-IRSimplificado -Rend $rend -Ano $Ano
    $compl = Compute-IRCompleto -Rend $rend -Ano $Ano

    $ptBR = [System.Globalization.CultureInfo]::GetCultureInfo("pt-BR")
    function _fmt($v) { return ([decimal]$v).ToString("N2", $ptBR) }

    Write-Output ""
    Write-Output "=== COMPARATIVO MODELOS IRPF $Ano (ano-base $($Ano-1)) ==="
    Write-Output ""
    Write-Output "RENDIMENTOS"
    Write-Output ("  Trib. PJ:              R`$ {0,15}" -f (_fmt $rend.RendimentosTributaveisPJ))
    Write-Output ("  Trib. PF (Carne-Leao): R`$ {0,15}" -f (_fmt $rend.RendimentosTributaveisPF))
    Write-Output ("  Rend. Acumulados:      R`$ {0,15}" -f (_fmt $rend.RendAcumulados))
    Write-Output ("  TOTAL TRIBUTAVEL:      R`$ {0,15}" -f (_fmt $rend.RendimentosTributaveisTotal))
    Write-Output ("  IRRF total retido:     R`$ {0,15}" -f (_fmt $rend.IRRFTotal))
    Write-Output ("  Numero dependentes:    {0}" -f $rend.NumeroDependentes)
    Write-Output ""
    Write-Output "MODELO SIMPLIFICADO"
    $simplLimMarker = if ($simpl.LimiteAtingido) { ' (LIMITE atingido R$ 16.754,34)' } else { '' }
    Write-Output ("  Desconto 20%:          R`$ {0,15}{1}" -f (_fmt $simpl.DescontoSimplificado), $simplLimMarker)
    Write-Output ("  Base de calculo:       R`$ {0,15}" -f (_fmt $simpl.BaseCalculo))
    Write-Output ("  IR devido (tabela):    R`$ {0,15}" -f (_fmt $simpl.IRDevido))
    $simplSinal = if ($simpl.IRFinal -ge 0) { 'A PAGAR  ' } else { 'A RESTITUIR' }
    Write-Output ("  IR FINAL ($simplSinal): R`$ {0,15}" -f (_fmt ([Math]::Abs($simpl.IRFinal))))
    Write-Output ""
    Write-Output "MODELO COMPLETO"
    $d = $compl.Deducoes
    $educLim = if ($d.EducacaoLimitada) { ' (LIMITADA por aluno)' } else { '' }
    $prevLim = if ($d.PrevPrivadaLimitada) { ' (LIMITADA 12% renda)' } else { '' }
    Write-Output ("  Contrib. Prev. Oficial: R`$ {0,15}" -f (_fmt $d.ContribuicaoPrevOficial))
    Write-Output ("  Dependentes ($($rend.NumeroDependentes) x R`$ 2.275,08): R`$ {0,15}" -f (_fmt $d.Dependentes))
    Write-Output ("  Saude:                 R`$ {0,15}" -f (_fmt $d.Saude))
    Write-Output ("  Educacao:              R`$ {0,15}{1}" -f (_fmt $d.Educacao), $educLim)
    Write-Output ("  Previdencia Privada:   R`$ {0,15}{1}" -f (_fmt $d.PrevPrivada), $prevLim)
    Write-Output ("  Pensao Judicial:       R`$ {0,15}" -f (_fmt $d.PensaoJudicial))
    Write-Output ("  TOTAL DEDUCOES:        R`$ {0,15}" -f (_fmt $compl.TotalDeducoes))
    Write-Output ("  Base de calculo:       R`$ {0,15}" -f (_fmt $compl.BaseCalculo))
    Write-Output ("  IR devido (tabela):    R`$ {0,15}" -f (_fmt $compl.IRDevido))
    $complSinal = if ($compl.IRFinal -ge 0) { 'A PAGAR  ' } else { 'A RESTITUIR' }
    Write-Output ("  IR FINAL ($complSinal): R`$ {0,15}" -f (_fmt ([Math]::Abs($compl.IRFinal))))
    Write-Output ""

    # Decisao
    if ($simpl.IRFinal -lt $compl.IRFinal) {
        $melhor = 'Simplificado'
        $diff = $compl.IRFinal - $simpl.IRFinal
        $codigo = '2'
    } else {
        $melhor = 'Completo'
        $diff = $simpl.IRFinal - $compl.IRFinal
        $codigo = '1'
    }
    Write-Output ("RECOMENDACAO: {0} (economia de R`$ {1})" -f $melhor, (_fmt $diff))
    Write-Output ("  Atributo XML: tipoDeclaracao=`"$codigo`"")
    Write-Output ("  Estado atual: tipoDeclaracao=`"$($rend.TipoDeclaracao)`"")

    return [ordered]@{
        Rendimentos = $rend
        Simplificado = $simpl
        Completo = $compl
        Recomendado = $melhor
        CodigoXml = $codigo
        EconomiaVsOutro = [Math]::Round($diff, 2)
        PrecisaTrocar = ($rend.TipoDeclaracao -ne $codigo)
    }
}

function Set-TipoDeclaracao {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][ValidateSet('1','2')][string]$Tipo
    )
    # tipoDeclaracao esta na raiz <classe> ou em <contribuinte> - verificar
    if ($Content -match 'tipoDeclaracao="[12]"') {
        return ($Content -replace 'tipoDeclaracao="[12]"', "tipoDeclaracao=`"$Tipo`"")
    }
    Write-Warning "Atributo tipoDeclaracao nao encontrado no XML. Verificar localizacao."
    return $Content
}
