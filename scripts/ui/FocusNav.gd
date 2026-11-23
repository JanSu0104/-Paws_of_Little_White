class_name FocusNav
extends RefCounted

## ↑/↓ (or ←/→ for a tab strip) walk a fixed list of controls. Godot computes Tab order for
## children of a Container but not the arrow-key neighbours a visual-novel player expects, so
## each panel chains its own list once it is in the tree.
static func chain(nodes: Array, horizontal: bool = false) -> void:
	var count := nodes.size()
	if count == 0:
		return
	for i in count:
		var node: Control = nodes[i]
		var prev: Control = nodes[(i - 1 + count) % count]
		var next: Control = nodes[(i + 1) % count]
		node.focus_mode = Control.FOCUS_ALL
		if horizontal:
			node.focus_neighbor_left = prev.get_path()
			node.focus_neighbor_right = next.get_path()
		else:
			node.focus_neighbor_top = prev.get_path()
			node.focus_neighbor_bottom = next.get_path()
