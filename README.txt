MATLAB: R2026a
Toolboxes: Curve Fitting Toolbox

The code has to be run from the src folder.

There are three files to run: app.m, main.m and validation.m

app.m opens the application, which compares up to three simulations on the same circuit.

main.m runs one simulation without the application (Spa with wind) and plots the track, its curvature, all the passes, the wind and the comparison with F1 data.

validation.m compares the simulation with F1 data on all the tracks defined in the track list.


FOLDERS

src/model         physics: track, car, tyres, weather and the simulation itself
src/gui           windows of the application and the list of its parameters
src/utils         plots, used by the application and by the scripts
data/track        circuits (centre line, race line, altitude)
data/validation   real F1 laps used for the comparison
demo              simulations of the three demonstrations, to import in the application
report            report and project proposal

fastf1_elevation.py and fastf1_validation.py are Python scripts that get the height of the tracks and the real laps from FastF1 (the lap of Catalunya comes from TracingInsights). They are not needed to run the project.


DEMONSTRATIONS

1. Run app from the src folder.
2. Choose the circuit first, because the air pressure in the files is the one of this circuit.
3. Click on "Import" and choose the first file. Click on "Duplicate" to add a simulation, and import the next file in it.
4. Click on "Run simulations".

Demo 1: rear wing on Monza (demo/demo1_rear_wing_monza)
  1_wing_100            1:20.433   base car
  2_wing_50             1:19.938   less drag, faster on the straights
  3_wing_0              1:20.736   not enough downforce in the corners

Demo 2: wind of 5 m/s on Spa (demo/demo2_wind_spa)
  1_wind_west           1:40.246   tailwind on most of the fast parts
  2_wind_east           1:42.821   headwind on most of the fast parts
  3_no_wind             1:41.506

Demo 3: rain on Silverstone (demo/demo3_rain_silverstone)
  1_soft_dry            1:24.840
  2_soft_wet            1:43.878   soft tyres on a wet track
  3_intermediate_wet    1:38.384   intermediate tyres on the same wet track


NOTE

We also tried to use the FastF1 positions as the race line. Their points are typically 16 to 23 m apart and not exact, which creates false corners: the laps were 2.6 to 15.4 s slower on the 5 circuits that we tested. This is why we kept the TUMFTM race line.
