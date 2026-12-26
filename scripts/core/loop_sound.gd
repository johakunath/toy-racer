class_name LoopSound
## A sound effect that goes on and on until its player is stopped.
## Always a copy: a loaded sound is shared by everybody, and whoever plays it once
## (UiKit.play, RescueJob.say) would never hear the end of it if somebody else had looped it.

static func of(sound: String) -> AudioStreamWAV:
	var wav := (load("res://assets/sfx/%s.wav" % sound) as AudioStreamWAV).duplicate() as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = int(wav.get_length() * wav.mix_rate)
	return wav
