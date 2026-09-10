# AGENTS.md — VOLTA

Consulte `CLAUDE.md` e `.gsd/` para regras completas de arquitetura, tarefas e DoD.

## Uso restrito de APIs / Modelos GPT (OpenAI)
- As APIs do GPT (OpenAI) devem ser usadas **exclusivamente** para:
  1. **Geração de imagens** (chamadas/scripts diretos como DALL-E / Image Generation, sem instanciar subagentes ou loops analíticos de chat).
  2. **Tradução de idioma e localização**.
- É **terminantemente proibido** usar APIs ou chamadas do GPT para raciocínio, análise de código, planejamento de tarefas, testes ou orquestração geral. Toda análise e raciocínio são de responsabilidade do próprio ambiente de trabalho/modelo primário.
