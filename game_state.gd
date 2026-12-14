extends Node

signal time_up

var chosen_object := ""
var heart_rate := 70.0
var target_heart_rate := 70.0
var past_time_left := 0.0
var past_active := false
var story_flags := {}
var ending := ""
var trips_taken := 0
var available_objects: Array[String] = []
var offered_objects: Array[String] = []
var used_objects: Array[String] = []

const OBJECTS := {
	"hairclip": {"label": "Hairclip", "seconds": 90.0},
	"sweater": {"label": "Sweater", "seconds": 120.0},
	"painting": {"label": "Painting", "seconds": 45.0},
	"teddy_bear": {"label": "Teddy Bear", "seconds": 75.0},
	"cassette": {"label": "Custom Cassette", "seconds": 105.0},
	"letter": {"label": "Letter", "seconds": 60.0},
}

func _init() -> void:
	reset()

func offer_random_objects() -> void:
	var pool: Array[String] = [
		"hairclip",
		"sweater",
		"painting",
		"teddy_bear",
		"cassette",
		"letter",
	]
	for used in used_objects:
		pool.erase(used)
	pool.shuffle()
	offered_objects.clear()
	for i in range(mini(3, pool.size())):
		offered_objects.append(pool[i])
	_refresh_available_objects()

func _refresh_available_objects() -> void:
	available_objects.clear()
	for object_id in offered_objects:
		if not used_objects.has(object_id):
			available_objects.append(object_id)

func _process(delta: float) -> void:
	heart_rate = lerp(heart_rate, target_heart_rate, delta * 1.5)
	if past_active:
		past_time_left -= delta
		if past_time_left <= 0.0:
			past_active = false
			time_up.emit()

func start_past(object_id: String) -> void:
	chosen_object = object_id
	past_time_left = OBJECTS[object_id]["seconds"]
	past_active = true

func reset() -> void:
	chosen_object = ""
	heart_rate = 70.0
	target_heart_rate = 70.0
	past_time_left = 0.0
	past_active = false
	story_flags.clear()
	ending = ""
	trips_taken = 0
	available_objects.clear()
	offered_objects.clear()
	used_objects.clear()
	offer_random_objects()
