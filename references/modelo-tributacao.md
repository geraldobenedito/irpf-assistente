# Modelo de Tributação: Simplificado vs Completo

A DIRPF brasileira oferece **dois modelos de cálculo** do IR devido. O PGD calcula ambos automaticamente e apresenta o resultado mais vantajoso, mas o contribuinte **pode escolher manualmente** alterando o atributo `tipoDeclaracao` no XML:

- `tipoDeclaracao="1"` → **Modelo Completo** (com deduções itemizadas)
- `tipoDeclaracao="2"` → **Modelo Simplificado** (desconto único de 20%)

## Quando cada modelo é melhor

| Cenário | Modelo recomendado |
|---|---|
| Tem despesas médicas significativas, dependentes em escola, PGBL, pensão judicial | **Completo** (deduções itemizadas geralmente > 20%) |
| Renda baixa/média, poucos comprovantes, sem dependentes | **Simplificado** (mais simples, sem auditoria) |
| Renda alta sem deduções dedutíveis | **Simplificado** (20% sobre renda alta dá valor alto) |
| Renda alta com muitas deduções comprovadas | **Completo** (deduções podem facilmente superar 20%) |

**Regra de bolso**: se suas deduções itemizadas (saúde + educação + dependente + previdência + pensão) somarem **mais de 20% da renda tributável**, o Completo é melhor.

## Tabela progressiva anual 2026 (ano-base 2025)

Aplicada em AMBOS os modelos (a diferença é só a base de cálculo):

| Base de cálculo anual | Alíquota | Parcela a deduzir |
|---|---|---|
| até R$ 26.963,20 | **0%** (isento) | R$ 0,00 |
| de R$ 26.963,21 até R$ 33.919,80 | 7,5% | R$ 2.022,24 |
| de R$ 33.919,81 até R$ 45.012,60 | 15,0% | R$ 4.566,23 |
| de R$ 45.012,61 até R$ 55.976,16 | 22,5% | R$ 7.942,17 |
| acima de R$ 55.976,16 | 27,5% | R$ 10.740,98 |

**Fórmula**:
```
IR devido = (base_calculo × alíquota_faixa) − parcela_a_deduzir
```

## Modelo Simplificado

**Fórmula**:
```
desconto_simplificado = min(0,20 × rendimentos_tributáveis, R$ 16.754,34)
base_cálculo = rendimentos_tributáveis − desconto_simplificado
IR_devido = aplicar_tabela_progressiva(base_cálculo)
```

**Limite do desconto em 2026**: **R$ 16.754,34** (corresponde a 20% de R$ 83.771,70 — acima disso o desconto fica capado).

**O que substitui**: todas as deduções (dependentes, saúde, educação, previdência, pensão, doações, livro-caixa, contribuição previdenciária oficial).

**O que continua valendo**: 
- Imposto retido na fonte (IRRF) abatido
- Carnê-Leão pago
- IR pago no exterior
- Quotas pagas anteriormente

## Modelo Completo

**Fórmula**:
```
rendimentos_tributáveis_líquidos = rendimentos_tributáveis − contribuição_previdenciária_oficial
deduções = dependentes + educação + saúde + previdência_privada + pensão_judicial + livro_caixa + doações_dedutíveis
base_cálculo = rendimentos_tributáveis_líquidos − deduções
IR_devido = aplicar_tabela_progressiva(base_cálculo)
```

### Limites de deduções 2026

| Dedução | Limite | Observações |
|---|---|---|
| **Dependente** | R$ 2.275,08/ano por dependente | sem limite de número |
| **Educação** | R$ 3.561,50/pessoa/ano | titular + cada dependente, separadamente |
| **Saúde** | **Sem limite** | precisa comprovante (CPF/CNPJ do prestador) |
| **Previdência privada (PGBL/FAPI/FUNPRESP)** | 12% da renda bruta tributável | se contribuir à prev. oficial (INSS) |
| **Pensão alimentícia judicial** | Sem limite | só se judicial/cartorial homologada |
| **Contribuição previdenciária oficial (INSS)** | Sem limite (deduzida da base) | é AUTOMÁTICO — somada pelo PGD |
| **Livro-caixa autônomo** | Sem limite | apenas autônomos, com comprovação |

### Deduções diretas do IMPOSTO DEVIDO (não da base)

Aplicadas **após** o cálculo do IR devido pela tabela:

| Dedução | Limite |
|---|---|
| **ECA — Estatuto da Criança e do Adolescente** | 1% do IR devido |
| **Idoso — Estatuto do Idoso** | 1% do IR devido |
| **Esporte (incentivo)** | 6% do IR devido (em conjunto com outras incentivadas) |
| **Cultura — Lei Rouanet** | 6% do IR devido (junto com Esporte) |
| **PRONAS (Saúde da Pessoa com Deficiência)** | 1% do IR devido |
| **PRONON (Oncologia)** | 1% do IR devido |
| **FUMCAD/CMDCA** | 3% do IR devido |

