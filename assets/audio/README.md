# Áudio

Tudo aqui é sintetizado por [`tools/audio/build_audio.py`](../../tools/audio/build_audio.py):
osciladores, ruído e envelopes em numpy, sem gravação nem amostra de terceiros. Gerado em
2026-12-22, semente 20261222. Para refazer:

```bash
python3 tools/audio/build_audio.py all      # ou sfx, ou music
```

| Pasta | Conteúdo |
|---|---|
| `sfx/` | 28 efeitos, 44,1 kHz mono, afinados em Lá menor para soar dentro da trilha |
| `music/` | 6 camadas de 33,1 s (16 compassos a 116 BPM), mesmo comprimento exato, em laço |

As camadas tocam juntas e entram por volume (`src/presentation/audio/volta_music.gd`). Mudar o
andamento exige mudar também `VoltaMusic.BPM`, que dirige o pulso do campo.
