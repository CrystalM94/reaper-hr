extends Node
var main
var n := 0

func shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	main.get_viewport().get_texture().get_image().save_png("/tmp/rh_%02d_%s.png" % [n, tag])

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	await wait(1.5); await shot("title")
	main._start_game()
	for night in 3:
		await wait(6.5)
		main.yaw = 30; main.pitch = -15
		await wait(0.5); await shot("room")
		if night == 0:
			main.yaw = 85; main.pitch = 5
			await wait(0.5); await shot("window")
		main._interact("phone")
		await wait(1.5); await shot("dialog")
		while main.state == main.S.DIALOG:
			main._advance_dialog(); main._advance_dialog()
			await wait(0.05)
		main.yaw = 0; main.pitch = -12
		await wait(0.6); await shot("files_ready")
		main._interact("computer")
		await wait(0.6); await shot("computer")
		main._pick(0)
		await wait(0.4); await shot("confirm")
		main._do_reap()
		await wait(6.0); await shot("news")
		main._after_news()
	await wait(3.0); await shot("end")
	get_tree().quit()
