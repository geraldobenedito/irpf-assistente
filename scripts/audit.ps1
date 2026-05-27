# Auditoria de deducoes - identifica oportunidades de restituicao
#
# Requer carregamento previo de templates.ps1 e modelo-calc.ps1
#
# Uso:
#   Invoke-AuditoriaDeducoes -XmlPath $xml -Ano 2026
#
# Saida: hashtable com gaps e economia estimada por categoria, mais relatorio formatado.

# Helper: obter aliquota marginal pela renda
function Get-AliquotaMarginal {
    [CmdletBinding()]
    param([decimal]$RendaTributavel, [int]$Ano = 2026)
    $tabela = Get-TabelaProgressiva -Ano $Ano
    foreach ($faixa in $tabela) {
        if ($RendaTributavel -le $faixa.Limite) {
            return [decimal]$faixa.Aliquota
        }
    }
    return [decimal]0.275
}

function Invoke-AuditoriaDeducoes {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$XmlPath,
        [int]$Ano = 2026
    )

    $rend = Get-RendimentosFromXml -XmlPath $XmlPath
    $lim = Get-LimitesAno -Ano $Ano
    $aliqMarg = Get-AliquotaMarginal -RendaTributavel ([decimal]$rend.RendimentosTributaveisTotal) -Ano $Ano

    # Calcular IR pelo modelo Completo (para limites de 1% / 6%)
    $compl = Compute-IRCompleto -Rend $rend -Ano $Ano
    $irDevido = [decimal]$compl.IRDevido

    $gaps = @()

    # ============ DA BASE DE CALCULO ============

    # PGBL (limite 12% renda)
    $pgblLimite = [decimal]$rend.RendimentosTributaveisTotal * [decimal]$lim.PgblPctMax
    $pgblAtual = [decimal]$rend.PagamentoPrevPrivada
    $pgblGap = [Math]::Max(0, $pgblLimite - $pgblAtual)
    $gaps += [PSCustomObject]@{
        Categoria = "PGBL/FUNPRESP/FAPI (Pagamento cod 36/37/38)"
        Tipo = "DA BASE"
        Limite = $pgblLimite
        Atual = $pgblAtual
        Gap = $pgblGap
        EconomiaMax = [Math]::Round($pgblGap * $aliqMarg, 2)
        Obs = "Limite: 12% da renda. Precisa contribuir a previdencia oficial."
    }

    # Educacao titular
    $educLimTitular = [decimal]$lim.DeducaoEducacaoPorPessoa
    # Atual: nao sabemos quanto e titular vs dependente diretamente; trato agregado
    # Para simplicidade trato gap por pessoa
    $educAtualTotal = [decimal]$rend.PagamentoEducacao
    $educLimTotal = (1 + [decimal]$rend.NumeroDependentes) * $educLimTitular
    $educGap = [Math]::Max(0, $educLimTotal - $educAtualTotal)
    $gaps += [PSCustomObject]@{
        Categoria = "Educacao (titular + $($rend.NumeroDependentes) dependentes)"
        Tipo = "DA BASE"
        Limite = $educLimTotal
        Atual = $educAtualTotal
        Gap = $educGap
        EconomiaMax = [Math]::Round($educGap * $aliqMarg, 2)
        Obs = "Limite R`$ $($lim.DeducaoEducacaoPorPessoa) por pessoa. Apenas instituicao formal."
    }

    # Saude (sem limite)
    $gaps += [PSCustomObject]@{
        Categoria = "Saude (manual - sem limite)"
        Tipo = "DA BASE"
        Limite = [decimal]::MaxValue
        Atual = [decimal]$rend.PagamentoSaude
        Gap = [decimal]::MaxValue
        EconomiaMax = -1  # nao calculavel
        Obs = "Sem limite. Verificar DMED e informes de planos de saude para identificar gaps."
    }

    # Pensao judicial (sem limite mas precisa decisao judicial)
    $gaps += [PSCustomObject]@{
        Categoria = "Pensao alimenticia judicial (Pagamento cod 30/31/33/34)"
        Tipo = "DA BASE"
        Limite = [decimal]::MaxValue
        Atual = [decimal]$rend.PagamentoPensaoJudicial
        Gap = -1
        EconomiaMax = -1
        Obs = "Sem limite. Precisa decisao judicial ou cartorial homologada."
    }

    # Dependentes (limite por unidade)
    $depLim = [decimal]$rend.NumeroDependentes * [decimal]$lim.DeducaoPorDependente
    # Verifica se ja foi aplicado em rtd.dependentes
    $depAtual = [decimal]$rend.DependentesValor
    $depGap = [Math]::Max(0, $depLim - $depAtual)
    if ($depGap -gt 0) {
        $gaps += [PSCustomObject]@{
            Categoria = "Dependentes ($($rend.NumeroDependentes) x R`$ $($lim.DeducaoPorDependente))"
            Tipo = "DA BASE"
            Limite = $depLim
            Atual = $depAtual
            Gap = $depGap
            EconomiaMax = [Math]::Round($depGap * $aliqMarg, 2)
            Obs = "Aplicado automaticamente no modelo Completo. Se modelo Simplificado escolhido, esta deducao nao se aplica."
        }
    }

    # ============ DIRETAS DO IMPOSTO ============

    # ECA (1% IR)
    $ecaLim = $irDevido * [decimal]0.01
    $gaps += [PSCustomObject]@{
        Categoria = "Doacao ECA - na declaracao"
        Tipo = "DO IMPOSTO"
        Limite = [Math]::Round($ecaLim, 2)
        Atual = 0   # TODO: ler de doacoes/colecaoEstatutoCriancaAdolescente
        Gap = [Math]::Round($ecaLim, 2)
        EconomiaMax = [Math]::Round($ecaLim, 2)
        Obs = "1% do IR devido. Doacao no momento da declaracao para Fundo dos Direitos da Crianca."
    }

    # Estatuto Idoso (1% IR)
    $idosoLim = $irDevido * [decimal]0.01
    $gaps += [PSCustomObject]@{
        Categoria = "Doacao Estatuto do Idoso"
        Tipo = "DO IMPOSTO"
        Limite = [Math]::Round($idosoLim, 2)
        Atual = 0
        Gap = [Math]::Round($idosoLim, 2)
        EconomiaMax = [Math]::Round($idosoLim, 2)
        Obs = "1% do IR devido. Doacao para Fundo dos Direitos do Idoso."
    }

    # PRONAS (1% IR)
    $gaps += [PSCustomObject]@{
        Categoria = "PRONAS (Pessoa com Deficiencia)"
        Tipo = "DO IMPOSTO"
        Limite = [Math]::Round($irDevido * [decimal]0.01, 2)
        Atual = 0
        Gap = [Math]::Round($irDevido * [decimal]0.01, 2)
        EconomiaMax = [Math]::Round($irDevido * [decimal]0.01, 2)
        Obs = "1% do IR devido. Programa de atencao a Pessoa com Deficiencia."
    }

    # PRONON (1% IR)
    $gaps += [PSCustomObject]@{
        Categoria = "PRONON (Oncologia)"
        Tipo = "DO IMPOSTO"
        Limite = [Math]::Round($irDevido * [decimal]0.01, 2)
        Atual = 0
        Gap = [Math]::Round($irDevido * [decimal]0.01, 2)
        EconomiaMax = [Math]::Round($irDevido * [decimal]0.01, 2)
        Obs = "1% do IR devido. Programa de prevencao e combate ao cancer."
    }

    # FUMCAD / Esporte / Cultura (agregado 6% IR)
    $incentLim = $irDevido * [decimal]0.06
    $gaps += [PSCustomObject]@{
        Categoria = "FUMCAD/Esporte/Cultura (agregado)"
        Tipo = "DO IMPOSTO"
        Limite = [Math]::Round($incentLim, 2)
        Atual = 0
        Gap = [Math]::Round($incentLim, 2)
        EconomiaMax = [Math]::Round($incentLim, 2)
        Obs = "Maximo agregado 6% do IR devido entre Lei Rouanet (cultura), Lei do Esporte e FUMCAD/CMDCA."
    }

    return [ordered]@{
        AliquotaMarginal = $aliqMarg
        IRDevidoCompleto = $irDevido
        RendaTributavel = [decimal]$rend.RendimentosTributaveisTotal
        Gaps = $gaps
    }
}

