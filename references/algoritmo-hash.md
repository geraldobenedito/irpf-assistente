# Algoritmo de Hash do `.conf` (PPGD)

## Descoberto em 2026-05-26 via engenharia reversa do JAR

**Classes envolvidas:**
- `serpro.ppgd.persistenciagenerica.RepositorioXMLDefault` — gera/valida hash
- `serpro.ppgd.negocio.util.FabricaUtilitarios` — fornece a chave secreta

## Algoritmo

```
1. data         = bytes do arquivo XML
2. dataDigest   = SHA-1(data)                                 // 20 bytes
3. ppgdId       = "GO!PPGD"                                   // chave hardcoded
4. ppgdIdDigest = SHA-1(ppgdId.getBytes("ISO-8859-1"))       // 20 bytes
5. para i de 0 a 19:
     xor[i] = (byte)((dataDigest[i] << 1) XOR (ppgdIdDigest[i] >> 1))
6. hash = HEX(xor).toUpperCase()                              // 40 chars
```

Aplica-se a:
- `iddeclaracoes.xml` → `iddeclaracoes.conf`
- `{CPF}-{recibo}.xml` → `{CPF}-{recibo}.conf`

**Validado em:** IRPF 2026 (ano-base 2025)
**Validado contra:** ambos os arquivos `.conf` reais com match exato.

## Detalhes Java do shift

Em Java, `byte` é signed (-128 a 127). Quando usado com `<<` ou `>>`, é promovido a `int` com sign extension. Depois, `(byte)` faz cast truncando para 8 bits.

Para `dataDigest[i] << 1`: o shift left é equivalente em signed e unsigned para o byte final.

Para `ppgdIdDigest[i] >> 1`: o shift right é **arithmetic** (preserva sinal). Implementação em PowerShell:

```powershell
if ($idVal -band 0x80) {
    # MSB set — sign-extend
    $idShr = (0x80 -bor (($idVal -shr 1) -band 0x7F)) -band 0xFF
} else {
    $idShr = ($idVal -shr 1) -band 0xFF
}
```

## Implementação completa (PowerShell)

Ver `scripts/ppgd-hash.ps1`.

## Função `salvarHash` decompilada

```java
public void salvarHash(String pathArquivo) {
    String hash = this.gerarHash(pathArquivo);
    if (hash == null) return;
    String pathConf = pathArquivo.substring(0, pathArquivo.length() - 4) + ".conf";
    try (BufferedWriter writer = new BufferedWriter(
            new OutputStreamWriter(new FileOutputStream(pathConf), StandardCharsets.UTF_8))) {
        writer.write(hash);
    }
}
```

**Importante**: arquivo `.conf` é UTF-8 sem BOM, sem newline final, exatamente 40 chars hex em maiúsculas.

## Função `validarHashXML` decompilada

```java
public void validarHashXML(String pathArquivo) throws HashInvalidoException {
    String pathConf = pathArquivo.substring(0, pathArquivo.length() - 4) + ".conf";
    String hashCalc = this.gerarHash(pathArquivo);
    String hashLido = br.readLine();  // primeira linha do .conf
    if (hashLido == null || !hashCalc.equals(hashLido)) {
        throw new HashInvalidoException(pathArquivo, hashLido, hashCalc);
    }
}
```

A validação compara como string exata. Qualquer divergência → exceção → PGD mostra "Foi detectado que o arquivo desta declaração está corrompido. Gostaria que o sistema restaurasse um backup deste arquivo?"

## Funções relacionadas no PGD

- `fazerBackup(path)`: copia `.xml` → `.BKP` (NÃO recalcula hash)
- `restaurarBackup(path)`: copia `.BKP` → `.xml` (NÃO atualiza `.conf` — pode causar mismatch)
- `excluirHash(path)`: remove `.conf`
- `excluirBackup(path)`: remove `.BKP`

## Engenharia reversa (se algoritmo mudar em ano futuro)

Caso a validação inicial falhe (hash calculado ≠ `.conf`), pode ser que SERPRO mudou o algoritmo:

```bash
# 1. Baixar CFR decompiler
curl -o cfr.jar https://www.benf.org/other/cfr/cfr-0.152.jar

# 2. Extrair JAR de persistência
unzip "C:/Arquivos de Programas RFB/IRPF{ANO}/lib/ppgd-persistencia-*.jar" -d ppgd-persistencia/

# 3. Decompilar a classe principal
java -jar cfr.jar ppgd-persistencia/serpro/ppgd/persistenciagenerica/RepositorioXMLDefault.class > Repositorio.java

# 4. Procurar:
#    - método "gerarHash"
#    - referência a ppgdId / chave
#    - MessageDigest.getInstance(...) — pode ter mudado de SHA-1 para outro
```

A classe `FabricaUtilitarios` está em `lib-modulos/irpf-negocio-declaracao.jar` ou similar. O `ppgdId` é uma property que pode vir de `aplicacao.properties` dentro do `irpf.jar` (raiz).

```bash
unzip "C:/Arquivos de Programas RFB/IRPF{ANO}/irpf.jar" -d irpf/
cat irpf/aplicacao.properties | grep ppgd.id
# Se não tiver, default é "GO!PPGD" (hardcoded no FabricaUtilitarios.getPPGDId)
```

## Histórico

- **IRPF 2026**: algoritmo confirmado `SHA1+XOR("GO!PPGD")`. ppgd.id NÃO definido em aplicacao.properties → usa default.
- Versões anteriores: provavelmente mesmo algoritmo (PPGD é framework antigo, estável).
