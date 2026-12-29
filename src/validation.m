clear; clc; close all;

body = AerodynamicSurface(-2.20, 1.56, 1);
wing = AerodynamicSurface(-2.68, 0, 1);
vehicle = PointMassVehicle(733, body, wing, 1.8, 695e3, 0.96);

trackList = ["Catalunya", "Monza", "Spa", "Silverstone", "Suzuka", "Shanghai"];

for trackName = trackList
    track = Track(trackName);

    compare = true;

    simulation = SimulationWrapper(Simulation(track, vehicle));

    t = simulation.run(compareWithF1Data=compare);
    lapTime = Utils.formatLapTime(t);

    if ~compare
        fprintf("Lap time (%s): %s\n", trackName, lapTime);
    end
end





