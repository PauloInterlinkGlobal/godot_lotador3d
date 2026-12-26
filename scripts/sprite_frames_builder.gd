extends RefCounted
## Monta um SpriteFrames a partir de uma spritesheet em grelha (frames lado a lado).
## Permite reutilizar exatamente as mesmas spritesheets/animações do
## jogo 2D (player_sheet.png, walk.png, character-spritesheet.png) no mundo 3D,
## agora através de AnimatedSprite3D com billboard — sem reexportar arte nenhuma.
##
## Uso:
##   var anims := [
##       {"name": "run_down", "speed": 10.0, "loop": true,
##        "rects": FramesBuilder.rects_row(0, 89, 116, 4, 178)},
##   ]
##   sprite.sprite_frames = FramesBuilder.build(sheet_texture, anims)

## Devolve os Rect2 de `count` frames seguidos numa linha da sheet,
## começando em (x_start, y), cada um com frame_w x frame_h pixels.
## Recua 1px de cada lado para evitar "sangramento" de frames vizinhos
## quando o motor gera mipmaps da textura.
static func rects_row(y: float, frame_w: float, frame_h: float, count: int, x_start: float = 0.0) -> Array:
	var rects: Array = []
	for i in count:
		var rect := Rect2(x_start + i * frame_w, y, frame_w, frame_h)
		if frame_w > 4.0 and frame_h > 4.0:
			rect = rect.grow(-1.0)  # encolhe 1px de cada lado
		rects.append(rect)
	return rects


## Cria um SpriteFrames com as animações descritas em `animations`.
## Cada item: {"name": String, "speed": float, "loop": bool, "rects": Array[Rect2]}
static func build(texture: Texture2D, animations: Array) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for anim in animations:
		var anim_name: String = anim.get("name", "anim")
		frames.add_animation(anim_name)
		frames.set_animation_loop(anim_name, bool(anim.get("loop", true)))
		frames.set_animation_speed(anim_name, float(anim.get("speed", 10.0)))
		for rect in anim.get("rects", []):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = rect
			frames.add_frame(anim_name, atlas)
	return frames


## Configura um AnimatedSprite3D como "billboard vertical": o sprite fica
## sempre virado para a câmara (rotação apenas em Y, sem se inclinar),
## mantendo as animações direcionais 2D (cima/baixo/esquerda) legíveis
## na câmara oblíqua do mundo 3D. pixel_size converte pixels em metros:
## altura no mundo = altura_da_frame_px * pixel_size.
static func configure_billboard(sprite: AnimatedSprite3D, pixel_size: float) -> void:
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.pixel_size = pixel_size
	sprite.shaded = false
	sprite.double_sided = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE
