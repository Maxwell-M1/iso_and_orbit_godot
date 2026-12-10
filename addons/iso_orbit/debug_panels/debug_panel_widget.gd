@tool
@abstract
class_name DebugPanelWidget
extends Resource
## A block of a [DebugPanelLayout]: a [DebugPanelSection], [DebugPanelChips], [DebugPanelGraph], [DebugPanelTable] or
## [DebugPanelLog]. The blocks of a panel go from top to bottom. A widget is a description: several panels may share
## it, and each panel keeps its own state of it.

## Where the widget's own data is in the panel's data, as [member DebugPanelCell.path] says it; the paths of its
## cells start there. A panel that shows a node can so give each widget a method of the node, for example
## [code]get_debug_facts()[/code] and [code]get_debug_log()[/code]: each method is called once a refresh, however
## many widgets name it. Empty: the panel's data.
@export var path := ""
