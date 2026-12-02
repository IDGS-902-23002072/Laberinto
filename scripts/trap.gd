extends Area3D
## Base de las trampas dinámicas. Gestiona el daño, el enfriamiento, el
## empujón al jugador y los helpers para construir la geometría procedural.

signal trap_hit(trap: Node)

@export var trap_label := "Trampa"
@export var damage_interval := 1.4
@export var knockback := 0.0

var _bodies: Array[Node3D] = []
var _cooldown := 0.0
var _time := 0.0
var _active := true
var _was_active := false


func _ready() -> void:
	add_to_group("traps")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build()


func _process(delta: float) -> void:
	if not GameState.running:
		return
	_time += delta
	_tick(delta)
	var active := is_active()
	if active and not _was_active:
		_on_activate()
	_was_active = active
	_cooldown = maxf(_cooldown - delta, 0.0)
	if active and _cooldown <= 0.0:
		for body in _bodies.duplicate():
			if is_instance_valid(body):
				trigger_damage(body)
				break


func trigger_damage(body: Node3D) -> void:
	if not GameState.running or not is_active() or _cooldown > 0.0:
		return
	if body == null or not is_instance_valid(body) or not body.is_in_group("player"):
		return
	if not body.has_method("take_damage"):
		return
	var lives_before := GameState.lives
	body.take_damage()
	_cooldown = damage_interval
	if GameState.lives != lives_before:
		_apply_knockback(body)
		trap_hit.emit(self)
		_on_hit(body)


func is_active() -> bool:
	return _active


func _build() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _on_activate() -> void:
	pass


func _on_hit(_body: Node3D) -> void:
	pass


func _apply_knockback(body: Node3D) -> void:
	if knockback <= 0.0 or not (body is CharacterBody3D):
		return
	var away := global_position - body.global_position
	away.y = 0.0
	if away.length_squared() > 0.01:
		(body as CharacterBody3D).velocity += away.normalized() * knockback


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and not _bodies.has(body):
		_bodies.append(body)


func _on_body_exited(body: Node3D) -> void:
	_bodies.erase(body)


func make_material(color: Color, emission: Color = Color(0, 0, 0, 0), energy: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.35
	material.roughness = 0.6
	if energy > 0.0:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = energy
	return material


func make_cylinder(name: String, position: Vector3, radius: float, height: float, material: Material, parent: Node = self, top_radius: float = -1.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius if top_radius < 0.0 else top_radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 16
	mesh.mesh = cylinder
	mesh.material_override = material
	parent.add_child(mesh)
	mesh.position = position
	return mesh


func make_box(name: String, position: Vector3, size: Vector3, material: Material, parent: Node = self) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	parent.add_child(mesh)
	mesh.position = position
	return mesh


func make_ring(name: String, position: Vector3, inner: float, outer: float, material: Material, parent: Node = self) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 20
	torus.ring_segments = 8
	mesh.mesh = torus
	mesh.material_override = material
	parent.add_child(mesh)
	mesh.position = position
	return mesh


func add_collision(shape: Shape3D, position: Vector3, rotation: Vector3 = Vector3.ZERO) -> CollisionShape3D:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = position
	collision.rotation = rotation
	add_child(collision)
	return collision


func make_collision(radius: float, height: float, y: float = 0.7) -> void:
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	add_collision(cylinder, Vector3(0, y, 0))
