# Auditoria de Deduções — Otimização Legal da Restituição

Este documento descreve o "auditor de oportunidades" do skill: identifica deduções legítimas que o contribuinte poderia estar usando mas não está, e **estima a economia** em IR por cada dedução adicional.

**⚠️ IMPORTANTE**: o skill **lista oportunidades** baseadas em regras legais — NÃO sugere valores específicos. O contribuinte deve ter **comprovantes válidos** para cada dedução declarada. Sonegação fiscal (Lei 8.137/90) é crime.

## Quando aplicar a auditoria

- **Só faz sentido no modelo Completo**. No Simplificado as deduções itemizadas não importam.
- **Após cadastrar tudo o que já tem comprovante**: a auditoria mostra apenas o GAP entre o usado e o limite legal.
- **Antes de transmitir**: última oportunidade de garantir que está aproveitando o máximo.

## Conceitos

### Dedução da base de cálculo vs Dedução direta do imposto

| Tipo | Onde se aplica | Efeito |
|---|---|---|
| **Da base** | Subtrai da renda tributável | Economia = valor × alíquota marginal (até 27,5%) |
| **Do imposto** | Subtrai do IR já calculado | Economia = R$ 1 por R$ 1 (mais valioso) |

A maioria das deduções é "da base". As doações incentivadas são "do imposto".

### Alíquota marginal

A alíquota da última faixa em que sua renda está. Em 2026:
- até R$ 26.963: 0% (sem economia)
- até R$ 33.919: 7,5%
- até R$ 45.012: 15%
- até R$ 55.976: 22,5%
- acima: **27,5%**

A economia de uma dedução da base é até `valor × alíquota marginal`. Renda alta = economia maior por dedução.

## Checklist de deduções que o auditor verifica

### 🔵 Deduções DA BASE DE CÁLCULO (modelo Completo)

#### 1. Contribuição Previdenciária Oficial (INSS)
- **Limite**: sem limite
- **Onde detectar gap**: `<rendPJ>` traz `totaisContribuicaoPrevOficial`. Para autônomos, há contribuição direta paga separadamente que pode não estar cadastrada
- **Documentação**: GPS pagas (autônomo) ou desconto em folha (CLT)

#### 2. Contribuição à Previdência Privada (PGBL/FAPI/FUNPRESP)
- **Limite**: **12% da renda bruta tributável**
- **Categoria**: Pagamentos código 36 (PGBL), 37 (FUNPRESP), 38 (FAPI)
- **Onde detectar gap**: `12% × rendimentos_tributáveis` vs `<pagamentos>` cod 36+37+38
- **Documentação**: informe anual da seguradora
- **Importante**: **VGBL não é dedutível**. Só PGBL (que é tributado na saída).

#### 3. Dependentes
- **Limite**: R$ 2.275,08/ano por dependente
- **Categoria**: ficha `<dependentes>`
- **Onde detectar gap**: número atual × R$ 2.275,08 vs deduções já aplicadas
- **Quem pode ser dependente**: ver `tabelas-codigos.md` "Tipos de Dependente"
- **Documentação**: CPF + comprovante de filiação/casamento/tutela
- **Pegadinha**: dependente também precisa ter rendimentos declarados juntos (filho com salário entra)

#### 4. Despesas com Educação
- **Limite**: R$ 3.561,50/pessoa (titular + cada dependente)
- **Categoria**: Pagamentos códigos 01 (Brasil) ou 02 (exterior)
- **Onde detectar gap**: `(1 + N_dependentes) × R$ 3.561,50` vs `<pagamentos>` cod 01+02
- **O que cabe**: pré-escola, fundamental, médio, superior, pós-graduação stricto sensu (mestrado/doutorado), MBA, técnico
- **O que NÃO cabe**: cursos livres, idiomas, material escolar, transporte, uniforme
- **Documentação**: boleto/nota fiscal anual com CNPJ da instituição

#### 5. Despesas Médicas
- **Limite**: sem limite
- **Categoria**: Pagamentos códigos 09-22, 26
- **Onde detectar gap**: comparar com **DMED** (informe da Receita) e informes de planos de saúde
- **O que cabe**: médicos, dentistas, psicólogos, fisioterapeutas, terapeutas ocupacionais, fonoaudiólogos, hospitais, clínicas, laboratórios, planos de saúde, aparelhos ortopédicos, próteses, óculos
- **O que NÃO cabe**: medicamentos (exceto em conta hospitalar), passagens para tratamento, despesas estéticas sem indicação médica
- **Pegadinha**: reembolso do plano de saúde reduz o dedutível (`parcelaNaoDedutivel`)
- **Documentação**: recibo com CPF/CNPJ do profissional + nome do paciente + valor + data

#### 6. Pensão Alimentícia Judicial
- **Limite**: sem limite
- **Categoria**: Pagamentos códigos 30, 31, 33, 34
- **Requisitos**: decisão judicial OU acordo cartorial homologado
- **Onde detectar gap**: pagamentos efetivos (extratos bancários) vs cadastrado
- **Documentação**: decisão judicial + comprovantes mensais
- **Pegadinha**: pensão informal/acordo verbal NÃO é dedutível

#### 7. Livro-Caixa (autônomos)
- **Limite**: sem limite (até o valor da receita)
- **Categoria**: ficha `<atividade-autonomo>` ou similar
- **Quem pode usar**: profissionais autônomos (médicos consultório próprio, advogados, dentistas, etc.)
- **O que cabe**: aluguel do consultório, telefone, material, secretária, IPTU proporcional, etc.
- **Documentação**: livro-caixa com lançamentos diários

