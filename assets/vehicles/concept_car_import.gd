@tool
extends EditorScenePostImport
# Убираем из модели то, что игра не показывает: передние колёса (их заменяют копии задних),
# дворники, логотипы, педали и двигатель под капотом — сборка становится заметно легче.
const DROP := ["WheelFrontL", "WheelFrontR", "BodyWindshieldWipers", "BodyWindshieldWipersBase",
	"License Plate", "InteriorSteeringEmblem", "Engine", "InteriorPedalAccel", "InteriorPedalAccelArm",
	"InteriorPedalBrake", "InteriorPedalBrakeArm", "WheelRearLBrakePad", "WheelRearRBrakePad"]

func _post_import(scene: Node) -> Object:
	for n in DROP:
		var node := scene.find_child(n, true, false)
		if node:
			node.get_parent().remove_child(node)
			node.free()
	return scene
