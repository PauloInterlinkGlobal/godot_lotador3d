# Lotador — Godot 4.8

Protótipo de jogo sobre lotadores de táxi nas paragens de Luanda.

## Versão 2.5D (nova)
A branch `feature/2-5d-isometric-prototype` introduz uma experiência 3D com câmara ortográfica isométrica:
- cenário de paragem com estrada, passeios, banca, edifícios e palmeiras;
- lotador controlável com WASD/setas e corrida;
- passageiro que pode ser chamado com Espaço quando o jogador está próximo;
- candongueiro 3D, embarque, partida, recompensa em Kz, energia e cronómetro;
- geometria criada por código, sem dependência de modelos 3D externos.

## Executar
Abrir o projecto no Godot 4.8 e executar (F6/F5). A cena inicial passa a ser `scenes/game_3d.tscn`.

## Controlos
- WASD ou setas: mover
- Shift: correr
- Espaço: chamar passageiro (quando estiver próximo)

## Estado
Esta é uma primeira fatia jogável/prova visual. A versão 2D original continua preservada em `scenes/game.tscn`. Próximas etapas: modelos humanos e candongueiros reais, animações, colisões do cenário, múltiplos passageiros/táxis, IA dos lotadores rivais, fiscais e vendedores, áudio e optimização mobile.
