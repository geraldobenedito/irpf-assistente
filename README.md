# 🇧🇷 IRPF Assistente — Claude Code Skill

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Platform](https://img.shields.io/badge/Platform-Windows-blue.svg)](https://github.com)
[![Built with Claude](https://img.shields.io/badge/Built%20with-Claude%20Code-purple.svg)](https://claude.com/claude-code)

> Skill para **Claude Code** que automatiza a validação e ajuste da Declaração de Ajuste Anual do Imposto de Renda Pessoa Física (IRPF) brasileiro, cruzando informes de bancos, corretoras e B3 com a base de dados local do programa PGD (Programa Gerador da Declaração) da Receita Federal.

## O que faz

- 📄 Lê informes de bancos (PDF, MD) e corretoras
- 📊 Processa arquivos XLSX da B3 (posição + negociações)
- 🔍 Compara dados informados com o estado atual da declaração
- 🚨 Identifica inconsistências, omissões e divergências
- 💰 Calcula preço médio ponderado para Renda Variável
- 📈 Apura mensalmente ganho/prejuízo em Ações/FIIs/ETF
- 🧾 Computa DARFs devidos (código 6015) com multa/juros estimados
- ✅ Apresenta plano de ajustes para aprovação granular
- 🔐 Aplica edições no XML local preservando a integridade (hash `.conf`)
- 💾 Mantém backups automáticos antes de cada mudança

## ⚠️ Aviso legal e ético

**LEIA ANTES DE USAR**

Este skill realiza engenharia reversa do algoritmo de hash usado pelo PGD para validar a integridade dos arquivos XML locais. Esta engenharia reversa se ampara na **Lei nº 9.609/98, art. 6º, inciso IV**, que permite a descompilação para fins de **interoperabilidade dos próprios dados do usuário**.

**Use este skill APENAS para:**
- ✅ Sua própria declaração
- ✅ Declarações de terceiros com **autorização explícita do titular**
- ✅ Fins legítimos de validação e correção de dados reais

**NÃO use para:**
- ❌ Editar declarações de terceiros sem autorização
- ❌ Omitir rendimentos ou inflar deduções
- ❌ Falsificar bens, dívidas ou rendimentos
- ❌ Distribuir arquivos modificados para fins fraudulentos

**Sonegação fiscal é crime** (Lei 8.137/90, pena 2-5 anos + multa). A transmissão da declaração à Receita Federal é decisão exclusiva do contribuinte através do programa oficial PGD.

Este projeto **NÃO é afiliado à Receita Federal do Brasil ou ao SERPRO**.

## 🚀 Como instalar

### Pré-requisitos

- **Windows** com PowerShell 5.0+
- **Claude Code** instalado ([claude.com/claude-code](https://claude.com/claude-code))
- **PGD do IRPF** instalado do site da Receita Federal
- **Git for Windows** (para `pdftotext`)
- (Opcional) Java disponível (já vem com o PGD em `IRPF{ano}/jre/bin/`)

### Instalação do skill

```powershell
# Clonar para a pasta de skills do Claude Code
cd $env:USERPROFILE\.claude\skills
git clone https://github.com/geraldobenedito/irpf-assistente.git

# Verificar instalação
ls $env:USERPROFILE\.claude\skills\irpf-assistente
```

Ou faça download do ZIP e extraia para `~/.claude/skills/irpf-assistente/`.

## 🎯 Como usar

Abra o Claude Code e diga uma das frases que ativam o skill:

- *"processa meu IRPF"*
- *"valida minha declaração de IR"*
- *"compara estes informes com a pré-preenchida"*
- *"ajusta minha declaração 2026"*

Ou compartilhe arquivos típicos:
- Informe de rendimentos (PDF)
- Posição B3 (XLSX) — em `investidor.b3.com.br` → Extratos → Posição
- Negociações B3 (XLSX) — em `investidor.b3.com.br` → Extratos → Negociação
- Arquivos `.DEC` do programa PGD

O skill vai:
1. Detectar a versão do IRPF instalado
2. Validar o algoritmo de hash para o ano
3. Ler todos os informes
4. Cruzar com a declaração
5. Mostrar inconsistências e pedir aprovação
6. Aplicar mudanças aprovadas com backup
7. Gerar relatório final + checklist

## 📂 Estrutura

```
irpf-assistente/
├── SKILL.md                          Workflow principal (carregado pelo Claude)
├── README.md                         Este arquivo
├── LICENSE                           MIT
├── references/
│   ├── algoritmo-hash.md            Algoritmo SHA1+XOR("GO!PPGD") + eng. reversa
│   ├── schema-xml.md                Schemas Bem, Divida, Rendimentos, Pagamento
│   ├── pitfalls-pgd.md              13 gotchas conhecidos do PGD
│   ├── renda-variavel.md            Regras tributárias + DARF 6015
│   ├── renda-variavel-xml.md        Schema XML completo da ficha Renda Variável
│   ├── tabelas-codigos.md           Grupos/códigos IRPF + CNPJs comuns
│   ├── ano-2026.md                  Specs do exercício 2026 + tabela progressiva
│   ├── pagamentos.md                Despesas médicas, educação, pensão, PGBL
│   ├── modelo-tributacao.md         Simplificado vs Completo + tabela progressiva
│   └── auditoria-deducoes.md        Checklist de oportunidades de restituição
└── scripts/
    ├── ppgd-hash.ps1                Compute/Save/Test-PpgdHash
    ├── xlsx-reader.ps1              Parse-B3Trades, Parse-B3Position
    ├── templates.ps1                New-BemItem, New-DividaItem, New-PagamentoItem, Apply-RvMonthlyResult
    ├── modelo-calc.ps1              Compute-IRSimplificado/Completo, Compare-Modelos
    └── audit.ps1                    Invoke-AuditoriaDeducoes, Show-AuditoriaReport
```

## 🔬 Descobertas técnicas documentadas

### Algoritmo de hash do `.conf` (PPGD)

Cada arquivo `.xml` da declaração tem um `.conf` correspondente contendo um hash de integridade. O algoritmo:

```
1. data        = bytes do XML
2. dataDigest  = SHA-1(data)                                    // 20 bytes
3. ppgdId      = "GO!PPGD"                                      // chave hardcoded
4. idDigest    = SHA-1(ppgdId.bytes("ISO-8859-1"))             // 20 bytes
5. para i de 0 a 19:
     hash[i] = (byte)((dataDigest[i] << 1) XOR (idDigest[i] >> 1))
6. .conf      = HEX(hash).toUpperCase()                         // 40 chars
```

Validado em **IRPF 2026** contra arquivos reais (`iddeclaracoes.conf` e `{CPF}-{recibo}.conf`).

A chave `GO!PPGD` vem da classe `FabricaUtilitarios.getPPGDId()`. Se uma versão futura mudar isso, o skill detecta automaticamente e orienta a engenharia reversa do JAR via [CFR Decompiler](https://www.benf.org/other/cfr/).

Veja [references/algoritmo-hash.md](references/algoritmo-hash.md) para detalhes completos.

### Schemas XML

Schemas descobertos para os principais elementos da declaração:
- `<bens>` (Bens e Direitos) — 30+ atributos por item
- `<dividas>` (Dívidas e Ônus Reais) — 5 atributos por item
- `<rendIsentos>`, `<rendTributacaoExclusiva>` — quadros auxiliares por código
- `<pagamentos>` (Pagamentos e Doações)
- Coleções têm `totalItens`, `ultimoIndiceGerado`, totais a manter sincronizados

Veja [references/schema-xml.md](references/schema-xml.md) para detalhes.

## 📅 Manutenção anual

A cada novo exercício IRPF (2027, 2028, ...):

1. Verificar se o algoritmo de hash ainda é válido (skill faz isso automaticamente)
2. Criar `references/ano-{ano}.md` baseado no template `ano-2026.md`
3. Atualizar limites, prazos e IN do ano
4. (Raro) Se SERPRO mudar algoritmo, atualizar `references/algoritmo-hash.md`

PRs são bem-vindos!

## 🤝 Contribuindo

Achou um bug, ou mais um pitfall do PGD? Quer adicionar suporte a Linux/Mac? Abra uma issue ou PR.

**Boas práticas**:
- Mantenha o foco em validação/correção de dados reais
- Não inclua arquivos `.DEC`, `.xml` reais (PII) — use exemplos sintéticos
- Documente novos achados em `references/`
- Adicione testes se possível

## 🛡️ Privacidade

- Este skill **NUNCA envia dados para internet**
- Toda operação é **local** na máquina do usuário
- Backups são salvos localmente
- Algoritmo de hash é processado em RAM

## 📖 Histórico

- **v2.0 (2026-05-27)**: Cobertura completa para preenchimento end-to-end
  - **M1 — Pagamentos Efetuados**: schema do `Pagamento.class` (14 atributos), 34 códigos de tipos (saúde, educação, pensão, previdência), função `New-PagamentoItem`, agregador `Compute-PagamentoTotais`, Fase 4.5 no workflow
  - **M2 — Modelo Simplificado vs Completo**: tabela progressiva 2026, fórmulas em `modelo-calc.ps1`, `Compare-Modelos` apresenta diferença + recomendação, Fase 6.5 no workflow
  - **M3 — Auditoria de Restituição**: checklist de deduções (PGBL, saúde, educação, doações incentivadas), `Invoke-AuditoriaDeducoes` estima economia em IR, Fase 8.5 no workflow
  - **M4 — Renda Variável escrita no XML**: schema das classes `RendaVariavel`, `Operacoes`, `FundosInvestimentos`, `Apply-RvMonthlyResult` grava lucros/prejuízos por mês × categoria (Ação, FII, ETF, Day-Trade), Fase 5 expandida

- **v1.0 (2026-05-26)**: Versão inicial, validada em sessão real de IRPF 2026 com ~60 itens cadastrados em Bens, 2 dívidas, apuração mensal de Renda Variável computada, DARF identificado e algoritmo de hash reverse-engineered.

## 🙏 Agradecimentos

- [CFR Decompiler](https://www.benf.org/other/cfr/) — decompilador Java open source que tornou possível a engenharia reversa
- [Anthropic Claude](https://claude.com/) — IDE/agente que orientou todo o processo
- Receita Federal do Brasil — pela publicação do PGD e das normas claras (mesmo quando o leiaute do `.DEC` não é totalmente público)

## 📜 License

[MIT](LICENSE) © 2026 Geraldo Benedito

---

**Disclaimer**: Este projeto é independente. Não somos responsáveis pelo uso indevido. A declaração final é de responsabilidade exclusiva do contribuinte.
