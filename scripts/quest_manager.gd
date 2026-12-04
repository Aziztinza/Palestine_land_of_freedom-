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

func complete_quest(quest_id: String) -> void:
    for i in range(quests.size()):
        if quests[i].id == quest_id and not quests[i].completed:
            quests[i].completed = true
            active_index = mini(i + 1, quests.size())
            _emit_current()
            return

func _emit_current() -> void:
    var quest := get_current_quest()
    quest_updated.emit(str(quest.title), str(quest.description), bool(quest.completed))
