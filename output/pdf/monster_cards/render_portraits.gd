extends SceneTree
const Art = preload("res://game/presentation/dice_expedition_art.gd")
const Monsters = preload("res://game/presentation/dice_expedition_monsters.gd")
func _initialize() -> void:
    run.call_deferred()
func run() -> void:
    var vp := SubViewport.new()
    vp.size = Vector2i(1200, 1000)
    vp.own_world_3d = true
    vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    vp.transparent_bg = true
    vp.msaa_3d = Viewport.MSAA_4X
    root.add_child(vp)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color(0, 0, 0, 0)
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color.WHITE
    env.environment.ambient_light_energy = 0.65
    vp.add_child(env)
    var cam := Camera3D.new()
    cam.projection = Camera3D.PROJECTION_ORTHOGONAL
    cam.size = 1.7
    vp.add_child(cam)
    cam.position = Vector3(0, 1.15, 3.4)
    cam.look_at(Vector3(0, 0.50, 0))
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-35, -30, 0)
    light.light_energy = 1.4
    vp.add_child(light)
    var files: Array[String] = []
    for zone: int in range(3):
        for profile: int in range(3):
            var title: String = Monsters.NAMES[zone][profile]
            var model := Art.monster(title)
            model.rotation.y = PI + 0.25
            vp.add_child(model)
            for frame: int in range(4):
                await process_frame
            await RenderingServer.frame_post_draw
            var path: String = "/Users/carmelodalio/Documents/ChatGPT/GoDot_ Age of Collapse/output/pdf/monster_cards/sprites/" + title.to_lower().replace(" ", "_") + ".png"
            var status := vp.get_texture().get_image().save_png(path)
            if status != OK:
                push_error("Could not save " + path)
                quit(1)
                return
            files.append(path)
            vp.remove_child(model)
            model.free()
    vp.queue_free()
    await process_frame
    print("AGENT_RESULT " + JSON.stringify({"ok": true, "files": files}))
    quit()
