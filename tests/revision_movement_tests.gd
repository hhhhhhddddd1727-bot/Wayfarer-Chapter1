extends SceneTree
var p: CharacterBody3D
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)
func frames(n: int) -> void:
    for i in n:
        await physics_frame
        await process_frame
func clear_inputs() -> void:
    for a in ["move_left","move_right","move_forward","move_back","sprint","jump"]: Input.action_release(a)
func run() -> void:
    var scene := Node3D.new()
    root.add_child(scene)
    current_scene = scene
    var floor_body := StaticBody3D.new()
    scene.add_child(floor_body)
    floor_body.position.y = -0.5
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(1000,1,1000)
    collision.shape = box
    floor_body.add_child(collision)
    p = load("res://scenes/player.tscn").instantiate()
    p.position = Vector3(0,0.1,0)
    scene.add_child(p)
    var enemy: CharacterBody3D = load("res://scenes/enemy.tscn").instantiate()
    enemy.position = Vector3(7,0,-7)
    scene.add_child(enemy)
    enemy.set_physics_process(false)
    await frames(10)
    for locked in [false,true]:
        for yaw in [0.0,PI/2,PI,PI*1.5]:
            for input in [Vector2(0,-1),Vector2(0,1),Vector2(-1,0),Vector2(1,0),Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
                clear_inputs()
                p.targeting.clear()
                p.actions.reset()
                p.stamina = 100
                p.position = Vector3(0,0.04,0)
                p.velocity = Vector3.ZERO
                await frames(8)
                p.camera_pivot.rotation.y = yaw
                p.visual.rotation = Vector3.ZERO
                if locked: p.targeting.target = enemy
                if input.x<0: Input.action_press("move_left")
                if input.x>0: Input.action_press("move_right")
                if input.y<0: Input.action_press("move_forward")
                if input.y>0: Input.action_press("move_back")
                var expected := Basis(Vector3.UP,yaw)*Vector3(input.normalized().x,0,input.normalized().y)
                var origin := p.position
                check(p.actions.request("dodge"),"grounded dodge starts")
                check(p.actions.dodge_direction.dot(expected)>0.999,"captured camera-relative direction")
                clear_inputs()
                # Changing camera during the roll must never recalculate its path.
                p.camera_pivot.rotation.y += PI
                await frames(18)
                var moved := (p.position-origin)*Vector3(1,0,1)
                check(moved.length()>2.0 and moved.normalized().dot(expected)>0.995,"actual displacement agrees in eight directions / four yaw angles / lock modes")
                check(p.actions.dodge_direction.dot(expected)>0.999,"committed direction survives camera change")
    clear_inputs()
    p.targeting.clear()
    p.actions.reset()
    p.stamina=100
    p.position=Vector3(0,0.04,0)
    p.velocity=Vector3.ZERO
    await frames(8)
    p.camera_pivot.rotation.y=0
    p.actions.request("heavy")
    await frames(54)
    Input.action_press("move_right")
    p.actions.request("dodge")
    clear_inputs()
    p.camera_pivot.rotation.y=PI
    await frames(16)
    check(p.actions.state=="dodge" and p.actions.dodge_direction.dot(Vector3.RIGHT)>0.999,"buffered dodge keeps input after release and camera change")
    await frames(60)
    check(p.visual.rig.basis.is_equal_approx(Basis.IDENTITY),"full-body rotation settles after dodge")
    clear_inputs()
    p.actions.reset()
    p.stamina=100
    Input.action_press("move_forward")
    await frames(25)
    check(p.visual.animation_state in ["walk","run"],"locomotion resumes after combat/dodge")
    Input.action_press("jump")
    await frames(4)
    check(not p.is_on_floor() and p.visual.action_pose=="jump","rising pose matches jump")
    Input.action_release("jump")
    await frames(25)
    check(p.visual.action_pose=="fall","falling pose follows vertical velocity")
    await frames(40)
    check(p.is_on_floor() and p.visual.action_pose in ["walk","run"],"landing returns to locomotion")
    clear_inputs()
    print("REVISION_MOVEMENT_RESULT: %d checks, %d failures" % [checks,failures])
    quit(1 if failures else 0)
