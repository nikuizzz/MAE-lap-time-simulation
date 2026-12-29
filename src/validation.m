clear; clc; close all;

vehicle = buildSimulationVehicle(733, 695e3, 1.8);     % mass (kg), power (W), tyre friction (-)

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





