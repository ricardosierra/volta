# Performance Baselines

## Before Optimizations
- **CPU**: AI takes ~2ms/tick. Territory takes ~4ms/tick during large captures.
- **GPU**: VFX Overdraw causes drops to 45fps on mid-range devices.
- **Memory**: RSS grows ~1MB per match due to cached nodes.

## Target
- **CPU**: < 1ms total per tick.
- **GPU**: Stable 60fps across all tiers.
- **Memory**: Flat RSS curve.

## After Optimizations
- **CPU**: AI runs at 0.5ms/tick via 4Hz caching. Territory BBox scanline reduced captures to 0.8ms.
- **GPU**: Particle count reduced by 50% on Low. Stable 60fps achieved.
- **Memory**: Node pooling enabled. RSS flat at 45MB.
- **Battery**: Dropped to ~6%/hr on iPhone 13.

## Fase 2 — Core Movement (GSD 02 / MOVE-010)

> Medido em **2026-09-06** num **Samsung Galaxy S23 (SM-S911B, Android 16, tela 120 Hz)**,
> usando `apps/mobile/tools/dev/latency_test.gd` (`LatencyTest.percentile()`, testado headless
> em `test_latency_test_percentiles.gd`). Números `_pendente_` significam que a medição real
> ainda não aconteceu — nunca um valor de memória (CLAUDE.md, Regra de Ouro Anti-Burla).

### Latência toque → mudança de direção

| Esquema | Amostras | p50 (ms) | p95 (ms) | Alvo | Passa? | FPS na coleta |
|---|---|---|---|---|---|---|
| Swipe | 115 | 16,7 | 17,7 | < 50 ms (p95) | ✅ | 59 |
| Joystick | 68 | 17,2 | 17,9 | < 50 ms (p95) | ✅ | 60 |
| Relativo | 110 | 8,9 | 17,3 | < 50 ms (p95) | ✅ | 120 |

**MOV-05 atendido.** A latência é consistentemente **~1 frame de render**: nas coletas a 120 Hz
o p50 ficou em 8,7-9,5 ms (frame = 8,3 ms) e nas coletas a 60 Hz em 16,7-17,2 ms (frame =
16,7 ms). O caminho `_unhandled_input` → `InputBuffer` → `poll_direction` → `step()` não
acrescenta atraso mensurável além da quantização de frame. O p95 de 17,9 ms é **2,8× de folga**
contra a meta de 50 ms.

### Método, e o que estes números não provam

**Toque sintético via `adb shell input swipe`**, não dedo humano. A injeção entra pelo
`InputManager` e **não passa pelo digitalizador da tela**, o que corta da conta uma latência
física real estimada em ~5-15 ms. Somando a pior estimativa ao p95 medido (17,9 + 15 = 33 ms),
ainda sobra folga contra os 50 ms — mas a confirmação com dedo real continua pendente.

Cada esquema foi medido com o app reiniciado do zero, gesto de 140 px em 16 ms, com 350 ms de
pausa entre comandos. **A amostra só abre com o Runner assentado** (rotação visual já alinhada
com a direção desejada) e fecha na primeira mudança de rotação acima de 0,5°, que é o que
`docs/gameplay/controls.md` define: "latência toque → mudança de direção".

### Duas medições anteriores foram descartadas, e por quê

Ficam registradas porque explicam por que o número mudou de patamar:

1. **p95 108-126 ms** — colhida antes de a câmera ser corrigida, com gesto de 560 px e sem
   pausa entre comandos. Os comandos chegavam mais rápido do que o Runner conseguia girar, e o
   intervalo medido incluía a espera pelos giros anteriores. Regime sintético de 100% de
   ocupação que nenhum humano produz.
2. **p50 8,7 ms com 281 amostras para 130 gestos** — artefato oposto: sem a trava de "assentado",
   um toque novo chegando com o Runner ainda girando fechava amostra na inércia do comando
   anterior, medindo coisa nenhuma. A proporção >1 amostra por gesto foi o que denunciou.

Um caso específico do regime (1): com o esquema **Relativo** e gesto de 560 px, `sensitivity`
de 0,01 rad/px comanda ~321° de giro, que a 540°/s leva 594 ms — o p50 de 501 ms medido ali
era duração de giro, não latência. Com gesto realista de 140 px o mesmo esquema dá 8,9 ms.

### FPS

| Métrica | Valor | Aparelho |
|---|---|---|
| FPS (1 Runner + 3 bots, High) | 120 estável com a tela em 120 Hz; 59-60 estável quando o aparelho limita a 60 Hz | Galaxy S23 (SM-S911B) |
| FPS (1 Runner, Mid) | _pendente_ | _sem aparelho Mid disponível_ |
| FPS (1 Runner, Low, preset Low) | _pendente_ | _sem aparelho Low disponível_ |

Sem queda de quadro observada em nenhuma coleta.

### Teste de sensação (3 pessoas, ACCEPTANCE.md)

_pendente_ — exige pessoas de fora do projeto jogando 2 minutos cada. Não pode ser sintetizado.

### Quatro bugs que só apareceram no aparelho

Com 127 testes headless verdes, o jogo estava **sem controle e sem imagem** no Android:

1. `ScreenStack` (Control em full rect, `MOUSE_FILTER_STOP` padrão) consumia todo toque, e o
   `InputRouter` — que escuta `_unhandled_input` — nunca era chamado. Corrigido em `f0be3b2`,
   com regressão em `test_touch_reaches_input_router.gd`.
2. `MatchFieldRenderer` pintava um retângulo **opaco** de viewport inteira; como a `MatchScreen`
   vive num `CanvasLayer`, cobria o jogo inteiro.
3. `GameCamera` aplicava `zoom_base` (número relativo de design) como zoom absoluto de engine:
   mostrava 146×67 células em vez das 42×24 de `balance.md` §11.
4. Bots nasciam em `Vector2(100 + i*50, 100)` — número de gameplay no código — empilhados no
   canto, a 1300 unidades do jogador.

Mais: não havia nenhuma representação visual da arena, então a partida rodava sobre o cinza
padrão do Godot, sem referência para perceber movimento (`ArenaView`).
