# StdDev Vol-Scaled WIN — MT5

Indicador de níveis estatísticos de suporte e resistência para o mini
índice (WIN/WINFUT) no MetaTrader 5, adaptado da lógica do
`stddevvolscaledengine` (Pine) para a realidade do WIN.

![Plot no WIN$ M15](plot-exemplo.png)

## O que ele exibe

- Linhas horizontais tracejadas acima (azuis) e abaixo (vermelhas) da
  **abertura do dia**, rotuladas com o tier sigma de cada uma:
  ±0,236 · ±0,382 · ±0,618 · ±0,764 · ±1,118 · ±1,272 · ±1,414 ·
  ±1,618 · ±2,118 · ±2,414 · ±2,618 · ±3,118 · ±3,414 · ±3,618.
- Setas de **recusa/reclaim** apenas nos tiers entre `InpMinTier`
  (1,272) e `InpMaxTier` (1,618): o preço rompe o nível e o candle
  fecha de volta, marcando falha de continuidade.

## Como calcula os níveis

1. Para cada um dos últimos `InpLookbackDays` dias (padrão: **200**),
   mede a excursão logarítmica da abertura até a máxima e da abertura
   até a mínima.
2. Calcula o **semi-RMS assimétrico**: um sigma para cima (excursões
   de alta) e outro para baixo (excursões de baixa). A assimetria
   importa: no WIN, quedas tendem a excursionar mais que altas.
3. Cada nível é `abertura × exp(tier × sigma)`, com o sigma do lado
   correspondente. Os tiers seguem razões de Fibonacci estendidas.

O resultado é um mapa de onde o preço estatisticamente costuma parar,
recusar ou acelerar naquele dia — suporte e resistência derivados da
volatilidade realizada, não de desenho manual.

## Inputs principais

| Input | Padrão | Significado |
|---|---|---|
| `InpLookbackDays` | 200 | Dias para o semi-RMS |
| `InpMinTier` | 1,272 | Tier mínimo para seta de recusa |
| `InpMaxTier` | 1,618 | Tier máximo para seta (acima disso é cauda) |
| `InpShowLevels` | true | Exibe as linhas de nível |

## Leitura prática

- Recusa em ±1,272/±1,618 = falha de continuidade; o próximo nível
  interno vira referência de alvo.
- Rompimento e aceitação acima de um tier = continuidade; o próximo
  tier vira referência.
- Tiers extremos (≥2,618) são território de cauda: nível de referência,
  não de fade.

## Aviso

Caráter educacional. Não é recomendação de investimento. Backteste e
valide no seu contexto antes de qualquer uso operacional.

## Licença

MIT — código livre para usar, adaptar e redistribuir.
