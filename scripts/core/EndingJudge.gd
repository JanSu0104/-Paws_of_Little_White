## 结局判定器
## 根据累积变量和标记判定玩家进入哪个结局
class_name EndingJudge
extends RefCounted

# 结局ID常量
const ENDING_HEAVEN = "ending_heaven"
const ENDING_HOME = "ending_home"
const ENDING_FREE = "ending_free"
const ENDING_TRUST = "ending_trust"
const ENDING_WILD = "ending_wild"
const ENDING_GUARDIAN = "ending_guardian"
const ENDING_LONE = "ending_lone"
const ENDING_MEMORY = "ending_memory"
const ENDING_DEATH = "ending_death"

# 心软度阈值
const HEART_UMBRELLA = 25
const HEART_SAVED = 40
const HEART_WINDOW = 55
const HEART_HELP = 70


## 判定结局，传入当前状态字典，返回结局ID
static func judge(state: Dictionary) -> String:
	var hp = state.get("hp", 0)
	var health = state.get("health", 0)
	var trust = state.get("trust", 0)
	var wild = state.get("wildness", 0)
	var heart = state.get("heart_softness", 0)
	var flags = state.get("flags", {})

	# 死亡判定优先
	if hp <= 0 or health <= 0:
		return ENDING_DEATH

	# 信任线（信任 ≥ 60）
	if trust >= 60:
		if heart >= HEART_HELP and flags.get("called_help", false):
			return ENDING_HEAVEN
		if flags.get("granny_adopt", false):
			return ENDING_HOME
		if heart >= HEART_WINDOW and flags.get("opened_window", false):
			return ENDING_TRUST
		return ENDING_GUARDIAN

	# 野性线（野性 ≥ 50）
	if wild >= 50:
		if flags.get("led_colony", false):
			return ENDING_WILD
		if flags.get("fear_human", false):
			return ENDING_LONE
		return ENDING_MEMORY

	# 自由线（默认）
	return ENDING_FREE


## 获取结局详细信息
static func get_ending_info(ending_id: String) -> Dictionary:
	var endings_data = DataLoader.load_endings()
	if endings_data.has(ending_id):
		return endings_data[ending_id]
	return {}


## 检查心软度是否触发特定事件
static func check_heart_threshold(heart_value: int) -> Array:
	var unlocked = []
	if heart_value >= HEART_UMBRELLA:
		unlocked.append("umbrella_scene")
	if heart_value >= HEART_SAVED:
		unlocked.append("saved_by_human_scene")
	if heart_value >= HEART_WINDOW:
		unlocked.append("opened_window_scene")
	if heart_value >= HEART_HELP:
		unlocked.append("called_help_scene")
	return unlocked