**Total agregado**: máximo **6% do IR devido** para incentivos culturais/esportivos + máximos individuais para cada um dos outros.

## Atributo `tipoDeclaracao` no XML

Está na tag `<contribuinte>` ou similar. Verificar:

```xml
<classe ... tipoDeclaracao="1" .../>
```
Ou pode estar em uma tag de configuração separada. **Sempre verificar com Grep antes** de editar.

Valores válidos:
- `"1"` Completo
- `"2"` Simplificado

## Algoritmo para decidir e aplicar

```
1. Computar rendimentos_tributáveis (soma de <rendPJ>, <rendPF>, <rendAcm> titular + dependentes)
2. Computar IRRF total retido
3. Computar contribuição_previdenciária_oficial (do <rendPJ>)
4. Computar todas as deduções itemizadas (dependentes, saúde, educação, previdência privada, pensão)

5. Modelo Simplificado:
   desconto = min(0.20 * rendimentos_tributáveis, 16754.34)
   base_simpl = rendimentos_tributáveis - desconto
   ir_simpl = aplicar_tabela(base_simpl)

6. Modelo Completo:
   base_compl = rendimentos_tributáveis - prev_oficial - dependentes - saude - educacao - prev_privada - pensao - livro_caixa
   ir_compl = aplicar_tabela(base_compl)
   ir_compl -= deduções_incentivos_diretos

7. Resultado:
   final_simpl = ir_simpl - irrf_total
   final_compl = ir_compl - irrf_total
   melhor = modelo com final mais NEGATIVO (a restituir) ou menos positivo (a pagar)

8. Atualizar tipoDeclaracao no XML
```

## Saída esperada pelo usuário

```
=== COMPARATIVO MODELOS 2026 ===
Rendimentos tributáveis:    R$ XXX.XXX,XX
IRRF retido:                R$  XX.XXX,XX

MODELO SIMPLIFICADO
  Desconto (20%):           R$  XX.XXX,XX (limitado a R$ 16.754,34? Sim/Não)
  Base de cálculo:          R$ XXX.XXX,XX
  IR devido pela tabela:    R$  XX.XXX,XX
  IR a pagar/restituir:     R$  ±X.XXX,XX

MODELO COMPLETO
  Contrib. prev. oficial:   R$   X.XXX,XX
  Deduções:
    Dependentes (N):        R$   X.XXX,XX
    Saúde:                  R$  XX.XXX,XX
    Educação:               R$   X.XXX,XX (limitado a R$ 3.561,50 × M pessoas)
    Previdência (PGBL):     R$   X.XXX,XX (limitado a 12% rend)
    Pensão judicial:        R$   X.XXX,XX
    TOTAL deduções:         R$  XX.XXX,XX
  Base de cálculo:          R$ XXX.XXX,XX
  IR devido pela tabela:    R$  XX.XXX,XX
  Deduções incentivos:      R$       X,XX
  IR a pagar/restituir:     R$  ±X.XXX,XX

RECOMENDAÇÃO: <MODELO>
Economia vs outro: R$ X.XXX,XX
```

## Pitfalls

1. **Dependente entra no Completo, NÃO no Simplificado** — embora possa "manter" o dependente cadastrado (necessário para algumas validações), o desconto não é aplicado no simplificado.

2. **Previdência oficial (INSS)** é **automaticamente deduzida** em ambos modelos — vem do `contribuicaoPrevOficial` em `<rendPJ>`. Não precisa lançar à parte.

3. **Limite educação é POR PESSOA** — se você gastou R$ 20k com escola da filha, só deduz R$ 3.561,50. Mas pode somar R$ 3.561,50 para o segundo dependente.

4. **PGBL 12%** é calculado sobre a **renda bruta tributável** (antes de qualquer dedução). Inclui salário, aluguéis, autônomo. **Não inclui** rendimentos isentos ou trib. exclusiva.

5. **Doações ECA/Idoso/PRONAS/PRONON/FUMCAD** entram na ficha "Doações Diretamente na Declaração" (não na ficha Pagamentos). Têm limite **agregado** de 6% — se já tem 6% em outra incentivada, novo cadastro não dará dedução adicional.

6. **Após mudar tipoDeclaracao**, o PGD pode recalcular automaticamente os totais. **Validar abrindo o programa** após edit.

## Referências legais

- Lei 9.250/95 art. 8º (deduções permitidas)
- Lei 14.663/2023 (tabela progressiva 2024+)
- Lei 14.973/2024 (ajustes)
- IN RFB 2.312/2026 (regras do exercício)
- Decreto 9.580/2018 (RIR — Regulamento do IR consolidado)
