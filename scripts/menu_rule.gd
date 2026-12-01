class_name MenuRule
extends Control
## Un filet décoratif de trois couleurs (vert, jaune, rouge, en clin d'œil au drapeau du Bénin)
## avec un disque de wax au milieu. Il souligne le titre des écrans de fin et le logo.
## Les trois couleurs ne font ici que décorer un trait : ce n'est pas un drapeau.

@export var line_width := 4.0


func _init(width := 360.0, height := 28.0) -> void:
	custom_minimum_size = Vector2(width, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	paint(self, Vector2(0, size.y * 0.5), size.x, line_width)


## Dessine le filet de `x` à `x + width`, centré verticalement sur `at.y`.
static func paint(item: CanvasItem, at: Vector2, width: float, thickness := 4.0) -> void:
	var colors := [UiStyle.BENIN_GREEN, UiStyle.BENIN_YELLOW, UiStyle.BENIN_RED]
	var third := width / 3.0
	item.draw_line(at + Vector2(-1, 0), at + Vector2(width + 1, 0), UiStyle.OUTLINE, thickness + 4.0)
	for i in 3:
		item.draw_line(at + Vector2(third * i, 0), at + Vector2(third * (i + 1), 0), colors[i], thickness)
	MenuDisc.paint(item, at + Vector2(width * 0.5, 0), thickness * 2.6)
