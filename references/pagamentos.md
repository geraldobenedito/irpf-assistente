# Pagamentos Efetuados (Despesas Médicas, Educação, Pensão, Previdência)

Ficha **Pagamentos Efetuados** do IRPF — onde se lançam:
- 🏥 Despesas médicas e de saúde (sem limite de dedução)
- 📚 Educação (com limite por pessoa, R$ 3.561,50 em 2026)
- 💔 Pensão alimentícia judicial (sem limite)
- 💰 Previdência privada/PGBL/FAPI/FUNPRESP (12% da renda)
- 🏠 Aluguéis pagos (informativo, não dedutível)
- 👩‍⚖️ Honorários advocatícios (informativo)
- 👷 Contribuição patronal empregada doméstica

## Schema XML do item Pagamento

Descoberto em `serpro/ppgd/irpf/negocio/pagamentos/Pagamento.class`:

```xml
<item codigo="21"
      contribuicaoEntePatrocinador="0,00"
      cpfAlimentando="   .   .   -  "
      cpfDependente="   .   .   -  "
      dependenteOuAlimentando=""
      descricao=""
      indice="0"
      niBeneficiario="27.138.508/0001-07"
      nitEmpregadoDomestico=""
      nomeBeneficiario="AC SAUDE LIMITADA EPP"
      pais=""
      parcelaNaoDedutivel="0,00"
      tipo="T"
      valorPago="2.300,00"
      xmlns="http://www.receita.fazenda.gov.br/declaracao"/>
```

### Atributos

| Atributo | Tipo | Obrigatório | Descrição |
|---|---|---|---|
| `codigo` | string (2 dígitos) | ✅ | Tipo de pagamento (ver tabela abaixo) |
| `tipo` | char | ✅ | `T` titular, `D` dependente, `A` alimentando |
| `nomeBeneficiario` | string (60 chars) | ✅ | Nome do prestador (médico, escola, etc.) |
| `niBeneficiario` | string | ✅ | CPF ou CNPJ do prestador, formato `XXX.XXX.XXX-XX` ou `XX.XXX.XXX/XXXX-XX` |
| `valorPago` | decimal pt-BR | ✅ | Valor total pago no ano |
| `parcelaNaoDedutivel` | decimal | – | Reembolso recebido (plano saúde, seguro) — reduz dedução |
| `dependenteOuAlimentando` | string (60) | condicional | Nome do dependente/alimentando se `tipo != T` |
| `cpfDependente` | CPF | condicional | CPF do dependente (se `tipo = D`) |
| `cpfAlimentando` | CPF | condicional | CPF do alimentando (se `tipo = A`) |
| `descricao` | string (60) | – | Descrição livre |
| `pais` | código | condicional | Apenas para pagamentos no exterior |
| `contribuicaoEntePatrocinador` | decimal | condicional | Apenas para FUNPRESP (cód 37) |
| `nitEmpregadoDomestico` | string | condicional | Apenas para contribuição patronal (cód 50) |
| `indice` | string | ✅ | Único na coleção, começa em `0` (sem leading zeros como em `<bens>`) |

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
  <item .../>
