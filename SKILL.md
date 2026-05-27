---
name: irpf-assistente
description: Valida e ajusta a Declaração de Imposto de Renda Pessoa Física (IRPF Brasil) cruzando informes de bancos/corretoras/B3 com a base de dados local do programa PGD. Identifica inconsistências, apresenta plano de ajustes, executa edições seguras no XML da declaração e regenera o hash de integridade. USE quando o usuário pedir para "processar IRPF", "validar declaração de IR", "comparar informes com declaração IRPF", "ajustar IRPF", "lançar informes na declaração", "completar pré-preenchida", ou mencionar arquivos típicos (informe de rendimentos, posição B3, .DEC, declaração IR). REQUER que o usuário seja titular legítimo da declaração ou tenha autorização explícita para editá-la.
---

# IRPF Assistente

Assistente para validar e ajustar a Declaração de Ajuste Anual do IRPF brasileiro, automatizando o cruzamento entre informes de rendimentos (bancos, corretoras, B3) e a base de dados local do programa PGD (Programa Gerador da Declaração).

## ⚠️ Diretrizes éticas e legais — LER PRIMEIRO

**Antes de qualquer ação, confirme com o usuário:**

1. Ele é o **titular legítimo** da declaração ou tem **autorização explícita** do titular
2. Os ajustes refletem **fatos reais** (não fraude/sonegação)
3. Os arquivos do programa PGD usado pertencem a uma **instalação legítima** da Receita Federal

**Base legal:** Lei 9.609/98 art. 6º IV permite engenharia reversa para fins de interoperabilidade do próprio dado do usuário. NÃO use este skill para:
- Editar declarações de terceiros sem autorização
- Falsificar dados (omitir rendimentos, criar bens inexistentes, inflar deduções)
- Distribuir os arquivos modificados para fins fraudulentos

Se o usuário não puder confirmar autorização ou indicar uso fraudulento, **encerre o atendimento educadamente**.

## Visão geral do workflow

```
Fase 1: Setup & Discovery
   ├─ Detectar versão IRPF instalada (IRPF2025, IRPF2026, etc.)
   ├─ Localizar pasta de dados e arquivos da declaração
   ├─ Verificar PGD NÃO está rodando
   └─ Carregar specs do ano (references/ano-{ano}.md)

Fase 2: Validação inicial
   ├─ Computar hash do XML, comparar com .conf
   ├─ Se bater: algoritmo confirmado para este ano
   └─ Se não bater: tentar descobrir novo algoritmo (Fase 9)

Fase 3: Ingestão de informes
   ├─ Ler PDFs (pdftotext), MDs, XLSX
   ├─ Identificar fonte (banco/corretora/B3)
   └─ Estruturar dados extraídos

Fase 4: Cross-reference
   ├─ Para cada ficha (Bens, Rendimentos, Dívidas, etc.)
   ├─ Comparar informe vs declaração
   └─ Listar inconsistências

Fase 5: Renda Variável (se B3 fornecido)
   ├─ Calcular PM ponderado por ticker
   ├─ Apurar lucro/prejuízo das vendas no ano
   ├─ Computar DARFs devidos por mês × categoria
   └─ Reportar

Fase 6: Apresentar plano
   ├─ Mostrar inconsistências em tabelas
   ├─ Agrupar por ficha
   └─ Solicitar aprovação (use AskUserQuestion para decisões)

Fase 7: Aplicar ajustes
   ├─ BACKUP obrigatório
   ├─ Editar XML
   ├─ Recalcular hash
   └─ Validar XML parseável

Fase 8: Relatório final
   ├─ Resumir mudanças
   ├─ Instruções pós-edição (fechar/abrir PGD, salvar)
   └─ Pendências para o usuário fazer manualmente
```

## Fase 1 — Setup & Discovery

### 1.1 Detectar versão IRPF

```powershell
$rfbDir = "C:\Arquivos de Programas RFB"  # Windows
# Linux/Mac: ~/ProgramasRFB
Get-ChildItem $rfbDir -Directory | Where-Object { $_.Name -match '^IRPF\d{4}$' } | Sort-Object Name -Descending
```

Identifique o **ano da declaração**. Ex: `IRPF2026` = ano-base 2025, exercício 2026.

### 1.2 Carregar specs do ano

Leia `references/ano-{ano}.md` (ex: `ano-2026.md`). Se não existir para o ano detectado:
- Use `WebFetch` para buscar a IN RFB do ano em `https://www.gov.br/receitafederal/`
- Crie o arquivo `ano-{ano}.md` baseado na IN
- Continue

### 1.3 Localizar arquivos da declaração

