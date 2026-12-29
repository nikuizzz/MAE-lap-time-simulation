clear; clc; close all;
addpath("model", "utils");

vehicle = buildSimulationVehicle(733, 695e3, 1.8);     % mass (kg), power (W), tyre friction (-)

trackList = ["Catalunya", "Monza", "Spa", "Silverstone", "Suzuka", "Shanghai"];

for trackName = trackList
    track = Track(trackName);

    compare = true;

    weather = Weather(15, track.AirPressure);          % temperature (°C), air pressure (hPa), dry air
    simulation = SimulationWrapper(Simulation(track, vehicle, weather));

    t = simulation.run(compareWithF1Data=compare);
    lapTime = Utils.formatLapTime(t);

    if ~compare
        fprintf("Lap time (%s): %s\n", trackName, lapTime);
    end
end





