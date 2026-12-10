extends RefCounted
## Makes the views of cells for the views of rows and tables; kept apart from the cell views so that no script of the
## views refers back to one that refers to it.

const CellView := preload("cell_view.gd")
const ValueView := preload("value_view.gd")
const BarView := preload("bar_view.gd")


## What shows [param cell] on one panel; null for no cell.
static func make(cell: DebugPanelCell) -> CellView:
	if cell is DebugPanelBar:
		return BarView.new(cell)
	if cell is DebugPanelValue:
		return ValueView.new(cell)
	return null
