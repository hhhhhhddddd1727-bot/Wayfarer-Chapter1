extends SceneTree
var failures := 0
var checks := 0
var capture: AudioEffectCapture
func _initialize():call_deferred("run")
func check(ok: bool,label: String):
 checks+=1
 print("GRAND_AUDIO: ",label," -> ",ok)
 if not ok:failures+=1;push_error(label)
func rms()->float:
 var pcm=capture.get_buffer(capture.get_frames_available())
 var sum:=0.0
 for sample in pcm:sum+=sample.length_squared()*.5
 return sqrt(sum/maxi(pcm.size(),1))
func measure(at: float)->float:
 current_scene.seek(at)
 await create_timer(.35).timeout
 capture.clear_buffer()
 await create_timer(.35).timeout
 return rms()
func run():
 if DisplayServer.get_name()=="headless":quit(1);return
 var prefs=root.get_node("Preferences")
 var original: Dictionary=prefs.values.duplicate(true)
 prefs.values=prefs.DEFAULTS.duplicate(true)
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 capture=AudioEffectCapture.new()
 capture.buffer_length=1
 AudioServer.add_bus_effect(0,capture)
 change_scene_to_file("res://scenes/opening_cinematic.tscn")
 for i in 6:await process_frame
 var level:=await measure(103)
 check(level>.0001,"sound before silence RMS %.9f" % level)
 level=await measure(108)
 check(level<.00001,"complete silence RMS %.9f" % level)
 level=await measure(111)
 check(level>.0001,"sound returns after silence RMS %.9f" % level)
 current_scene.seek(41)
 await create_timer(.2).timeout
 prefs.values.music=0.0
 prefs.apply()
 prefs.values.sfx=0.0
 prefs.apply()
 capture.clear_buffer()
 await create_timer(.3).timeout
 level=rms()
 check(level<.00001,"Music and SFX zero mute all cinematic audio RMS %.9f" % level)
 prefs.values.music=.7
 prefs.apply()
 capture.clear_buffer()
 await create_timer(.3).timeout
 check(rms()>.0001,"restoring only Music restores score")
 prefs.values.master=0.0
 prefs.apply()
 capture.clear_buffer()
 await create_timer(.3).timeout
 check(AudioServer.is_bus_mute(0),"Master zero sets engine output bus mute (capture is upstream of Master attenuation)")
 prefs.values.master=.85
 prefs.values.music=0.0
 prefs.values.sfx=.9
 for language in ["en","zh_CN"]:
  prefs.values.language=language
  prefs.apply()
  root.get_node("Localisation").apply_preferences()
  current_scene.seek(166)
  current_scene.effects.stop()
  await create_timer(.3).timeout
  capture.clear_buffer()
  await create_timer(.3).timeout
  level=rms()
  check(current_scene.narration.playing and level>.0001,"isolated %s remembered voice reaches mixer RMS %.9f" % [language,level])
 prefs.values=original
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 print("GRAND_AUDIO_RESULT: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
