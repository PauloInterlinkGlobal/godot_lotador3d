# godot_lotador3d — Lotador (Godot 4.8)

Jogo de lotador de táxi em Luanda: o jogador (lotador) chama passageiros na
paragem, eles entram no táxi-lotação e o táxi parte. Rondas de 180 s com
dinheiro (Kz), XP/nível, energia para correr e controlos móveis (joystick).

## Versão 3D / 2.5D (atual)

O jogo foi migrado de 2D para **3D completo com apresentação 2.5D**:
mundo, física, câmara, luzes e o táxi são 3D de verdade, enquanto as
personagens mantêm as spritesheets originais como billboards animados
no espaço 3D. Assim não se perdeu arte nem gameplay — HUD, controlos
mobile, áudio ambiente e toda a lógica de jogo são os mesmos.

- **Cena principal:** `scenes/game_3d.tscn` (a antiga `scenes/game.tscn` 2D
  continua no projeto para referência/rollback).
- **Câmara:** `Camera3D` em perspetiva (FOV 55) a ~15 m de altura e 11 m a sul
  do jogador, a olhar para norte — o enquadramento oblíquo "2.5D" original,
  agora com profundidade, sombras e névoa. Ajuste `offset`/`look_offset` em
  `scripts/follow_camera_3d.gd`.
- **Táxi:** modelo GLB real `assets/sprites/hiace_van.glb` (Toyota Hiace),
  escalado automaticamente para ~4,9 m em `scripts/taxi_3d.gd`.
  Se a van aparecer de costas, mude **Van Yaw Degrees** para `-90`
  (ou some 180) no Inspector.
- **Personagens:** `AnimatedSprite3D` com billboard vertical e as mesmas
  animações/rects das cenas 2D, montados em runtime por
  `scripts/sprite_frames_builder.gd` a partir de `player_sheet.png`,
  `walk.png` e `character-spritesheet.png`. Para mudar a altura, ajuste
  `PIXEL_SIZE` em `player_3d.gd`/`passenger_3d.gd`/`npc_3d.gd`.
- **Mundo:** cenário construído por código em `scripts/world_3d.gd`
  (estrada com faixa/passadeiras/baía do táxi, passeios, abrigo de paragem,
  prédios com janelas, árvores, banca de mercado, skyline ao fundo).
- **Rótulos de destino:** `scripts/destination_label_3d.gd` (Label3D +
  pílula/barra em quads billboard) — equivalente ao rótulo 2D original.
- **Gameplay:** `scripts/game_manager_3d.gd` mantém rondas de 180 s,
  recompensa/XP por táxi lotado, energia de corrida e HUD idênticos ao 2D.

### Controlos

| Ação | Teclado | Mobile |
| --- | --- | --- |
| Mover | WASD / setas | Joystick virtual |
| Correr | Shift | Botão CORRER |
| Chamar passageiro | Espaço (perto dele) | Botão CHAMAR |

### Camadas de física 3D (`project.godot`)

`1 World` · `2 Player` · `3 Taxi` · `4 Passenger` — o jogador colide com o
mundo e com o táxi; o táxi atravessa os limites leste/oeste ao entrar/sair;
a `BoardingZone` só deteta passageiros e a `CallRange` só deteta o jogador.

### Voltar ao 2D

Em `project.godot`, troque `run/main_scene` de volta para
`res://scenes/game.tscn`. As versões 2D (`player.gd`, `taxi.gd`,
`passenger.gd`, etc.) ficaram intactas.

### Validação

Sintaxe GDScript e integridade das cenas (recursos/referências) foram
validadas automaticamente. O sandbox de desenvolvimento não tem binário
do Godot para correr o jogo — abra o projeto no Godot 4.8 e pressione
**F5**; verifique sobretudo a orientação da van (ver Van Yaw acima).

## Próximos passos sugeridos

1. Modelos 3D/personagens com rig para o lotador, passageiro e NPC
   (substituir os billboards mantendo a mesma API de movimento).
2. Tráfego de fundo na estrada e outros táxis como obstáculos.
3. Sons 3D posicionais (motor do táxi, buzina ao partir).
4. Camera shake / zoom dinâmico quando o táxi parte.
