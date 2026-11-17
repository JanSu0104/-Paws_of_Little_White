# scripts/core/EventBus.gd
extends Node

# 事件总线（单例）
# 管理全局信号，解耦组件间通信

# 场景相关信号
signal scene_loaded(scene_id: String)
signal scene_beat_completed(beat_index: int)
signal choices_displayed(choices: Array)
signal choice_made(choice_index: int)

# 对话相关信号
signal dialogue_started(speaker: String)
signal dialogue_text_displayed(text: String)
signal dialogue_completed

# 变量相关信号
signal vars_updated(vars: Dictionary)
signal npc_updated(npc: Dictionary)

# 游戏流程信号
signal game_started
signal game_paused
signal game_resumed
signal ending_reached(ending_id: String)

# UI 相关信号
signal ui_show_start_screen
signal ui_show_ending_screen(ending_id: String)
signal ui_show_settings
signal ui_show_gallery
