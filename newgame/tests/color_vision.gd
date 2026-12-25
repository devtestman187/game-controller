## How a color looks to the three kinds of color blindness, and how far apart two colors then are. For tests and
## pictures only: the game draws no simulated color.
extends RefCounted

const KINDS: Array[String] = ["protan", "deutan", "tritan"]
## G. M. Machado, M. M. Oliveira and L. A. F. Fernandes, "A Physiologically-based Model for Simulation of Color Vision
## Deficiency", IEEE Transactions on Visualization and Computer Graphics 15(6), 2009: the matrices of severity 1.0, for
## linear RGB, a row each for red, green and blue. Written from memory of the paper's table, not checked against it
## here; each row adds to 1 as it must. The paper's model is weakest for tritan.
const MATRICES: Dictionary[String, Array] = {
	"protan": [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216),
		Vector3(-0.003882, -0.048116, 1.051998)],
	"deutan": [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413),
		Vector3(-0.011820, 0.042940, 0.968881)],
	"tritan": [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602),
		Vector3(0.004733, 0.691367, 0.303900)],
}


## The color as that kind sees it, rounded to 8 bits a channel like a color on a screen.
static func seen(color: Color, kind: String) -> Color:
	var light := color.srgb_to_linear()
	var rgb := Vector3(light.r, light.g, light.b)
	var rows: Array = MATRICES[kind]
	var out := Color.BLACK
	for channel in 3:
		var row: Vector3 = rows[channel]
		out[channel] = clampf(row.dot(rgb), 0.0, 1.0)
	var shown := out.linear_to_srgb()
	return Color8(roundi(shown.r * 255.0), roundi(shown.g * 255.0), roundi(shown.b * 255.0))
