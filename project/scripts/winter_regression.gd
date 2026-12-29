extends RefCounted
func visuals(t,g):
 var ground=g.level.realistic.ground_material
 t.check(ground.get_shader_parameter("snow_mask")!=null and ground.get_shader_parameter("snow_tracks")!=null,"real same-world snow coverage and dynamic tyre texture bound")
 for path in ["art/spring_snow_v7.png","art/scans/snow_v7_albedo.png","art/scans/snow_v7_normal.png","art/scans/snow_v7_rough_ao.png"]:
  var tex:Texture2D=load("res://"+path)
  var levels:int=tex.get_image().get_mipmap_count()
  t.check(levels>=9,"seasonal PBR/mask has actual mip chain "+path+" "+str(levels))
 var garage:Vector4=g.level.snow_sample_at(0.,0.)
 var snow:Vector4=g.level.snow_sample_at(-32.,-70.)
 var ice:Vector4=g.level.snow_sample_at(90.,-40.)
 var dryinfo=g.vehicle._surface_info(1.,garage)
 var snowinfo=g.vehicle._surface_info(1.,snow)
 var iceinfo=g.vehicle._surface_info(1.,ice)
 print("SPRING_SURFACES garage=",garage," snow=",snow," ice=",ice," dry_mu=",dryinfo.grip," snow_mu=",snowinfo.grip," ice_mu=",iceinfo.grip)
 t.check(garage.x<.18 and snow.x>.62 and ice.y>.65,"actual world dry garage, snow road and icy pier classification")
 t.check(snowinfo.grip<dryinfo.grip*.82 and iceinfo.grip<snowinfo.grip,"actual mask creates lower snow and ice tyre grip")
 t.check(g.level.water_material.get_shader_parameter("shore_profile")!=null and is_equal_approx(float(g.level.water_material.get_shader_parameter("has_shore_profile")),1.),"shore bathymetry ice bound without replacing real lake camera")
 var inst=g.level.data("instances")
 t.check(inst.get("meadowSnow",[]).size()==265,"265 off-road snowdrifts integrated into seasonal terrain")
 g.graphics.set_value("grade",0,false);t.check(not g.level.env.adjustment_enabled,"neutral grade disables environment color correction")
 g.graphics.set_value("grade",1,false);t.check(g.level.env.adjustment_enabled and g.level.env.adjustment_saturation<1.,"cinematic color grade applies actual environment adjustments")
 g.graphics.set_value("beam",2,false);g.graphics.set_value("blur",2,false)
 t.check(g.spring_fx.blur_layer.layer<g.ui.layer and g.spring_fx.blur_quality==2,"configurable motion postprocess is behind the independent HUD")
 t.check(is_equal_approx(g.lamps[0].light_volumetric_fog_energy,3.) and g.spring_fx.beam_quality==2,"headlamps expose actual volumetric light energy plus fallback")
 g.graphics.apply_preset("high",false)
