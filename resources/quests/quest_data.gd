class_name QuestData
extends Resource
## Data definition for a main or side quest in The Three Seals of Oakvale.

@export var id: StringName = &""
@export var title: String = ""
@export var description: String = ""
@export var is_main: bool = true
@export var objective_text: String = ""
@export var target_count: int = 1
@export var reward_summary: String = ""
