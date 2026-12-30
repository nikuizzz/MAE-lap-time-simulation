% Effect of the rear wing, the air density, the wind and the rain on the lap time (sections 4.4 to 4.6 of the report).
% Takes about 8 minutes, because it runs about 800 simulations.
clear; clc; close all;
addpath("model", "utils");

trackList = ["Monza", "Spa", "Silverstone", "Suzuka", "Shanghai", "Austin", "Zandvoort", "Catalunya"];
fontSize = 15;

%% Rear wing level: lap time compared with the base car (figure 6)
wingLevels = 0:10:200;                                 % %, 100 = base car

figure("Position", [50 50 1300 580], "Color", "w");
layout = tiledlayout(2, 4, "TileSpacing", "compact", "Padding", "compact");

for trackName = trackList
    track = Track(trackName);
    weather = Weather(15, track.AirPressure);          % temperature (°C), air pressure (hPa), dry air

    lapTimes = arrayfun(@(level) getLapTime(track, weather, 1.8, level), wingLevels);
    delta = lapTimes - lapTimes(wingLevels == 100);
    [bestDelta, best] = min(delta);
    fprintf("%-12s best rear wing level: %d %% (%+.3f s)\n", trackName, wingLevels(best), bestDelta);

    ax = nexttile; hold on; grid on;
    plot(wingLevels, delta, "LineWidth", 1.8);
    plot(wingLevels(best), bestDelta, ".", "MarkerSize", 26);
    text(wingLevels(best), bestDelta - 0.2, sprintf("best: %d %%", wingLevels(best)), ...
        "HorizontalAlignment", "center", "VerticalAlignment", "top", "FontSize", fontSize);
    yline(0, "--");
    xlim([0 200]); ylim([-1.5 3]); xticks(0:50:200); yticks(-1:3);
    title(trackName);
    ax.FontSize = fontSize;
end
xlabel(layout, "Rear wing level (%), 100 = base car", "FontSize", fontSize + 1);
ylabel(layout, "Lap time compared with the base car (s)", "FontSize", fontSize + 1);

%% Air density: lap time of the base car and best rear wing level (figure 7)
densities = 0.95:0.05:1.30;                            % kg/m^3
wingLevels = 20:10:200;                                % %

figure("Position", [50 50 1300 500], "Color", "w");
tiledlayout(1, 2, "TileSpacing", "compact", "Padding", "compact");
lapTimeAx = nexttile; hold on; grid on;
wingAx = nexttile; hold on; grid on;

for trackName = ["Catalunya", "Monza", "Spa"]
    track = Track(trackName);
    lapTimes = zeros(numel(densities), numel(wingLevels));

    for i = 1:numel(densities)
        % Pressure that gives this density at 15 °C with dry air (hPa)
        pressure = densities(i) * Weather.R_DRY_AIR * (15 + 273.15) / 100;
        weather = Weather(15, pressure);
        lapTimes(i, :) = arrayfun(@(level) getLapTime(track, weather, 1.8, level), wingLevels);
    end

    baseCar = lapTimes(:, wingLevels == 100);
    delta = baseCar - baseCar(abs(densities - 1.20) < 1e-9);
    bestLevels = arrayfun(@(i) interpolateBestLevel(wingLevels, lapTimes(i, :)), 1:numel(densities));

    plot(lapTimeAx, densities, delta, "LineWidth", 1.8, "DisplayName", trackName);
    plot(wingAx, densities, bestLevels, ".-", "LineWidth", 1.8, "MarkerSize", 20, "DisplayName", trackName);
    fprintf("%-12s air density of 0.95 kg/m^3: %+.2f s, best rear wing level %.0f %%\n", trackName, delta(1), bestLevels(1));
end

yline(lapTimeAx, 0, "--", "HandleVisibility", "off");
ylabel(lapTimeAx, "Lap time compared with 1.20 kg/m³ (s)");
ylabel(wingAx, "Best rear wing level (%)");
ylim(wingAx, [0 200]);
for ax = [lapTimeAx, wingAx]
    xlabel(ax, "Air density (kg/m³)");
    xlim(ax, [0.95 1.30]); xticks(ax, densities);
    ax.FontSize = fontSize;
end
legend(lapTimeAx, "Location", "northeast");
legend(wingAx, "Location", "southwest");

%% Wind of 5 m/s from 8 directions (table 4) and tyres in the rain (table 5)
directions = enumeration("WindDirection")';
conditions = enumeration("TrackCondition")';
tyres = [Tyre.SOFT, Tyre.INTERMEDIATE, Tyre.WET];
lapTimePercent = zeros(numel(conditions), numel(tyres), numel(trackList));

for n = 1:numel(trackList)
    track = Track(trackList(n));
    weather = Weather(15, track.AirPressure);
    baseLapTime = getLapTime(track, weather, 1.8, 100);

    % Wind
    delta = arrayfun(@(direction) ...
        getLapTime(track, Weather(15, track.AirPressure, 0, 5, direction), 1.8, 100), directions) - baseLapTime;
    [bestDelta, best] = min(delta);
    [worstDelta, worst] = max(delta);
    fprintf("%-12s wind of 5 m/s: best %+.3f s (%s), worst %+.3f s (%s)\n", ...
        trackList(n), bestDelta, string(directions(best)), worstDelta, string(directions(worst)));

    % Rain
    for c = 1:numel(conditions)
        for k = 1:numel(tyres)
            mu = tyres(k).getFrictionCoefficient(conditions(c));
            lapTimePercent(c, k, n) = 100 * getLapTime(track, weather, mu, 100) / baseLapTime;
        end
    end
end

fprintf("\nMean lap time of all the circuits, in %% of the dry lap on soft tyres\n");
disp(array2table(round(mean(lapTimePercent, 3), 1), ...
    "RowNames", string(conditions), "VariableNames", string(tyres)));

%% Functions
% Lap time of the base car with another friction coefficient and rear wing level
function lapTime = getLapTime(track, weather, mu, wingLevel)
    vehicle = buildSimulationVehicle(733, 695, mu, PointMassVehicle.MIN_FUEL_LOAD, wingLevel);
    [~, ~, lapTime] = Simulation(track, vehicle, weather).getResults();
end

% Best level between two steps: lowest point of the parabola through the fastest lap and its two neighbours
function level = interpolateBestLevel(levels, lapTimes)
    [fastest, i] = min(lapTimes);
    i = min(max(i, 2), numel(levels) - 1);
    points = i-1:i+1;
    p = polyfit(levels(points), lapTimes(points) - fastest, 2);
    level = min(max(-p(2) / (2 * p(1)), levels(1)), levels(end));
end
