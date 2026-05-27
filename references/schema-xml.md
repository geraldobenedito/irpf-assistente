# Schema XML da Declaração IRPF

Estruturas descobertas via inspeção e descompilação. Pode haver variações entre anos — sempre validar contra o XML atual antes de editar.

## Arquivo principal

`{CPF}-{recibo}.xml` — UTF-8 sem BOM, **uma única linha** (sem newlines).

Raiz:
```xml
<classe xmlns="http://www.receita.fazenda.gov.br/declaracao"
        classeJava="serpro.ppgd.irpf.negocio.DeclaracaoIRPF"
        dataHoraSalvamento="dd/MM/yyyy HH:mm:ss"
        utlimoCPFAutenticado="012.002.096-30">
  <!-- subelementos -->
</classe>
```

## Coleções (`<bens>`, `<dividas>`, `<pagamentos>`, etc.)

Padrão:
```xml
<bens tipoItens="serpro.ppgd.irpf.negocio.bens.Bem"
      totalItens="N"
      totalExercicioAnterior="X"
      totalExercicioAtual="Y"
      ultimoIndiceGerado="00NNN">
  <item .../>
  <item .../>
</bens>
```

**Atributos críticos a manter sincronizados:**
- `totalItens` = contagem de `<item>` filhos
- `ultimoIndiceGerado` = maior `indice` em uso (formato `0NNNN` ou `00NNNN`)
- `totalExercicio*` = soma de `valorExercicio*` dos itens

Coleções vazias podem aparecer como self-closing:
```xml
<dividas tipoItens="..." totalExercicioAnterior="0,00" ... ultimoIndiceGerado=""/>
```

Ao adicionar primeiro item, abrir a tag e fechar com `</dividas>`.

## Item de `<bens>` (Bem)

```xml
<item agencia=""
      areaTotal="0,0"
      atualizadoValorBem=""
      bairro=""
      banco=""
      cep=""
      cidade=""
      codigo="01"
      codigoAltcoin=""
      codigoNegociacao=""
      codigoStablecoin=""
      complemento=""
      conta=""
      cpfBeneficiario="012.002.096-30"
      dataAquisicao="  /  /    "
      discriminacao="..."
      dvConta=""
      grupo="07"
      impostoPagoExterior="0,00"
      impostoPagoExteriorIRRF="0,00"
      indicadorAutoCustodiante="0"
      indicadorBemComUsufruto="0"
      indicadorBemInventariar="0"
      indicadorContaPagamento="0"
      indicadorProprietarioUsufrutuario=""
      indicadorReclassificar="0"
      indice="00007"
      indiceAnterior=""
      logradouro=""
      lucroPrejuizo="0,00"
      matricula=""
      municipio=""
      negociadoBolsa="0"
      niEmpresa="33.520.968/0001-06"
      nomeCartorio=""
      nomeMunicipio=""
      nomePais="105 - Brasil"
      numero=""
      operacao=""
      pais="105"
      registrado="2"
      registroBem=""
      tipo="T"
      uf=""
      unidade="2"
      valorExercicioAnterior="20.191,68"
      valorExercicioAtual="20.191,68"
      valorRecebido="0,00">
  <participacoesInventario
      tipoItens="serpro.ppgd.irpf.negocio.bens.ItemPercentualParticipacaoInventario"
      totalPercentual="0,00"/>
  <proprietariosUsufrutuariosBem
      tipoItens="serpro.ppgd.irpf.negocio.bens.ProprietarioUsufrutuarioBem"/>
</item>
```

**Campos essenciais:**
- `grupo` + `codigo`: tipo do bem (ver `tabelas-codigos.md`)
- `discriminacao`: texto livre (recomendado < 200 chars; alguns campos UI cortam)
- `niEmpresa`: CNPJ do emissor/custodiante (formato `XX.XXX.XXX/XXXX-XX`)
- `valorExercicioAnterior` / `valorExercicioAtual`: formato brasileiro `1.234,56`
- `indice`: UNICO na coleção, 5 dígitos com leading zeros
- `cpfBeneficiario`: CPF do titular
- `pais="105"` e `nomePais="105 - Brasil"`: Brasil
- `registrado="2"`: padrão

**Sub-elementos sempre presentes** (vazios mas obrigatórios):
- `<participacoesInventario>` 
- `<proprietariosUsufrutuariosBem>`

## Item de `<dividas>` (Divida)

Schema simples (5 atributos + indice, sem CNPJ obrigatório):

```xml
<item codigo="12"
      discriminacao="Financiamento imobiliário CEF - Contrato XXX"
      indice="00001"
      valorExercicioAnterior="670.894,44"
      valorExercicioAtual="636.675,69"
      valorPgtoAnual="110.507,61"/>
```

