extends Node

signal scene_loaded(scene_id: String)
signal scene_beat_completed(beat_index: int)
signal choices_displayed(choices: Array)
signal choice_made(choice_index: int)

signal dialogue_started(speaker: String)
signal dialogue_text_displayed(text: String)
signal dialogue_completed

signal vars_updated(vars: Dictionary)
signal npc_updated(npc: Dictionary)
signal variable_changed(var_name: String, old_val: int, new_val: int)

signal game_started
signal game_paused
signal game_resumed
signal ending_reached(ending_id: String)

signal ui_show_start_screen
signal ui_show_ending_screen(ending_id: String)
signal ui_show_settings
signal ui_show_gallery