</pagamentos>
```

**Totais a manter sincronizados após qualquer edit:**
- `totalDespesasMedicas` — soma de `valorPago - parcelaNaoDedutivel` para códigos 09–22, 26
- `totalDeducoesInstrucao` — soma para códigos 01, 02 (limitada a R$ 3.561,50/pessoa)
- `totalPensao` — soma para 30, 31, 33, 34
- `totalContribuicaoPreviPrivada` — soma para 36 (limitada a 12% da renda)
- `totalContribuicaoFunpresp` — soma para 37
- `totalContribEmpregadoDomestico` — soma para 50
- `ultimoIndiceGerado` — maior `indice` em uso (string)

## Tabela completa de códigos

### Despesas dedutíveis (saúde — sem limite, deduzidas no modelo Completo)

| Código | Descrição |
|---|---|
| **09** | Fonoaudiólogo (Brasil) |
| **10** | Médico (Brasil) |
| **11** | Dentista (Brasil) |
| **12** | Psicólogo (Brasil) |
| **13** | Fisioterapeuta (Brasil) |
| **14** | Terapeuta ocupacional (Brasil) |
| **15** | Médico (exterior) |
| **16** | Dentista (exterior) |
| **17** | Psicólogo (exterior) |
| **18** | Fisioterapeuta (exterior) |
| **19** | Terapeuta ocupacional (exterior) |
| **20** | Fonoaudiólogo (exterior) |
| **21** | Hospital, clínica, laboratório (Brasil) |
| **22** | Hospital, clínica, laboratório (exterior) |
| **26** | Plano de saúde (Brasil) |

### Educação (limitada a R$ 3.561,50/pessoa em 2026)

| Código | Descrição |
|---|---|
| **01** | Instrução (Brasil) — pré-escola, fundamental, médio, superior, pós, técnico |
| **02** | Instrução (exterior) |

### Pensão e previdência

| Código | Descrição | Dedutível? |
|---|---|---|
| **30** | Pensão alimentícia judicial (Brasil) | ✅ Sem limite |
| **31** | Pensão alimentícia judicial (exterior) | ✅ |
| **33** | Pensão divórcio cartorial (Brasil) | ✅ |
| **34** | Pensão divórcio cartorial (exterior) | ✅ |
| **36** | Previdência privada / PGBL | ✅ Até 12% da renda bruta tributável |
| **37** | FUNPRESP (servidor público) | ✅ |
| **38** | FAPI — Fundo de Aposentadoria Programada Individual | ⚠️ Tratamento especial |
| **50** | Contribuição patronal empregada doméstica | ❌ Não mais dedutível desde 2019 (mantido informativo) |

### Outros (informativos, não dedutíveis)

| Código | Descrição |
|---|---|
| **60** | Honorários advocatícios |
| **61** | Honorários advocatícios trabalhistas |
| **62** | Honorários advocatícios honorários sucumbenciais |
| **66** | Outros profissionais liberais (engenheiro, contador, etc.) |
| **70** | Aluguéis pagos |
| **71** | Pagamento a administrador de imóvel |
| **72** | Comissão de corretor de imóveis |
| **76** | Arrendamento rural |
| **99** | Outros pagamentos |

## Regras importantes

### 1. Despesas médicas

- **Sem limite de dedução**, MAS:
  - Devem ter recibo/nota fiscal com CPF/CNPJ do prestador e nome do paciente
  - Despesas reembolsadas (plano de saúde, seguro) NÃO são dedutíveis — informar em `parcelaNaoDedutivel`
  - Dedução = `valorPago - parcelaNaoDedutivel`
- **Despesas com cônjuge/dependentes** entram normalmente, identificando o dependente
- **Procedimentos estéticos** SÃO dedutíveis se ligados a saúde/reabilitação (cirurgia plástica reparadora, ortodontia, etc.)
- **Medicamentos** NÃO são dedutíveis (exceto se incluídos em conta hospitalar)
- **Aparelhos ortopédicos, próteses, óculos, lentes** SÃO dedutíveis (código 21 ou 26 dependendo)

### 2. Educação

- Limite R$ 3.561,50/pessoa em 2026 (titular + cada dependente, separadamente)
- O que pode: mensalidades de pré-escola, fundamental, médio, superior, pós, técnico
- O que NÃO pode: cursos livres, idiomas, material didático, transporte escolar, uniforme, EAD avulso
- Inclui graduação, pós-graduação stricto sensu (mestrado, doutorado), MBA (lato sensu)

### 3. Pensão alimentícia

- **Apenas judicial ou cartorial homologada** (decisão judicial ou acordo formal)
- Pensão informal (acordo verbal entre as partes) NÃO é dedutível
- Indicar o alimentando em `dependenteOuAlimentando` + `cpfAlimentando`
- O alimentando entra como rendimento isento dele (não do pagador)

### 4. Previdência

- **PGBL**: dedutível até 12% da renda bruta tributável (cód 36)
- **VGBL**: NÃO é dedutível (vai como Bens e Direitos em VGBL, grupo 99/06)
- **FUNPRESP**: servidores públicos (cód 37)
- **Previdência oficial complementar** (RPC): tratamento similar a PGBL

## Como cruzar com informes

### Informe DMED (Receita Federal)

A Receita recebe via DMED dos planos de saúde e operadoras. Comparar:
- Lista de eventos / sinistros pagos
- Valor total declarado pelo prestador

Geralmente disponível no portal e-CAC ou no portal do plano de saúde.

### Informes de planos de saúde (Bradesco, Unimed, etc.)

Cada operadora envia:
- Total pago no ano
- Discriminação por beneficiário (se família)
- Valores reembolsados/coparticipação

### Recibos de profissionais autônomos

Cada profissional (médico, dentista, psicólogo) deve fornecer:
- Recibo com CPF do profissional + nome do paciente
- Valor pago
- Data de cada atendimento

### Escolas e universidades

- Boleto/nota fiscal anual com CNPJ da instituição
- Valor total pago

## Pitfalls específicos

1. **Indice em pagamentos é diferente de bens**: começa em `0`, não em `00001`. Sem leading zeros.
2. **`pais=""`** (vazio) para Brasil, ou código numérico para exterior (105 = Brasil quando precisar explicitar).
3. **`tipo="T"` para titular, "D" dependente, "A" alimentando** — não confundir com tipos de Bem.
4. **xmlns="..."** aparece no item se inserido novo (PGD adiciona automaticamente). Pode incluir ou omitir — PGD tolera os dois.
5. **Despesas médicas com dependente exigem o dependente já cadastrado** na ficha Dependentes (com mesmo CPF).
6. **Despesas com alimentando exigem o alimentando já cadastrado** na ficha Alimentandos.
7. Após adicionar item, o PGD **revalida o limite de educação** (R$ 3.561,50/pessoa) e mostra alerta se exceder.

## Exemplos prontos

### Consulta médica do titular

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

### Plano de saúde com reembolso parcial

```xml
<item codigo="26"
      contribuicaoEntePatrocinador="0,00"
      cpfAlimentando="   .   .   -  "
      cpfDependente="   .   .   -  "
      dependenteOuAlimentando=""
      descricao="Plano familiar 2025"
      indice="1"
      niBeneficiario="92.693.118/0001-60"
      nitEmpregadoDomestico=""
      nomeBeneficiario="BRADESCO SAUDE S/A"
      pais=""
      parcelaNaoDedutivel="2.450,00"
      tipo="T"
      valorPago="14.760,00"/>