**Limite de discriminação**: 120 chars (verificado em `Divida.java` decompilada).

**Códigos** (ver `tabelas-codigos.md`):
- 11: Estabelecimento bancário comercial
- 12: SFH (Sistema Financeiro de Habitação)
- 13: Outras pessoas jurídicas
- 14: Pessoas físicas
- 16: Outras dívidas

## Rendimentos Tributação Exclusiva

Coleção principal:
```xml
<rendTributacaoExclusiva
    decimoTerceiro="X"
    decimoTerceiroDependentes="0,00"
    ganhosCapital="0,00"
    ganhosCapitalEmEspecie="0,00"
    ganhosCapitalEstrangeira="0,00"
    ganhosLoterica="0,00"
    ganhosRendaVariavel="0,00"
    jurosCapitalProprio="X"
    lei14754="0,00"
    outros="0,00"
    participacaoLucrosResultados="X"
    rendAplicacoes="X"
    rraDependentes="0,00"
    rraTitular="0,00"
    tiposRendimentos="13"
    total="X">
  <rendAplicacoesQuadroAuxiliar
      tipoItens="serpro.ppgd.irpf.negocio.rendIsentos.ItemQuadroTransporteDetalhado"
      totais="X">
    <item cnpjEmpresa="..."
          codBem="00000"
          cpfAlimentante="   .   .   -  "
          cpfBeneficiario="012.002.096-30"
          nomeFonte="..."
          tipoBeneficiario="Titular"
          valor="X"
          valor13Salario="0,00"/>
    <!-- mais items -->
  </rendAplicacoesQuadroAuxiliar>
  <outrosQuadroAuxiliar .../>
  <jurosCapitalProprioQuadroAuxiliar .../>
  <!-- outros sub-quadros -->
</rendTributacaoExclusiva>
```

**Atualizar totais quando adicionar item:**
1. Atributo `totais` do sub-quadro = soma dos itens
2. Atributo correspondente do `<rendTributacaoExclusiva>` (ex: `rendAplicacoes`) = mesmo total
3. Atributo `total` do `<rendTributacaoExclusiva>` = soma de todos sub-atributos

## Rendimentos Isentos

```xml
<rendIsentos
    bensPequenoValorInformado="0,00"
    bolsaEstudos="0,00"
    ganhosLiquidosAcoes="0,00"
    indenizacoes="0,00"
    lucroAlienacao="0,00"
    lucroRecebido="X"        <!-- código 9: dividendos -->
    outros="X"
    parcIsentaAposentadoria="0,00"
    pensao="0,00"
    pensaoAlimenticia="0,00"
    poupanca="X"             <!-- código 12: poupança/LCI/LCA/CRI/CRA -->
    rendSocio="0,00"
    restituicaoImpostoRendaAnosAnteriores="X"
    total="X"
    transferencias="0,00"
    ...>
  <bolsaEstudosQuadroAuxiliar ...>...</bolsaEstudosQuadroAuxiliar>
  <indenizacoesQuadroAuxiliar .../>
  <lucroRecebidoQuadroAuxiliar ...>...</lucroRecebidoQuadroAuxiliar>
  <poupancaQuadroAuxiliar ...>...</poupancaQuadroAuxiliar>
  <!-- outros 10+ sub-quadros -->
</rendIsentos>
```

**Item padrão dos quadros**:
```xml
<item cnpjEmpresa="00.416.968/0001-01"
      codBem="00000"
      cpfAlimentante="   .   .   -  "
      cpfBeneficiario="012.002.096-30"
      nomeFonte="BANCO INTER S.A."
      tipoBeneficiario="Titular"
      valor="130,60"
      valor13Salario="0,00"/>
```

Tipo do item varia por quadro (visível em `tipoItens`):
- `ItemQuadroTransporteDetalhado` — usado em poupanca, rendAplicacoes
- `ItemQuadroRendimentosNI` — indenizacoes, outros
- `ItemQuadroPensaoMolestiaGrave` — pensão
- `ItemQuadroGanhosAcoesOuro` — ganhos líquidos ações
- etc.

## Rendimentos Tributáveis PJ