function Show-AuditoriaReport {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Audit)
    $ptBR = [System.Globalization.CultureInfo]::GetCultureInfo("pt-BR")
    function _f($v) {
        if ($v -is [decimal] -and $v -eq [decimal]::MaxValue) { return "sem limite" }
        if ($v -eq -1) { return "(manual)" }
        return ([decimal]$v).ToString("N2", $ptBR)
    }

    Write-Output ""
    Write-Output "==================== AUDITORIA DE DEDUCOES ===================="
    Write-Output ("Renda Tributavel Total: R`$ {0}" -f (_f $Audit.RendaTributavel))
    Write-Output ("Aliquota Marginal:       {0,5:P1}" -f $Audit.AliquotaMarginal)
    Write-Output ("IR Devido (Completo):   R`$ {0}" -f (_f $Audit.IRDevidoCompleto))
    Write-Output ""
    Write-Output "Categoria                                          | Limite          | Atual          | Gap            | Eco Max"
    Write-Output "---------------------------------------------------+-----------------+----------------+----------------+----------------"

    $totalEco = [decimal]0
    foreach ($g in $Audit.Gaps) {
        $catShort = if ($g.Categoria.Length -gt 50) { $g.Categoria.Substring(0,47) + "..." } else { $g.Categoria.PadRight(50) }
        $line = "{0} | {1,15} | {2,14} | {3,14} | {4,14}" -f $catShort, (_f $g.Limite), (_f $g.Atual), (_f $g.Gap), (_f $g.EconomiaMax)
        Write-Output $line
        if ($g.EconomiaMax -is [decimal] -and $g.EconomiaMax -ge 0) {
            $totalEco += $g.EconomiaMax
        }
    }
    Write-Output ""
    Write-Output ("ECONOMIA MAXIMA POTENCIAL (se preencher tudo legal): R`$ {0}" -f (_f $totalEco))
    Write-Output ""
    Write-Output "AVISO ETICO: cada deducao precisa de COMPROVANTE VALIDO."
    Write-Output "Adicionar deducoes sem comprovacao caracteriza sonegacao fiscal (Lei 8.137/90)."
}
