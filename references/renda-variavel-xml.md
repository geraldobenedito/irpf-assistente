# Renda Variável — Schema XML

Schema descoberto via descompilação das classes `serpro.ppgd.irpf.negocio.rendavariavel.*`:
- `RendaVariavel.class` — coleção principal (Operações Comuns + Day-Trade)
- `GanhosLiquidosOuPerdas.class` — mês individual
- `Operacoes.class` — operações por categoria (comuns vs day-trade)
- `FundosInvestimentos.class` — FIIs (estrutura separada)
- `MesFundosInvestimentos.class` — mês de FII

## Duas estruturas separadas

A ficha "Renda Variável" do PGD está dividida em **dois elementos XML distintos**:

| Categoria | XML element | Alíquota |
|---|---|---|
| Operações Comuns (Ações, Mercado à vista) | `<rendaVariavel><operacoesComuns>` | 15% |
| Day-Trade | `<rendaVariavel><operacoesDayTrade>` | 20% |
| **FIIs (Fundos Imobiliários)** | `<fundosInvestimentos>` | 20% |

Cada uma tem 12 sub-elementos (um por mês).

## Schema de `<rendaVariavel>` (Operações Comuns + Day-Trade)

```xml
<rendaVariavel
    totalBaseCalculo="0,00"
    totalIRFonteDayTrade="0,00"
    totalImpostoAPagar="0,00"
    totalImpostoPago="0,00"
    totalImpostoRetidoFonteLei11033="0,00">
  <janeiro
      impostoApagar="0,00"
      impostoPago="0,00"
      impostoRetidoFonteLei11033="0,00"
      impostoRetidoFonteLei11033MesesAnteriores="0,00"
      impostoRetidoFonteLei11033MesesCompensar="0,00"
      irFonteDayTradeAcompensar="0,00"
      irFonteDayTradeMesAtual="0,00"
      irFonteDayTradeMesesAnteriores="0,00"
      totalImpostoDevido="0,00">
    <operacoesComuns
        aliquotaDoImposto="15%"
        baseCalculoImposto="0,00"
        impostoDevido="0,00"
        mercadoFuturoDolar="0,00"
        mercadoFuturoIndices="0,00"
        mercadoFuturoJuros="0,00"
        mercadoFuturoOutros="0,00"
        mercadoOpcoesAcoes="0,00"
        mercadoOpcoesForaDeBolsa="0,00"
        mercadoOpcoesOuro="0,00"
        mercadoOpcoesOutros="0,00"
        mercadoTermoAcoes="0,00"
        mercadoTermoOutros="0,00"
        mercadoVistaAcoes="0,00"
        mercadoVistaForaBolsa="0,00"
        mercadoVistaOuro="0,00"
        prejuizoCompensar="0,00"
        resultadoLiquidoMes="0,00"
        resultadoNegativoMesAnterior="0,00"/>
    <operacoesDayTrade
        aliquotaDoImposto="20%"
        ...mesmos atributos.../>
  </janeiro>
  <fevereiro ... />
  ... (12 meses no total)
</rendaVariavel>
```

### Nomes dos elementos de mês (atenção à grafia)

- `<janeiro>`, `<fevereiro>`, `<marco>` (sem cedilha), `<abril>`, `<maio>`, `<junho>`, `<julho>`, `<agosto>`, `<setembro>`, `<outubro>`, `<novembro>`, `<dezembro>`

### Atributos de `<operacoesComuns>` / `<operacoesDayTrade>`

| Categoria | Atributos |
|---|---|
| **Mercado à Vista** | `mercadoVistaAcoes`, `mercadoVistaOuro`, `mercadoVistaForaBolsa` |
| **Mercado de Opções** | `mercadoOpcoesAcoes`, `mercadoOpcoesOuro`, `mercadoOpcoesForaDeBolsa`, `mercadoOpcoesOutros` |
| **Mercado a Termo** | `mercadoTermoAcoes`, `mercadoTermoOutros` |
| **Mercado Futuro** | `mercadoFuturoDolar`, `mercadoFuturoIndices`, `mercadoFuturoJuros`, `mercadoFuturoOutros` |
| **Cálculos** | `resultadoLiquidoMes`, `resultadoNegativoMesAnterior`, `baseCalculoImposto`, `prejuizoCompensar`, `aliquotaDoImposto`, `impostoDevido` |

**Importante**: para uma venda de ação comum (não day-trade), preencher `mercadoVistaAcoes` em `<operacoesComuns>` do mês correspondente.

### Atributos de cada mês (parent `<janeiro>`, `<fevereiro>`, etc.)

| Atributo | Significado |
|---|---|
| `totalImpostoDevido` | Soma do IR devido (comum + day-trade) |
| `impostoApagar` | IR a pagar no mês (saldo a recolher) |
| `impostoPago` | DARF pago no mês |
| `impostoRetidoFonteLei11033` | IRRF "dedo-duro" do mês (0,005% das operações) |
| `impostoRetidoFonteLei11033MesesAnteriores` | IRRF de meses anteriores (acumulado) |
| `impostoRetidoFonteLei11033MesesCompensar` | IRRF a compensar |
| `irFonteDayTradeMesAtual` | IRRF day-trade do mês (1% sobre lucro) |
| `irFonteDayTradeMesesAnteriores` | IRRF day-trade acumulado |
| `irFonteDayTradeAcompensar` | IRRF day-trade a compensar |

### Atributos da coleção `<rendaVariavel>` (agregados anuais)

- `totalBaseCalculo` — soma das bases de cálculo dos 12 meses
- `totalIRFonteDayTrade` — IRRF day-trade total no ano
- `totalImpostoAPagar` — IR a pagar anual
- `totalImpostoPago` — DARFs pagos no ano
- `totalImpostoRetidoFonteLei11033` — IRRF "dedo-duro" total no ano