```xml
<rendPJ totalRendRecebPessoaJuridica="X">
  <colecaoRendPJTitular
      niMaiorFontePagadora="..."
      tipoItens="serpro.ppgd.irpf.negocio.rendpj.RendPJTitular"
      totaisContribuicaoPrevOficial="X"
      totaisDecimoTerceiro="X"
      totaisIRRFDecimoTerceiro="X"
      totaisImpostoRetidoFonte="X"
      totaisOutros="X"
      totaisPensaoAlimenticia="X"
      totaisRendRecebPJ="X"
      totalImpostoRetidoFonte13Sal="X">
    <item cnpjEmpresa="96.534.094/0001-58"
          contribuicaoPrevOficial="X"
          contribuicaoPrevOficial13Sal="0,00"
          decimoTerceiro="X"
          impostoRetidoFonte="X"
          impostoRetidoFonte13Sal="X"
          nomeFonte="ACCENTURE DO BRASIL LTDA"
          outros="0,00"
          pensaoAlimenticia="0,00"
          rendRecebPJ="X"
          tipoBeneficiario="Titular"/>
  </colecaoRendPJTitular>
  <colecaoRendPJDependente .../>
</rendPJ>
```

## Item de `<pagamentos>` (Pagamento)

**Schema completo descoberto** via descompilação de `serpro/ppgd/irpf/negocio/pagamentos/Pagamento.class` (em `lib-modulos/irpf-negocio-declaracao.jar`).

Detalhes completos em [`pagamentos.md`](pagamentos.md) — incluindo todos os 14 atributos, lista de códigos, regras de cada tipo e exemplos prontos para 5 cenários comuns.

Exemplo (consulta médica titular):
```xml
<item codigo="10"
      contribuicaoEntePatrocinador="0,00"
      cpfAlimentando="   .   .   -  "
      cpfDependente="   .   .   -  "
      dependenteOuAlimentando=""
      descricao="Consulta cardiologia"
      indice="0"
      niBeneficiario="123.456.789-00"
      nitEmpregadoDomestico=""
      nomeBeneficiario="DR JOAO DA SILVA"
      pais=""
      parcelaNaoDedutivel="0,00"
      tipo="T"
      valorPago="350,00"/>
```

### Tag coleção `<pagamentos>`

```xml
<pagamentos
    tipoItens="serpro.ppgd.irpf.negocio.pagamentos.Pagamento"
    totalContribEmpregadoDomestico="0,00"
    totalContribuicaoFunpresp="0,00"
    totalContribuicaoPreviPrivada="0,00"
    totalDeducoesInstrucao="0,00"
    totalDespesasMedicas="3.300,00"
    totalPensao="0,00"
    totalPensaoCartoral="0,00"
    ultimoIndiceGerado="1">
  <item .../>
</pagamentos>
```

Use `Compute-PagamentoTotais` (em `scripts/templates.ps1`) para recalcular os 7 totais agregados após cada edit.

**Notas**:
- `indice` em pagamentos é string SEM leading zeros (`"0"`, `"1"`, ...), diferente de bens (`"00001"`).
- `tipo` = T (titular), D (dependente), A (alimentando). Diferente do `tipo` em bens.
- `niBeneficiario` aceita CPF formatado `XXX.XXX.XXX-XX` OU CNPJ `XX.XXX.XXX/XXXX-XX`.

## Item de `<dependentes>`

```xml
<item codigo="03"
      cpfBeneficiario="..."
      dataNascimento="..."
      nome="..."
      tipoDependencia="..."/>
```

## Validação após edição

Sempre, após edit:
```powershell
try { [xml]$content | Out-Null } catch { throw "XML invalido apos edit: $_" }
```

Se passar, OK. Se falhar, mostra erro detalhado de parse.

## Encoding e formatação

- Encoding: **UTF-8 sem BOM**
- Sem newlines (todo em uma linha)
- Valores monetários: formato pt-BR `1.234,56` (ponto = milhar, vírgula = decimal)
- Datas: `dd/MM/yyyy` ou `  /  /    ` se vazio
- CPF: `XXX.XXX.XXX-XX` ou `   .   .   -  ` se vazio
- CNPJ: `XX.XXX.XXX/XXXX-XX`
- Quantidades em índice: 5 dígitos com leading zeros (`00001`, `00057`)

## Padrões anti-bug

❌ **EVITE** PowerShell `-replace` com `${1}` em strings entre aspas duplas — pode interpolar errado e corromper substituições:
```powershell
# RUIM (corrompeu '00001' para '0' em testes):
$content = $content -replace '(<dividas[^>]*?)ultimoIndiceGerado="00001"', '${1}ultimoIndiceGerado="00002"'
```

✅ **PREFIRA** `Substring` + `IndexOf` para edições estruturais:
```powershell
$start = $content.IndexOf('<dividas ')
$end = $content.IndexOf('>', $start) + 1
$oldTag = $content.Substring($start, $end - $start)
$newTag = '<dividas tipoItens="..." ... ultimoIndiceGerado="00002">'
$content = $content.Substring(0, $start) + $newTag + $content.Substring($end)
```

✅ **PREFIRA** `[regex]::Replace` com `${1}` em **single-quoted strings**, mas teste sempre.
