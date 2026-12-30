MATLAB: R2026a
Toolboxes: Curve Fitting Toolbox

The code has to be run from the src folder.

There are four files that can be run: app.m, main.m, validation.m and studies.m

app.m : main GUI
main.m : runs one simulation without the application
validation.m : compares the simulation with F1 data on all the tracks defined in the track list.
studies.m : effect of the rear wing, the air density, the wind and the rain on the lap time (figures 6 and 7, tables 4 and 5 of the report). Takes about 8 minutes.


FOLDERS

src/model         Physics: track, car, tyres, weather and the simulation itself
src/gui           GUI windows
src/utils         Plot class used by the application and by the scripts
data/track        circuit data (centre line, race line, altitude)
data/validation   real F1 laps used for the comparison
demo              simulations used in demo
report            project proposal, draft report, the final report and the demonstration video

DEMONSTRATIONS

To run the same demonstrations as in the demo:

1. Run app from the src folder
2. Choose the circuit
3. Click on "Import" and choose the first setup file. Then duplicate it and import the next file into the new simulation
4. Run the simulations

Demo 1: rear wing on Monza (demo/demo1_rear_wing_monza)
  1_wing_100            1:20.433   base car
  2_wing_50             1:19.938   less drag, faster on the straights
  3_wing_0              1:20.736   not enough downforce in the corners

Demo 2: wind of 5 m/s on Spa (demo/demo2_wind_spa)
  1_wind_northwest      1:40.390   tailwind on most of the fast parts
  2_wind_southeast      1:42.967   headwind on most of the fast parts
  3_no_wind             1:41.506

Demo 3: rain on Silverstone (demo/demo3_rain_silverstone)
  1_soft_dry            1:24.840
  2_soft_wet            1:43.878   soft tyres on a wet track
  3_intermediate_wet    1:38.384   intermediate tyres on the same wet track