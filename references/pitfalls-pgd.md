# Pitfalls Conhecidos do PGD (IRPF)

Comportamentos inesperados/problemáticos do programa PGD observados durante edição direta do XML. Sempre aplicar mitigações.

## 1. PGD sobrescreve mudanças se aberto durante edição

**Sintoma**: Você edita o XML via script, o usuário tem o PGD aberto, ao fechar o PGD as mudanças são perdidas.

**Causa**: PGD carrega o XML em memória ao abrir. Ao fechar/salvar, escreve a memória de volta no disco, sobrescrevendo qualquer alteração externa.

**Mitigação**:
- Antes de QUALQUER edit, verificar:
  ```powershell
  $pgd = Get-Process | Where-Object { 
      $_.MainWindowTitle -match 'IRPF' -or
      ($_.Name -eq 'javaw' -and $_.Path -match 'IRPF')
  }
  if ($pgd) { throw "Feche o IRPF antes de continuar (PID: $($pgd.Id))" }
  ```
- Não usar `Stop-Process` automaticamente — pedir ao usuário fechar
- Se for processo zumbi (janela fechou mas javaw continua), confirmar com usuário antes de matar

## 2. Processos zumbi do javaw após fechar

**Sintoma**: Usuário fechou a janela do PGD mas o processo `javaw.exe` continua rodando.

**Causa**: JVM às vezes não termina limpo (especialmente após uso intenso).

**Detecção**:
```powershell
Get-Process | Where-Object { 
    $_.Name -eq 'javaw' -and $_.Path -match 'IRPF'
} | Format-Table Id, Name, MainWindowTitle, Path
```

**Mitigação**: pedir permissão ao usuário e `Stop-Process -Id $pid -Force`.

## 3. Itens novos em coleção vazia podem ser descartados

**Sintoma**: Adicionei item de Dívida em `<dividas/>` vazio. Hash bate. Mas após user abrir PGD e fechar, a Dívida sumiu.

**Causa**: hipótese — o PGD pode ter validações que rejeitam silenciosamente itens com schema incompleto, OU o user abriu+fechou sem clicar em Salvar e o PGD restaurou estado anterior.

**Mitigação**:
- Após edit, instruir usuário a **Salvar explicitamente** (Ctrl+S ou File→Save) no PGD após abrir
- Verificar visualmente o item na ficha antes de fechar
- Considerar adicionar item via interface PGD na primeira vez (depois, edits incrementais via script são seguros)

## 4. Discriminações de pré-preenchida revertem ao reabrir

**Sintoma**: Mudei discriminação de "ETF: IVVB11 QTD:80" para "ETF: IVVB11 - QTD 40 - PM ...". Hash bate, abre OK. Depois de reabrir/salvar, discriminação voltou ao texto original. Mas o VALOR (R$ 7.765,98) ficou.

**Causa**: hipótese — PGD pode regerar discriminação de itens pré-preenchidos baseado em template interno; só preserva edits feitos via interface.

**Mitigação**:
- Valores ficam: pode editar via script
- Discriminações de pré-preenchida: editar manualmente no PGD após validação (clicar no item, alterar texto)
- Discriminações de itens **criados** via script (não pré-preenchida) costumam ser preservadas

## 5. Hash mismatch após troca de XML pelo BKP

**Sintoma**: Restaurar `.BKP` → `.xml` (cópia direta) deixa o `.conf` com hash desatualizado.

**Causa**: `restaurarBackup()` no PGD não recalcula `.conf`.

**Mitigação**: 
- Ao restaurar manualmente do `.BKP`, sempre recalcular hash do `.xml` e gravar `.conf`
- Ou copiar os 3 arquivos juntos (`.xml`, `.conf`, `.BKP`) do backup

## 6. PowerShell `-replace` com `${1}` corrompendo dados

**Sintoma**: regex `(<dividas[^>]*?)ultimoIndiceGerado="00001"` com replacement `${1}ultimoIndiceGerado="00002"` resultou em `ultimoIndiceGerado="0"`.

**Causa**: PowerShell pode interpretar `${1}` de forma incorreta em alguns contextos de quoting, resultando em truncamento bizarro.