### 🟢 Deduções DIRETAS DO IMPOSTO (incentivos fiscais)

Estas reduzem o IR devido **R$ por R$**, depois do cálculo pela tabela.

#### 8. Doação ECA (Estatuto da Criança e do Adolescente)
- **Limite**: 1% do IR devido
- **Onde declarar**: ficha "Doações Diretamente na Declaração"
- **Beneficiários**: Fundo Municipal/Estadual/Nacional dos Direitos da Criança e do Adolescente
- **Atenção**: doação feita NA declaração (no momento de declarar), não durante o ano

#### 9. Doação Estatuto do Idoso
- **Limite**: 1% do IR devido
- **Beneficiários**: Fundo Municipal/Estadual/Nacional dos Direitos do Idoso

#### 10. FUMCAD / CMDCA (doação feita durante o ano)
- **Limite**: 3% do IR devido (mas o agregado com Esporte/Cultura é 6%)
- **Diferença vs ECA**: FUMCAD é doação durante o ano-base; ECA é doação na hora de declarar

#### 11. Lei Rouanet (Cultura)
- **Limite**: 6% do IR devido (em conjunto com Esporte)
- **Beneficiários**: projetos culturais aprovados pelo MinC

#### 12. Lei do Esporte
- **Limite**: 6% do IR devido (em conjunto com Cultura)
- **Beneficiários**: projetos esportivos aprovados pelo Ministério do Esporte

#### 13. PRONAS (Pessoa com Deficiência)
- **Limite**: 1% do IR devido
- **Beneficiários**: programas de atenção à saúde da pessoa com deficiência

#### 14. PRONON (Oncologia)
- **Limite**: 1% do IR devido
- **Beneficiários**: programas de prevenção e combate ao câncer

### Limite agregado de incentivos

**MÁXIMO 6% do IR devido** total entre ECA + Idoso + Esporte + Cultura + PRONAS + PRONON + FUMCAD.

## Algoritmo do auditor

```
input: estado atual da declaracao (XML lido)

1. Get-RendimentosFromXml → totais consolidados
2. Aliquota_marginal = obter_pela_renda_total()

3. PARA CADA dedução acima:
   limite_legal = calcular_limite(dedução, dados_do_xml)
   valor_atual = ler_do_xml(dedução)
   gap = max(0, limite_legal - valor_atual)
   se dedução é "da base":
       economia_max = gap * aliquota_marginal
   senão (direta do imposto):
       economia_max = gap  # R$ por R$

4. SAÍDA: tabela ordenada por economia_max DESC
   Categoria | Limite legal | Decl atual | Gap | Economia se preencher
```

## Saída esperada

```
=== AUDITORIA DE DEDUÇÕES ===
Alíquota marginal estimada: 27,5%

DA BASE DE CÁLCULO (economia ≤ valor × 27,5%)

Categoria              | Limite legal      | Decl atual | Gap          | Eco IR máx
PGBL                   | R$ 50.202,61 (12%)| R$ 0,00    | R$ 50.202,61 | R$ 13.805,72
Saúde                  | sem limite        | R$ 3.300   | (manual)     | até 27,5% do gap
Educação titular       | R$ 3.561,50       | R$ 0,00    | R$ 3.561,50  | R$ 979,41
Educação dep. (1)      | R$ 3.561,50       | R$ 0,00    | R$ 3.561,50  | R$ 979,41
Pensão judicial        | sem limite        | R$ 0,00    | (manual)     | 27,5% do gap
Livro-caixa            | sem limite        | R$ 0,00    | (manual)     | 27,5% do gap

DIRETAS DO IMPOSTO (economia = gap)

Categoria              | Limite legal      | Decl atual | Gap          | Eco IR
ECA na declaração      | 1% IR = R$ 995,86 | R$ 0,00    | R$ 995,86    | R$ 995,86
Estatuto Idoso         | 1% IR = R$ 995,86 | R$ 0,00    | R$ 995,86    | R$ 995,86
PRONAS                 | 1% IR = R$ 995,86 | R$ 0,00    | R$ 995,86    | R$ 995,86
PRONON                 | 1% IR = R$ 995,86 | R$ 0,00    | R$ 995,86    | R$ 995,86
FUMCAD/Esporte/Cultura | 6% IR (agregado)  | R$ 0,00    | R$ 5.975,19  | R$ 5.975,19

ECONOMIA MÁXIMA POTENCIAL (se preencher tudo): R$ 30.701,02
ECONOMIA REALISTA (apenas o que vc PODE comprovar): você decide
```

## Princípios éticos

1. **Não sugerir valores específicos** — apenas listar gaps e limites
2. **Avisar sobre comprovação** — cada dedução precisa de documentação
3. **Não rebater limites** — se gap = 0, NÃO sugerir nada
4. **Linkar para a documentação oficial** — usuário pode verificar a regra
5. **Encorajar consulta a contador** em casos complexos (autônomo com livro-caixa, exterior, espólio)

## Referências legais

- Lei 9.250/95 — Lei do IR
- Lei 9.532/97 art. 81-82 — Incentivos fiscais
- Lei 11.438/2006 — Lei do Esporte
- Lei 8.069/90 — Estatuto da Criança (ECA)
- Lei 10.741/2003 — Estatuto do Idoso
- Lei 12.715/2012 — PRONAS / PRONON
- IN RFB 2.312/2026 — Regras IRPF 2026