```
{IRPF_DIR}/aplicacao/dados/
├── iddeclaracoes.xml          (catálogo de declarações)
├── iddeclaracoes.conf         (hash do catálogo)
├── {CPF}/
│   ├── {CPF}-{recibo}.xml     (declaração — recibo "0000000000" = ainda não transmitida)
│   ├── {CPF}-{recibo}.conf    (hash da declaração)
│   └── {CPF}-{recibo}.BKP     (backup da última gravação)
```

Confirme CPF com o usuário se múltiplas declarações.

### 1.4 Verificar PGD fechado

```powershell
$pgd = Get-Process | Where-Object { $_.MainWindowTitle -match 'IRPF' -or ($_.Name -eq 'javaw' -and $_.Path -match 'IRPF') }
if ($pgd) {
    # AVISAR usuário para fechar. NÃO matar processo sem permissão.
}
```

**CRÍTICO**: se o PGD estiver aberto, ele sobrescreverá suas mudanças quando o usuário fechar. Aguarde fechamento explícito.

## Fase 2 — Validação do algoritmo

Use o algoritmo descrito em `references/algoritmo-hash.md`. Compute o hash do XML e compare com `.conf`. Se bater, o algoritmo é válido para este ano. Se não, vá para Fase 9 (engenharia reversa do JAR).

Use o script `scripts/ppgd-hash.ps1`.

## Fase 3 — Ingestão de informes

Aceite qualquer combinação dos seguintes:

| Tipo | Formato | Como processar |
|---|---|---|
| Informe banco (Inter, Caixa, etc.) | PDF | `pdftotext -layout` |
| Informe corretora (XP, Clear, NuInvest) | PDF | `pdftotext -layout` (alguns são rasterizados — pedir screenshot ou versão alternativa) |
| Posição B3 | XLSX | `scripts/xlsx-reader.ps1` |
| Negociações B3 | XLSX | `scripts/xlsx-reader.ps1` |
| Transcrições manuais | MD/TXT | Leitura direta |
| Contratos/comprovantes | PDF/MD | Extração para discriminação detalhada |

**Importante**: PDFs de informes podem ser:
- ✅ Texto extraível (pdftotext retorna conteúdo)
- ❌ Imagem/rasterizado (pdftotext retorna 0-3 bytes)
- ❌ Com fontes customizadas sem ToUnicode CMap (alguns apps tipo Inter Investimentos antigo)

Para PDFs não-extraíveis, solicite ao usuário:
- Versão alternativa do arquivo (recompartilhar do app pode dar texto)
- Screenshot da página (use leitura multimodal)
- Transcrição manual em MD

## Fase 4 — Cross-reference (a parte mais importante)

Para cada ficha do IRPF, compare informe vs declaração:

### Bens e Direitos (`<bens>` no XML)
- **Saldos em conta corrente**: bater 31/12 ano anterior + 31/12 ano atual
- **Aplicações**: bater por CNPJ + saldos
- **Investimentos em renda variável**: bater quantidade + valor (PM × qty)

### Rendimentos Tributáveis (`<rendPJ>`, `<rendPF>`)
- Bater por CNPJ da fonte pagadora
- Valor total recebido, IRRF retido, contribuição previdenciária, 13º

### Rendimentos Isentos (`<rendIsentos>`)
- Cód 9: dividendos recebidos PJ
- Cód 12: poupança/LCI/LCA/CRI/CRA
- Cód 16: bolsa estudos
- Etc.

### Rendimentos Trib. Exclusiva (`<rendTributacaoExclusiva>`)
- Cód 06: aplicações financeiras
- Cód 10: JCP (juros sobre capital próprio)

### Dívidas (`<dividas>`)
- Por credor + valor anterior + valor atual + pgto anual

### Pagamentos (`<pagamentos>`)
- Saúde, educação, previdência

**Resultado**: tabela de inconsistências por ficha.

## Fase 5 — Renda Variável (se B3 fornecido)

Veja `references/renda-variavel.md` para regras completas.

Resumo:
- Para cada ticker, processar todos os trades cronologicamente → PM ponderado
- Para cada VENDA no ano, computar lucro = (preço_venda - PM) × qty
- Agrupar por mês + categoria:
  - **Ações Comuns**: isenção R$ 20.000/mês de vendas. Acima: 15% IR sobre lucro
  - **FII**: 20% IR sempre, sem isenção
  - **ETF**: 15% IR sempre, sem isenção (exceto ETF de Renda Fixa)
- Prejuízos acumulam por categoria, compensam lucros futuros da MESMA categoria
- DARF mensal com código **6015**

A ficha Renda Variável do PGD tem schema XML complexo. **Recomendação: gerar tabela mês a mês e instruir o usuário a lançar manualmente no PGD** (mais seguro que editar o XML dessa ficha).

## Fase 6 — Apresentar plano

Use tabelas markdown claras. Agrupe inconsistências por:
- 🔴 ALTA prioridade (omissão de rendimento, DARF não pago, divergência alta com e-Financeira)
- 🟡 MÉDIA prioridade (PM estimado, discriminações)
- 🟢 BAIXA prioridade (cosmético)

