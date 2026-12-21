@tool
extends EditorPlugin

var panel: VBoxContainer
var target: Skeleton3D
var reference: Skeleton3D
var bones: ItemList
var status: Label
var fields: Array[SpinBox] = []
var base_rest: Transform3D
var bone_id := -1
var updating := false

func _enter_tree() -> void:
	panel = VBoxContainer.new()
	panel.name = "Mythoria Rig"
	_button("Selecionar esqueleto em edição", _select_target)
	_button("Selecionar esqueleto de referência", _select_reference)
	bones = ItemList.new()
	bones.custom_minimum_size = Vector2(250, 220)
	bones.item_selected.connect(_select_bone)
	panel.add_child(bones)
	for axis in ["X", "Y", "Z"]:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "Rotação local " + axis
		row.add_child(label)
		var spin := SpinBox.new()
		spin.min_value = -180
		spin.max_value = 180
		spin.step = 1
		spin.value_changed.connect(_preview)
		row.add_child(spin)
		fields.append(spin)
		panel.add_child(row)
	_button("Aplicar rotação com Undo", _apply)
	_button("Cancelar prévia", _cancel)
	_button("Copiar orientação do osso de referência", _copy)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(status)
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, panel)

func _exit_tree() -> void:
	_cancel()
	remove_control_from_docks(panel)
	panel.queue_free()

func _button(label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.pressed.connect(action)
	panel.add_child(button)

func _selected_skeleton() -> Skeleton3D:
	var nodes := get_editor_interface().get_selection().get_selected_nodes()
	if nodes.size() == 1 and nodes[0] is Skeleton3D:
		return nodes[0] as Skeleton3D
	status.text = "Selecione um nó Skeleton3D na árvore da cena."
	return null

func _select_target() -> void:
	_cancel()
	var selected := _selected_skeleton()
	if selected == null:
		return
	target = selected
	bone_id = -1
	bones.clear()
	for i in range(target.get_bone_count()):
		bones.add_item(target.get_bone_name(i))
	status.text = "Em edição: " + str(target.name)

func _select_reference() -> void:
	var selected := _selected_skeleton()
	if selected != null:
		reference = selected
		status.text = "Referência: " + str(reference.name)

func _valid() -> bool:
	return is_instance_valid(target) and bone_id >= 0 and bone_id < target.get_bone_count()

func _select_bone(index: int) -> void:
	_cancel()
	bone_id = index
	base_rest = target.get_bone_rest(index)
	_reset_fields()

func _reset_fields() -> void:
	updating = true
	for field in fields:
		field.value = 0
	updating = false

func _preview(_value: float) -> void:
	if updating or not _valid():
		return
	var angles := Vector3(deg_to_rad(fields[0].value), deg_to_rad(fields[1].value), deg_to_rad(fields[2].value))
	var changed := base_rest
	changed.basis = base_rest.basis * Basis.from_euler(angles)
	target.set_bone_rest(bone_id, changed)

func _cancel() -> void:
	if _valid():
		target.set_bone_rest(bone_id, base_rest)
	_reset_fields()

func _apply() -> void:
	if not _valid():
		return
	var changed := target.get_bone_rest(bone_id)
	_commit(changed)

func _commit(changed: Transform3D) -> void:
	target.set_bone_rest(bone_id, base_rest)
	var undo := get_undo_redo()
	undo.create_action("Mythoria: ajustar osso")
	undo.add_do_method(target, "set_bone_rest", bone_id, changed)
	undo.add_undo_method(target, "set_bone_rest", bone_id, base_rest)
	undo.commit_action()
	base_rest = changed
	_reset_fields()
	status.text = "Ajuste aplicado. Salve a cena de trabalho."

func _copy() -> void:
	if not _valid() or not is_instance_valid(reference):
		return
	var index := reference.find_bone(target.get_bone_name(bone_id))
	if index < 0:
		status.text = "Sem osso de mesmo nome. Mapeamento manual será necessário."
		return
	var changed := base_rest
	changed.basis = reference.get_bone_rest(index).basis.orthonormalized().scaled(base_rest.basis.get_scale())
	_commit(changed)
	status.text = "Orientação copiada. Confira e desfaça se houver deformação."