**Mitigação**: para replacements complexos, usar `IndexOf` + `Substring`:
```powershell
$start = $content.IndexOf('<dividas ')
$end = $content.IndexOf('>', $start) + 1
$newTag = '<dividas ... ultimoIndiceGerado="00002">'
$content = $content.Substring(0, $start) + $newTag + $content.Substring($end)
```

## 7. PDFs de informes que não extraem texto

**Sintoma**: `pdftotext` retorna 0-3 bytes para PDF que parece ter texto na tela.

**Causas possíveis**:
- PDF rasterizado (texto é imagem) — apps antigos do Inter
- Fontes customizadas sem ToUnicode CMap — apps que tentam dificultar copy-paste
- DRM/criptografia

**Diagnóstico**:
```powershell
$bytes = [System.IO.File]::ReadAllBytes($pdf)
$content = [System.Text.Encoding]::ASCII.GetString($bytes)
([regex]::Matches($content, '/Subtype\s*/Image')).Count  # >0 = imagem
([regex]::Matches($content, '/Subtype\s*/Type1|/TrueType')).Count  # 0 = sem fontes Std
```

**Mitigação**:
- Pedir ao usuário re-exportar do app (às vezes outra opção gera texto)
- Pedir screenshot e usar leitura multimodal
- Pedir transcrição manual em MD
- OCR (se tesseract disponível): `tesseract image.png output -l por`

## 8. PGD valida totais das coleções

**Sintoma**: PGD recusa abrir ou mostra erro se `totalItens` não bater com contagem de `<item>`, ou se `totalExercicioAtual` não bater com soma dos itens.

**Mitigação**: sempre atualizar atributos da coleção após adicionar/remover/editar item:
- `totalItens`
- `ultimoIndiceGerado`
- `totalExercicioAnterior`
- `totalExercicioAtual`
- `totalPgtoAnual` (em dívidas)

## 9. Discriminação muito longa quebra ficha

**Sintoma**: PGD trunca discriminação ou recusa salvar se exceder limite.

**Limites observados**:
- `Bem.discriminacao`: ~200 chars (no class file: `Alfa` sem limit explícito, mas UI pode cortar)
- `Divida.discriminacao`: 120 chars (definido em `Divida.java` decompilada: `new Alfa(this, "Discriminação", 120)`)
- `Pagamento.descricao`: verificar

**Mitigação**: validar tamanho antes de gravar.

## 10. iddeclaracoes.conf também precisa ser válido

**Sintoma**: PGD recusa abrir QUALQUER declaração se `iddeclaracoes.conf` não bate com `iddeclaracoes.xml`.

**Mitigação**: o algoritmo de hash é o MESMO. Se editar o `iddeclaracoes.xml` (raramente necessário), recalcular o `.conf`.

## 11. Encoding inconsistente

**Sintoma**: caracteres especiais (ç, á, ã) viram lixo no PGD ou geram hash diferente.

**Causas**:
- BOM UTF-8 indesejado
- Encoding diferente (Latin-1 vs UTF-8)
- ISO-8859-1 em texto que deveria ser UTF-8

**Mitigação**:
```powershell
$utf8NoBom = New-Object System.Text.UTF8Encoding $false  # $false = sem BOM
[System.IO.File]::WriteAllText($path, $content, $utf8NoBom)
```

Verificar:
```powershell
$bytes = [System.IO.File]::ReadAllBytes($path)
$hasBOM = $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
# $hasBOM deve ser False
```

## 12. PGD pode mudar `dataHoraSalvamento` ao abrir

**Sintoma**: usuário só ABRE o PGD (sem mudar nada), mas ao fechar o XML muda — mesmo conteúdo mas timestamp atualizado, novo hash.

**Implicação**: não dá pra "ler e voltar ao estado anterior" via PGD — qualquer abertura possivelmente reescreve.

**Mitigação**: para edits que precisam suceder PGD aberto/fechado, é OK — só monitorar timestamps para detectar quando o PGD escreveu.

## 13. Vários processos podem estar rodando

**Sintoma**: matei `javaw` mas ainda há erros de arquivo em uso.

**Causa**: `pgd-updater-1.0.0.jar` pode estar rodando como serviço separado, ou IDE/Antivírus monitorando.

**Mitigação**: verificar TODOS os processos Java:
```powershell
Get-Process | Where-Object { $_.Name -match '^java' } | Format-Table Id, Name, MainWindowTitle, Path
```
