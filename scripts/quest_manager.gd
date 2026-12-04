extends Node
class_name QuestManager

signal quest_updated(title: String, description: String, completed: bool)

var quests: Array[Dictionary] = [
    {"id":"village_arrival","title":"الوصول إلى القرية","description":"توجّه إلى ساحة القرية وتعرّف على المكان.","completed":false},
    {"id":"meet_amina","title":"لقاء أمينة","description":"تحدث مع أمينة قرب منزلها.","completed":false},
    {"id":"supply_box","title":"مؤونة للعائلة","description":"اعثر على صندوق المؤن في الساحة.","completed":false}
]
var active_index := 0

func _ready() -> void:
    _emit_current()

func get_current_quest() -> Dictionary:
    if active_index >= quests.size():
        return {"title":"اكتملت مهام النموذج","description":"يمكنك مواصلة الاستكشاف.","completed":true}
    return quests[active_index]

func complete_quest(quest_id: String) -> bool:
    if active_index >= quests.size() or str(quests[active_index].id) != quest_id:
        return false
    quests[active_index].completed = true
    active_index = mini(active_index + 1, quests.size())
    _emit_current()
    return true

func get_progress() -> Dictionary:
    var completed_count := 0
    for quest in quests:
        if bool(quest.completed):
            completed_count += 1
    return {
        "completed": completed_count,
        "total": quests.size(),
        "ratio": float(completed_count) / float(maxi(quests.size(), 1))
    }

func get_active_id() -> String:
    if active_index >= quests.size():
        return ""
    return str(quests[active_index].id)

func get_completed_ids() -> Array[String]:
    var ids: Array[String] = []
    for quest in quests:
        if bool(quest.completed):
            ids.append(str(quest.id))
    return ids

func is_quest_completed(quest_id: String) -> bool:
    for quest in quests:
        if str(quest.id) == quest_id:
            return bool(quest.completed)
    return false

func restore_completed(ids: Array) -> void:
    for quest in quests:
        quest.completed = ids.has(str(quest.id))
    active_index = 0
    while active_index < quests.size() and bool(quests[active_index].completed):
        active_index += 1
    _emit_current()

func _emit_current() -> void:
    var quest := get_current_quest()
    quest_updated.emit(str(quest.title), str(quest.description), bool(quest.completed))
