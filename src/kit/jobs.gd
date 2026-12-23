extends RefCounted
## Background work, the only door to the worker threads. Godot 4.7.2 crashes or hangs at exit when a
## WorkerThreadPool task written in GDScript was never waited for, so every task started here is
## remembered and waited for when the scene tree goes away, whoever quits and however early.

static var stopping := false       # long tasks read this every few milliseconds and return early
static var _open := {}             # task id -> true
static var _hooked := false


## Runs [param work] on a worker thread and returns its id for [method wait] and [method is_done].
static func run(work: Callable, description := "") -> int:
	_hook()
	var id := WorkerThreadPool.add_task(work, false, description)
	_open[id] = true
	return id


## Whether the task has finished; [method wait] will then return at once.
static func is_done(id: int) -> bool:
	return not _open.has(id) or WorkerThreadPool.is_task_completed(id)


## Blocks until the task has finished and forgets it. Safe to call twice.
static func wait(id: int) -> void:
	if _open.erase(id):
		WorkerThreadPool.wait_for_task_completion(id)


## Asks every task to stop and waits for all of them.
static func finish() -> void:
	stopping = true
	for id: int in _open.keys():
		wait(id)


static func _hook() -> void:
	if _hooked:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		_hook.call_deferred()  # started before the main loop exists
		return
	_hooked = true
	tree.root.tree_exiting.connect(finish)