```
Dedução efetiva = 14.760 − 2.450 = R$ 12.310,00

### Mensalidade escolar de dependente

```xml
<item codigo="01"
      contribuicaoEntePatrocinador="0,00"
      cpfAlimentando="   .   .   -  "
      cpfDependente="123.456.789-00"
      dependenteOuAlimentando="MARIA DA SILVA SANTOS"
      descricao="Ensino fundamental ano letivo 2025"
      indice="2"
      niBeneficiario="11.222.333/0001-44"
      nitEmpregadoDomestico=""
      nomeBeneficiario="COLEGIO SAO PAULO LTDA"
      pais=""
      parcelaNaoDedutivel="0,00"
      tipo="D"
      valorPago="18.500,00"/>
```
Dedução: limitada a R$ 3.561,50.

### Pensão alimentícia judicial

```xml
<item codigo="30"
      contribuicaoEntePatrocinador="0,00"
      cpfAlimentando="987.654.321-00"
      cpfDependente="   .   .   -  "
      dependenteOuAlimentando="JOAO DA SILVA SANTOS"
      descricao="Pensao judicial processo 12345"
      indice="3"
      niBeneficiario="987.654.321-00"
      nitEmpregadoDomestico=""
      nomeBeneficiario="JOAO DA SILVA SANTOS"
      pais=""
      parcelaNaoDedutivel="0,00"
      tipo="A"
      valorPago="36.000,00"/>
```

### Previdência privada PGBL

```xml
<item codigo="36"
      contribuicaoEntePatrocinador="0,00"
      cpfAlimentando="   .   .   -  "
      cpfDependente="   .   .   -  "
      dependenteOuAlimentando=""
      descricao="PGBL 2025"
      indice="4"
      niBeneficiario="60.746.948/0001-12"
      nitEmpregadoDomestico=""
      nomeBeneficiario="BRADESCO VIDA E PREVIDENCIA S/A"
      pais=""
      parcelaNaoDedutivel="0,00"
      tipo="T"
      valorPago="14.400,00"/>
```
Dedução: limitada a 12% da renda bruta tributável.
