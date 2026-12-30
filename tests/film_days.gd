extends "res://tests/film.gd"
# Every scene of ordinary weeks, match days and Manager Career, from the first shot to the last.

func run():
	Saga._load()
	await _play(begin(),Saga.plans.keys().filter(func(k): return k.begins_with("day ") or k.begins_with("match ")),150)
	await _play(begin("manager"),Saga.plans.keys().filter(func(k): return k.begins_with("manager ")),25)
	print("Film: every scene of ordinary weeks, match days and managers passed")
	quit()
