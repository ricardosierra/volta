# Context: Gamificação Avançada - XP, Quests e Rewards

## Quest System e Daily/Weekly Loop
Infraestrutura baseada em eventos. Criar cadeias de Quests (objetivos curto, médio e longo prazo).
Implementar loop diário ("O que posso fazer agora?") e objetivos semanais mais ambiciosos.

## Streak e Comeback System
Criar streaks inteligentes com Streak Freeze e Comeback Bonus.
Criar experiência de retorno (Comeback Quest, recompensa equilibrada) para jogadores que não logavam há dias, sem conceder vantagens injustas.

## Play Games Rewards & Play Points
Preparar compatibilidade. Criar tabela central de recompensas com regras claras (id, amount, rarity, expiry).
O sistema de concessão (Reward Service) deve garantir idempotência (Server Validation, Persistence, Telemetry) e tratar crash/timeout sem duplicar a recompensa.

## Importação: Modelo Banlek (Ações Diárias e Engajamento)
O jogo Volta DEVE aplicar as ideias extraídas do projeto Banlek (`docs/design/gamification_imported_banlek.md`):
1. **Missões em Etapas:** Ações diárias possuem etapas (Novato, Veterano, etc) onde o progresso acumula sem zerar ao trocar de etapa.
2. **Passe de Batalha com Segmentação:** Trilha grátis com "casas vazias", e custo/recompensa de XP que escala conforme o segmento de habilidade do jogador.
3. **Baús de Raridade Server-Side:** Recompensas de missões/passes podem ser baús resolvidos unicamente no backend.
4. **Isolamento de XP vs Moeda:** Resgatar recompensas NUNCA gera XP (evita looping infinito). Gameplay e conclusão de missão geram ambos.
5. **Notificações em Toast:** Todas as conquistas diárias devem notificar sem interromper a partida (tela cheia proibida).