func run(t,g):
 await g.get_tree().physics_frame
 g.repair_crash_damage();g.paused=true;g.driving=true;g.running=true;g.health=100.;g.fuel=10.
 g.level.snow_tracks.clear();g.wheel_spray.clear_surface_coating()
 g.car.position=Vector3(65.,g.level.wheel_ground_at(65.,-39.)+.20,-39.)
 g.car.rotation=Vector3(0,1.839,0);g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035;g.steering=0.;g.sample_t=0.;g.impact_t=0.
 g.reset_vehicle_motion(0.)
 for i in range(24):g.update_drive(1./60.,0.,0.,true)
 g.impact_t=0.;g.sample_t=0.;g.reset_vehicle_motion(4.5)
 var start:Vector3=g.car.position
 for i in range(75):
  g.update_drive(1./60.,.35,0.,false);g.level.snow_tracks.tick(1./60.)
 var mgr=g.level.snow_tracks
 var contact_count=0;var emission_count=0
 var max_mark=0.
 for c in g.vehicle.wheel_contacts:
  if c.grounded:contact_count+=1
  max_mark=maxf(max_mark,mgr.value_at(c.position).r)
 for active in g.wheel_spray.last_active:
  if active:emission_count+=1
 print("WINTER_DRIVE start=",start," end=",g.car.position," tyre_contacts=",contact_count," emitters=",emission_count," stamps=",mgr.stamp_count," active=",mgr.active.size()," uploads=",mgr.upload_count," marked=",max_mark," surface=",g.vehicle.surface_type)
 t.check(start.distance_to(g.car.position)>3. and g.vehicle.surface_type=="snow","real physical drive over snowy existing road")
 t.check(g.vehicle.wheel_contacts.size()==4 and contact_count>=3 and max_mark>.20 and mgr.stamp_count>30 and mgr.upload_count>0,"moving loaded tyres draw persistent uploaded compressed tracks")
 t.check(emission_count>=2 and g.wheel_spray.emitters.size()==4,"moving grounded wheels activate independent snow particle emitters")
 var count=mgr.stamp_count
 mgr.deposit(g.vehicle.wheel_contacts,Vector3.ZERO);t.check(mgr.stamp_count==count,"parked tyres do not stamp snow")
 g.reset_vehicle_motion(0.);g.wheel_spray.update(1./60.)
 t.check(not g.wheel_spray.last_active.has(true),"parked wheels stop all four emitters")
 var old_strength=max_mark
 var fade_point=g.car.position
 if not g.vehicle.wheel_contacts.is_empty():fade_point=g.vehicle.wheel_contacts[0].position
 # The bounded sparse map decays over time; old actual track pixels diminish.
 var before_total=0.
 for k in mgr.active:
  before_total+=mgr.image.get_pixel(int(k)%mgr.SIZE,int(k)/mgr.SIZE).r
 for i in range(4):mgr.tick(3.1)
 var after_total=0.
 for k in mgr.active:
  after_total+=mgr.image.get_pixel(int(k)%mgr.SIZE,int(k)/mgr.SIZE).r
 t.check(before_total>after_total and before_total>0.,"session snow tracks fade over real time")
 var coat_before:Dictionary=g.wheel_spray.get_coating_state()
 var snow_sum:float=0.
 for value in coat_before.snow:snow_sum+=float(value)
 print("SNOW_COATING actual_drive=",coat_before)
 t.check(snow_sum>.40 and g.wheel_spray.snow_load[0]>.05 and g.wheel_spray.snow_load[3]>.05,"real moving wheels accumulate separately located snow on vehicle")
 t.check(g.save_game() and g.load_game(),"coating is included in backward-compatible game save")
 var coat_replay:Dictionary=g.wheel_spray.get_coating_state();var replay_ok=true
 for n in 4:
  if absf(float(coat_replay.snow[n])-float(coat_before.snow[n]))>.001:replay_ok=false
 t.check(replay_ok,"snow coating replayed into surface shader after load")
 g.paused=true;g.driving=true
 g.wheel_spray.idle_tick(5.)
 var snow_after:float=0.
 for value in g.wheel_spray.snow_load:snow_after+=value
 t.check(snow_after<snow_sum,"parked snow coating thaws rather than accumulating")

 g.hour=19.05;g.level.update_light(g.hour);g.headlight_mode=1;g.running=true;g.animate_cabin(.1)
 t.check(g.lamps[0].visible and g.lamps[1].visible,"actual headlights illuminate at April evening")
 if not g.spring_fx.high_renderer:
  t.check(g.spring_fx.beams.size()==2 and g.spring_fx.beams[0].visible,"OpenGL headlamp beam fallback follows lights")
 g.headlight_mode=2;g.animate_cabin(.1);t.check(not g.lamps[0].visible,"manual headlights off disables actual lights")
 g.paused=false
