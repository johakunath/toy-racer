class_name JobBot extends RefCounted
## The checks' hands at a job of the Kiez-Einsatz: a child who knows what to do. It holds the key
## toward the goal (RescueJob.goals) and taps when it is nearly there, or taps left and right where
## there is nothing to aim at. With "--input=random" it stays away: those keys do the job alone.
##   --lazy=1   first nobody touches anything for LAZY seconds; RescueSmoke fails if the job got done

const LAZY := 45.0
const EVERY := 0.5               ## seconds from tap to tap
const TAP := 0.15                ## ... and how long one is

static func lazy() -> bool:
	return str(Game.smoke_args.get("lazy", "0")) == "1"

static func play(job: RescueJob, _delta: float) -> void:
	if str(Game.smoke_args.get("input", "none")) == "random":
		return
	job.keys.fill(0.0)
	if lazy() and job.worked < LAZY:
		return
	for i in job.keys.size():
		var goal := job.goals[i] if i < job.goals.size() else NAN
		var beat := job.worked + i * 0.21
		var down := fmod(beat, EVERY) < TAP
		if is_nan(goal):
			job.keys[i] = (-1.0 if int(beat / EVERY) % 2 == 0 else 1.0) if down else 0.0
		elif absf(goal) >= 1.0 or down:
			job.keys[i] = -1.0 if goal < 0.0 else 1.0
