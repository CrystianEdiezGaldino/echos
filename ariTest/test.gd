extends SceneTree
func _initialize():
 call_deferred("test")
func test():
 var doc = GLTFDocument.new()
 var state = GLTFState.new()
 var err = doc.append_from_file(ProjectSettings.globalize_path("res://../AriMare/Ari.glb"),state)
 if err != OK:
  print(err)
  quit(1)
  return
 var model=doc.generate_scene(state)
 root.add_child(model)
 var player=model.find_children("*","AnimationPlayer",true,false)[0]
 var sk=model.find_children("*","Skeleton3D",true,false)[0]
 print(player.get_animation_list(),sk.get_bone_count())
 for key in player.get_animation_list():
  player.play(key)
  player.advance(0)
  var before=[]
  for i in sk.get_bone_count():before.append(sk.get_bone_pose(i))
  player.advance(player.current_animation_length*0.25)
  var changed=0
  for i in sk.get_bone_count():
   if not before[i].is_equal_approx(sk.get_bone_pose(i)):changed+=1
  print(key," duration ",player.current_animation_length," changed bones ",changed)
 quit()