Use `AskUserQuestion` para decisões granulares:
- "Saldo divergente. Qual usar: informe ou declaração?"
- "Ativo presente no informe mas ausente na declaração. Adicionar?"
- "Valor com correção monetária. Confirma o valor X?"

## Fase 7 — Aplicar ajustes

### Pre-flight obrigatório:
1. PGD fechado (verificar processo)
2. Hash atual do XML bate com `.conf` (validar algoritmo)
3. Backup criado: `{pasta_cpf}_BACKUP_{timestamp}/` com `.xml`, `.conf`, `.BKP`

### Edição:
- Use string manipulation (não XML parser) para preservar formato/encoding
- UTF-8 sem BOM
- Use `IndexOf` + `Substring` para edições estruturais (insert/remove de itens)
- Use `[regex]::Replace` para edições simples de atributos
- **EVITE** `${1}` em replacement strings com PowerShell (bug conhecido — corrompe `00001` em `0`)

### Após edição:
1. Validar XML parseável: `[xml]$content | Out-Null`
2. Recomputar hash com `Compute-PpgdHash`
3. Gravar `.conf` em UTF-8 sem BOM
4. Verificar tamanho do `.conf` = 40 bytes
5. Re-validar: hash calculado == hash gravado

### Itens com schema desconhecido:
Se precisar criar item em coleção nova (ex: primeiro item de Dívidas), descompile a classe Java do PGD para descobrir o schema. Veja `references/algoritmo-hash.md` seção "Engenharia reversa".

## Fase 8 — Relatório final

Apresente:
1. Tabela de mudanças aplicadas (antes/depois)
2. Hash novo
3. Localização do backup
4. **Instruções obrigatórias para o usuário:**
   - Fechar IRPF completamente (incluindo processos zumbi javaw)
   - Abrir PGD
   - Verificar visualmente as fichas alteradas
   - **Salvar explicitamente** (Ctrl+S) — isso fixa o estado
   - Validar declaração (botão Validar)
   - Só transmitir após validação
5. Pendências (coisas que o usuário precisa fazer no PGD ou fora):
   - Pagar DARF via SICALC (se Renda Variável apurou IR)
   - Lançar ficha Renda Variável manualmente
   - Cadastrar dividendos/JCP (se informes não foram fornecidos)
   - Eventos corporativos (bonificações/cisões) não capturados em trades

## ⚠️ Pitfalls conhecidos do PGD

Veja `references/pitfalls-pgd.md` para lista completa. Top 3:

1. **PGD sobrescreve mudanças se aberto durante edição** — sempre verificar processo Java
2. **Itens criados em coleções vazias podem ser descartados** pelo PGD — orientar usuário a salvar explicitamente após primeira validação
3. **Discriminações de itens pré-preenchidos podem ser revertidas** pelo PGD ao reabrir — discriminação custom só dura com Save explícito

## Fase 9 — Engenharia reversa do JAR (fallback)

Se o algoritmo de hash falhar no ano atual:

1. Baixar CFR (decompiler) de https://www.benf.org/other/cfr/cfr-0.152.jar
2. Extrair `lib/ppgd-persistencia-{versao}.jar` da pasta IRPF
3. Decompilar `serpro/ppgd/persistenciagenerica/RepositorioXMLDefault.class`
4. Procurar método `gerarHash` e `salvarHash`
5. Atualizar `references/algoritmo-hash.md` com novo algoritmo
6. Continuar workflow

## Referências (carregar conforme necessário)

- `references/algoritmo-hash.md` — algoritmo do `.conf` + engenharia reversa
- `references/schema-xml.md` — schemas de Bem, Divida, Rendimentos, Pagamentos
- `references/pitfalls-pgd.md` — comportamentos inesperados do PGD
- `references/renda-variavel.md` — regras tributárias para B3
- `references/tabelas-codigos.md` — códigos de bens, dívidas, rendimentos isentos
- `references/ano-{ano}.md` — specs do ano (IN, prazos, limites)

## Scripts (PowerShell, Windows)

- `scripts/ppgd-hash.ps1` — funções de hash PPGD
- `scripts/xlsx-reader.ps1` — leitor de XLSX puro (sem ImportExcel)
- `scripts/bem-template.ps1` — gera item Bem
- `scripts/divida-template.ps1` — gera item Dívida

## Filosofia de uso

Este skill é **assistivo, não autônomo**:
- Apresenta achados e propostas
- Solicita aprovação para cada decisão significativa
- Aplica apenas o que foi aprovado
- Sempre mantém backup
- Sempre valida antes e depois

**Nunca** transmita a declaração automaticamente. Transmissão é decisão exclusiva do contribuinte via interface oficial do PGD.
