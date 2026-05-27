# Renda Variável — Apuração para IRPF

## Categorias e tributação

| Categoria | Isenção | Alíquota | Compensação prejuízos |
|---|---|---|---|
| **Ações comuns** (mercado à vista) | R$ 20.000/mês de vendas | 15% sobre lucro | Só ações comuns |
| **Day-trade** (ações) | Sem isenção | 20% sobre lucro | Só day-trade |
| **FII** (Fundos Imobiliários) | Sem isenção | 20% sobre lucro | Só FII |
| **ETF Renda Variável** (BOVA11, IVVB11, etc.) | Sem isenção | 15% sobre lucro | Só ETF RV |
| **ETF Renda Fixa** | Sem isenção | 15-25% conforme prazo | Tributado na fonte |
| **BDR** | Sem isenção | 15% sobre lucro | Mesma categoria de ação |
| **Ouro** (ativo financeiro) | Sem isenção | 15% sobre lucro | — |

## DARFs

- **Código 6015**: Ganhos Líquidos em Operações em Bolsa (todas as categorias acima)
- **Vencimento**: último dia útil do mês seguinte ao da apuração
- **Multa**: 0,33%/dia até max 20%
- **Juros**: SELIC acumulada do mês seguinte ao venc. + 1% no mês do pagamento

## Algoritmo de apuração

### 1. Calcular preço médio (PM) consolidado

Para cada ticker, processar TODOS os trades cronologicamente:

```
PM_running = 0
qty_running = 0
total_cost = 0

para cada trade:
  se COMPRA:
    total_cost += valor_da_compra
    qty_running += qtd_comprada
    PM_running = total_cost / qty_running
  
  se VENDA:
    custo_da_venda = PM_running * qtd_vendida
    lucro = valor_recebido - custo_da_venda
    total_cost -= custo_da_venda
    qty_running -= qtd_vendida
    # PM_running permanece o mesmo
    # Se qty_running == 0, resetar PM_running e total_cost
```

### 2. Para cada VENDA no ano de apuração, computar lucro

```
lucro_unitario = preço_venda - PM_no_momento_da_venda
lucro_total = lucro_unitario * qtd_vendida
```

### 3. Categorizar cada ticker

**Heurística**:
- Tickers terminados em `3, 4, 5, 6`: ações ordinárias/preferenciais
- Tickers terminados em `11`: pode ser FII, ETF, ou Unit
- Tickers conhecidos como ETF: `IVVB11, SMAL11, BOVA11, XINA11, BBSD11, DIVO11, ECOO11, ISUS11`
- Tickers terminados em `F`: fracionário (mesma categoria do ticker principal)

Manter lista de exceções conforme aparecerem.

### 4. Agregar por mês × categoria

```
para cada mês de 1 a 12:
  para cada categoria (Ação, FII, ETF):
    vendas_mes = soma dos valores das vendas
    ganho_mes = soma dos lucros das vendas
```

### 5. Aplicar regras de tributação

```
# Ações comuns
se vendas_mes <= 20000 (Ação):
    IR = 0  # isento, prejuízo NÃO pode ser usado
senão se ganho_mes > 0:
    base = max(0, ganho_mes - prejuizo_acumulado_acao)
    prejuizo_acumulado_acao = max(0, prejuizo_acumulado_acao - ganho_mes)
    IR = base * 0.15
senão (prejuízo):
    prejuizo_acumulado_acao += |ganho_mes|
    IR = 0

# FII
se ganho_mes > 0:
    base = max(0, ganho_mes - prejuizo_acumulado_fii)
    prejuizo_acumulado_fii = max(0, prejuizo_acumulado_fii - ganho_mes)
    IR = base * 0.20
senão (prejuízo):
    prejuizo_acumulado_fii += |ganho_mes|
    IR = 0

# ETF
similar a FII, alíquota 0.15
```

### 6. IRRF "dedo-duro" retido na fonte

- **Ações comuns** (mercado à vista, vendas > R$ 20.000/mês): 0,005% sobre valor da venda
- **Day-trade**: 1% sobre lucro
- **FII**: 0,005% sobre valor da venda (sempre)
- **ETF**: 0,005% sobre valor da venda (sempre)

Esses valores são informados na ficha Renda Variável e DEDUZIDOS do IR devido. Geralmente são centavos, mas devem ser declarados.

## Onde lançar no PGD

Ficha **Renda Variável** → submenu para cada categoria:
- Operações Comuns / Day-Trade
- Fundos de Investimentos Imobiliários (FII)
- ETF Renda Variável

Para cada mês, preencher:
- Resultado líquido (lucro ou prejuízo) do mês
- IRRF retido no mês
- IR a pagar (calculado automaticamente)
- Compensação de prejuízos anteriores
- IR pago (DARF) — informar número/data se já pagou

## Eventos corporativos (NÃO capturados em "Negociações" B3)

Estes mudam quantidade/preço sem aparecer como trade:

| Evento | Efeito | Tratamento PM |
|---|---|---|
| **Bonificação em ações** | +qty, PM diminui proporcionalmente OU PM com valor informado pelo emissor | Verificar fato relevante da empresa |
| **Desdobramento (split)** | qty multiplicada, PM dividido | PM ajustado |
| **Agrupamento (inplit)** | qty dividida, PM multiplicado | PM ajustado |
| **Cisão / Spin-off** | recebe ações de empresa nova | Valor reportado nas atas/fatos relevantes |
| **Subscrição com direito** | direito a comprar mais — se exercer, vai como compra |
| **Restituição de capital** | reduz PM (devolve parte do investido) |
| **Amortização** (FII) | reduz valor do bem em B&D, NÃO afeta PM normalmente |

**Como tratar quando dados B3 mostram divergência**:
- Posição B3 mostra qty diferente do que trades computam → provável evento corporativo
- Marcar ticker como "Match=False"
- PM estimado:
  - Usar preço de fechamento na data 31/12 como proxy (não ideal mas razoável)
  - Ou pedir ao usuário o PM correto (de plataforma como Status Invest, Kinvo, MyProfit)

## Patterns identificados em sessões anteriores

### Vendas que zeram posição
Se ticker vendido totalmente em ano X mas não tinha sido declarado em ano-1, é possivelmente:
- Posição comprada e vendida no MESMO ano X → não precisa em Bens e Direitos
- Posição que veio de bonificação intermediária → trabalho de reconstituição

### FIIs com amortização
Amortizações reduzem o valor do bem em Bens e Direitos, mas o PM (custo unitário) geralmente NÃO muda. A posição em qty pode ficar igual mas valor cai.

### Tesouro Direto
- Declarar pelo valor de **aplicação** (custo histórico), NÃO valor de mercado
- B3 pode mostrar tanto "Valor Aplicado" (correto) quanto "Valor Atualizado MTM" (NÃO é o que vai no IR)

### CDB / RDB / LCI / LCA
- Declarar pelo valor **histórico** (valor aplicado)
- LCI/LCA são isentos → cód 12 em rendimentos isentos
- CDB tributado → cód 06 em rendimentos trib. exclusiva

## Documentação adicional

- Receita Federal — [Perguntão IR](https://www.gov.br/receitafederal/pt-br/assuntos/meu-imposto-de-renda/perguntao)
- Manual da DIRPF do ano (geralmente em PDF no portal)
- B3 — [Área do Investidor](https://www.investidor.b3.com.br)
- App da B3 / Canal Eletrônico do Investidor
