# App Store: ficha

> **Status: não preparada.** A v0.5.0 sai só para Android. Não existe preset de iOS no projeto,
> nem teste em aparelho da Apple.

## Textos

Partir de `fastlane/metadata/android/`. O jogo é para um jogador contra rivais do próprio jogo: a
ficha não pode falar em multijogador.

- **Subtítulo (até 30 caracteres):** `Feche a volta, tome o campo`
- **Palavras-chave:** território, arcade, offline, reflexo, captura, campo

## Antes de enviar

- `docs/legal/PrivacyInfo.xcprivacy` declara dados de falha (*Crash Data*), que o jogo não coleta.
  Corrigir junto com a exportação para iOS (GSD 22).
- Capturas nas medidas que o App Store Connect pedir na data do envio.
- TestFlight com pelo menos 3 pessoas.
