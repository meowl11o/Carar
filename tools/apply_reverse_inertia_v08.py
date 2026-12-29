#!/usr/bin/env python3
import pathlib,sys
p=pathlib.Path(sys.argv[1])/'scripts/vehicle_dynamics.gd';s=p.read_text()
old='  longitudinal=clampf(longitudinal,-5.7,22.5*road_value)'
if old not in s:raise SystemExit('reverse speed anchor absent (already patched?)')
s=s.replace('  # Tire rolling resistance is small under load; neutral coasts naturally.', '''  # Reverse gear cannot propel faster than its normal cap, but a rotating
  # or rebounding chassis may already carry faster backwards momentum.
  # Such momentum coasts down by the same physical drag/braking, never snaps.
  if longitudinal<-5.7 and gas<0. and not braking:drive_force=0.
  # Tire rolling resistance is small under load; neutral coasts naturally.''',1)
s=s.replace(old,'  longitudinal=clampf(longitudinal,minf(-5.7,old_long),22.5*road_value)',1)
p.write_text(s)
print('Preserved existing backward momentum with unchanged reverse gear cap:',p)
