---
tags: [blightborn, core]
status: em-progresso
---

# Questões em Aberto

Decisões pendentes. Ao decidir, registre a resposta, a data e mova o item para **Decididas**.

## Pendentes

### Técnicas
- [ ] **Co-op** — local, online ou ambos? Quantos jogadores?
- [ ] **Plataformas-alvo** — PC? Consoles? Steam Deck?

### Arte
- [ ] **Resolução base** — tamanho de tile isométrico (ex.: 32×16, 64×32) e altura padrão de sprite de personagem. *Em uso: viewport 640×360, tile 64×32, quadro de personagem 64×64 com cerca de 34 px de altura (ver [[Pipeline de Arte]]).*
- [ ] **Paleta** — paleta fixa/limitada? Quantas cores?
- [x] **Direções de sprite** — decidido em 2026-12-01: **uma** (de lado, olhando para a direita; o jogo espelha). A câmera virou [[Visao Lateral|lateral, de plataforma]].

### Design
- [ ] **Quantidade de heróis** no lançamento / na vertical slice.
- [ ] **Morte e punição** — o que se perde ao morrer?
- [ ] **Liberação de classes e habilidades** — tudo aberto desde o início (como está) ou conquistado? Ver [[Classes e Habilidades]].
- [ ] **Nome do recurso das habilidades** — "mana" ou algo do mundo (praga, fé)?

## Decididas
- [x] **Estrutura do mundo** — **salas interligadas pelas bordas** a partir do Refúgio, com chefes do mundo e pensadas para o co-op. Pedido por Italo em 2026-12-02. Ver [[Mundo e Salas]].
- [x] **Recursos de combate** — ~~fôlego~~ (removido em 2026-12-02) e **mana** (habilidades; só enche em combate). Mana pedida por Italo em 2026-12-01. Ver [[Classes e Habilidades]].
- [x] **Classes** — cada herói tem **4 classes equiparadas**, de escolha livre, cada uma com arma e 4 habilidades. Pedido por Italo em 2026-12-01. Ver [[Classes e Habilidades]].
- [x] **Engine** — **Godot 4 (4.4+), GDScript tipado.** Decidido por Italo em 2026-11-30. Motivos e configuração em [[Arquitetura do Projeto]].

## Relacionados
- [[GDD - Visao Geral]]
- [[Home]]
