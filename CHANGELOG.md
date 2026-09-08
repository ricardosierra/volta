# Release Notes

---

## [Futuro](https://github.com/ricardosierra/volta)

- [ ] Multiplayer online autoritativo (GSD 17)
- [ ] Temporadas e eventos ao vivo (GSD 25)
- [ ] Season pass cosmético (GSD 25)
- [ ] Arenas com modificadores dinâmicos: Moving Walls, Portal Arena (GSD 13)

## [Unreleased](https://github.com/ricardosierra/volta/compare/v0.1.0...develop)

### 🐛 Correções

- [x] **A abertura é do jogo, não do Godot** — o logo da engine aparecia por dois caminhos. A engine desenha o próprio logo quando `application/boot_splash/image` está vazio, em toda plataforma, inclusive rodando pelo editor. E no Android 12+ a abertura é do sistema, montada com recursos que vêm dentro do modelo de exportação: o exportador troca o ícone sozinho, deduzindo do ícone do projeto, mas o fundo não tem dedução — sem `launcher_icons/adaptive_background_432x432` no preset ele fica no azul do Godot (`#32516B`), que é o que o modelo traz, e o mesmo recurso é o fundo do ícone adaptativo no launcher. As duas telas passam a sair da mesma composição, gerada do próprio ícone do jogo com a marca da Rica Soluções embaixo, e a troca de uma para a outra não dá salto. A escala é medida: o sistema mostra só os 2/3 centrais mascarados num círculo, e o limiar que separa arte de fundo é relativo ao maior contraste do próprio ícone, senão a textura fraca do fundo conta como arte e o símbolo sai ocupando metade do círculo. Um teste cobra os dois fundos serem a mesma cor, o preset apontar os três recursos e a arte caber no círculo

---

## [v0.1.0] - 2026-08-26(https://github.com/ricardosierra/volta/compare/main...develop)

### ✨ Novidades

- [x] **Master Repository** — estrutura monorepo completa (`apps/`, `services/`, `packages/`, `assets/`, `tools/`, `tests/`, `docs/`, `.gsd/`)
- [x] **Documentação fundacional** — 63 documentos cobrindo produto, design, gameplay, arquitetura, UI, arte, áudio, testes, performance, backend e deploy
- [x] **Sistema GSD** — plano mestre, 26 fases planejadas, 245 tarefas executáveis, dependências, quality gates e riscos
- [x] **14 ADRs** — engine, representação de território, save, backend, networking, input, auto-colisão, bots, UI, analytics, temas, branching

### 🔧 Técnico

**Planejamento:** nenhuma decisão arquitetural fundamental permanece em aberto. Fases são executáveis por comando (`Execute GSD 01`).

**Implementação:** não iniciada. Primeiro código de projeto entra em GSD 01.
