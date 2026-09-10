# Ideias de Gamificação Importadas (Ref: Banlek)

Este documento centraliza as mecânicas de gamificação extraídas dos desenvolvimentos recentes do ecossistema Banlek, adaptadas para gerar alto engajamento no jogo Volta.

## 1. Missões em Etapas Contínuas
Em vez de missões diárias simples ("Faça X"), as missões operam em **etapas (tiers)**.
- **Mecânica:** Uma mesma missão possui metas para `Novato`, `Iniciante`, `Intermediário` e `Veterano`. 
- **Acúmulo:** Quando o jogador bate a meta da etapa 1, o contador **não zera**. Ele continua acumulando para bater a meta da etapa 2. Isso cria retenção de longo prazo, transformando ações diárias em grandes conquistas semanais/mensais.

## 2. Segmentação por Conquista Core
Jogadores são classificados em segmentos (ex: Novato a Veterano) não apenas pelo tempo de conta, mas pelo **maior degrau desbloqueado na sua conquista principal** (no caso do Banlek, eram vendas; no Volta, podem ser vitórias ou nível).
- Essa segmentação dita o custo do Passe de Batalha e as metas das missões diárias, garantindo que veteranos tenham desafios à altura.

## 3. Passe de Batalha (Trilha Grátis vs Premium)
- **Casas Vazias:** A trilha grátis possui intencionalmente casas "vazias" (sem prêmio), projetadas para gerar desejo e empurrar a conversão para a trilha Premium/VIP.
- **Curva Dinâmica:** O custo em XP para alcançar o próximo nível usa uma curva `base + (nivel-1) * incremento`, mas multiplicada pelo segmento do jogador (veteranos precisam de mais XP para o mesmo nível).
- **Overrides:** O Game Design pode sobrescrever o custo ou prêmio de um nível específico manualmente, quebrando a fórmula padrão para momentos especiais.

## 4. Baús (Loot Boxes) Baseados no Servidor
- Os prêmios do Passe de Batalha podem ser "Baús" com raridades predefinidas (Moeda, Raro, Épico, Lendário).
- **Segurança:** O resultado de abrir o baú é **sempre resolvido no servidor** através de uma tabela de pesos, mitigando fraudes no client-side. O cliente apenas anima o resultado.

## 5. Divisão Estrita: XP vs Saldo (Moedas)
Para evitar loops infinitos de progressão, a economia é dividida:
- **Core Gameplay:** Jogar partidas gera tanto XP quanto Saldo (Moedas).
- **Completar Missões:** Gera XP e Saldo.
- **Resgatar Prêmios (Passe/Baú):** Gera **Apenas Saldo**. Resgatar um prêmio nunca pode gerar XP, senão o jogador completaria o passe apenas abrindo baús.
- **Bônus Administrativos:** Bônus dados por LiveOps/Suporte geram apenas Saldo, não interferindo na progressão do Passe.

## 6. Notificações Não Intrusivas (Toasts e Som)
Para não quebrar o fluxo (flow) do jogador durante o gameplay de ação:
- O desbloqueio de conquistas e metas diárias deve gerar um **toast lateral** com um efeito sonoro triunfante, e **nunca um pop-up de tela cheia**.
- Múltiplas conquistas desbloqueadas simultaneamente entram numa fila de exibição (animadas uma a uma).