## Schema de `<fundosInvestimentos>` (FIIs)

```xml
<fundosInvestimentos
    totalBaseCalcImposto="0,00"
    totalImpostoDevido="0,00"
    totalImpostoPago="0,00"
    totalImpostoRetidoFonteLei11033="0,00">
  <jan
      aliquotaImposto="20,00"
      baseCalcImposto="0,00"
      impostoAPagar="0,00"
      impostoDevido="0,00"
      impostoPago="0,00"
      impostoRetidoCompensar="0,00"
      impostoRetidoFonte="0,00"
      impostoRetidoMesesAnteriores="0,00"
      prejuizoCompensar="0,00"
      resultLiquidoMes="0,00"
      resultNegativoAnterior="0,00"/>
  <fev .../>
  ... (12 meses abreviados: jan, fev, mar, abr, mai, jun, jul, ago, set, out, nov, dez)
</fundosInvestimentos>
```

**Diferenças importantes vs `<rendaVariavel>`**:
- Nomes de mês **abreviados** (`jan`, `fev`, ...) vs por extenso em `<rendaVariavel>` (`janeiro`, `fevereiro`, ...)
- Sem sub-elementos `<operacoes...>` — atributos diretos no mês
- Apenas 1 alíquota (20% fixo para FII)

## Como aplicar lucros/prejuízos no XML

### Lucro de venda de AÇÃO COMUM (não day-trade) em ABRIL

1. Localizar `<rendaVariavel>/<abril>/<operacoesComuns>`
2. Atribuir `mercadoVistaAcoes="667,82"` (valor do lucro do mês — pode ser negativo se prejuízo)
3. **Não calcular** `resultadoLiquidoMes`, `baseCalculoImposto`, `impostoDevido` — o PGD recalcula ao abrir
4. Atualizar totais agregados em `<rendaVariavel>`

### Lucro de FII em AGOSTO

1. Localizar `<fundosInvestimentos>/<ago>`
2. Atribuir `resultLiquidoMes="8072,82"` (valor do lucro)
3. Se houve IRRF retido (0,005% da venda): atribuir `impostoRetidoFonte="X"`
4. Atualizar totais agregados

### Lucro de ETF (não imobiliário) em SETEMBRO

ETFs (IVVB11, SMAL11, BOVA11) entram em `<rendaVariavel>/<setembro>/<operacoesComuns>/mercadoVistaAcoes` (alíquota 15%).

### Lucro de Day-Trade

Em `<rendaVariavel>/<mes>/<operacoesDayTrade>/mercadoVistaAcoes` (ou opções, futuros, etc.) com alíquota 20%.

## Pitfalls específicos do PGD para Renda Variável

1. **PGD recalcula tudo ao abrir**. Atribuir apenas os valores BRUTOS de lucro/prejuízo por categoria do mercado — o PGD calcula resultadoLiquido, base, prejuizo, imposto automaticamente.

2. **Compensação de prejuízos é automática**. Atributo `resultadoNegativoMesAnterior` em janeiro é editável (vem do ano anterior). Nos outros meses é read-only.

3. **IRRF "dedo-duro" (0,005%)**: para operações com vendas > R$ 20.000/mês em ações comuns, ou em qualquer FII. Lançar em `impostoRetidoFonteLei11033`.

4. **DARF pago**: lançar em `impostoPago` do mês correspondente.

5. **Day-Trade tem IRRF próprio** (1% do lucro), separado do dedo-duro.

6. **Após escrita do skill, PGD pode regenerar `<rendaVariavel>` na primeira abertura**: salvar EXPLICITAMENTE (Ctrl+S) após validar visualmente.

## Tabela de equivalência: nossa apuração → atributos do XML

| Categoria (nossa) | Element pai | Atributo |
|---|---|---|
| Ações comuns - mercado à vista | `<rendaVariavel><mes><operacoesComuns>` | `mercadoVistaAcoes` |
| ETF (não FII) | `<rendaVariavel><mes><operacoesComuns>` | `mercadoVistaAcoes` |
| Ouro (ativo financeiro) | `<rendaVariavel><mes><operacoesComuns>` | `mercadoVistaOuro` |
| BDR | `<rendaVariavel><mes><operacoesComuns>` | `mercadoVistaAcoes` (15%) |
| Opções sobre ações | `<rendaVariavel><mes><operacoesComuns>` | `mercadoOpcoesAcoes` |
| Termo de ações | `<rendaVariavel><mes><operacoesComuns>` | `mercadoTermoAcoes` |
| Futuro dólar | `<rendaVariavel><mes><operacoesComuns>` | `mercadoFuturoDolar` |
| Futuro índices | `<rendaVariavel><mes><operacoesComuns>` | `mercadoFuturoIndices` |
| **Day-Trade ações** | `<rendaVariavel><mes><operacoesDayTrade>` | `mercadoVistaAcoes` |
| Day-Trade outros | `<rendaVariavel><mes><operacoesDayTrade>` | atributo correspondente |
| **FII** | `<fundosInvestimentos><mesAbrev>` | `resultLiquidoMes` |

## Importante — limitação atual do skill

O skill **NÃO escreve automaticamente IRRF e DARFs pagos** porque:
- IRRF retido depende de cada venda específica (B3 não exporta consolidado)
- DARFs pagos são informados separadamente pelo contribuinte

Após o skill preencher os valores de lucros/prejuízos, o **usuário deve manualmente preencher no PGD**:
- IRRF retido em cada mês (campo "IR Lei 11.033")
- DARFs efetivamente pagos (campo "Imposto Pago")

O skill foca em **inserir as bases corretas** para que o PGD calcule o resto.
