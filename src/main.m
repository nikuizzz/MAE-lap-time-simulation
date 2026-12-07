clear; clc; close all;

track = Track("Catalunya");
body = AerodynamicSurface(-2.20, 1.56, 1);
wing = AerodynamicSurface(-2.68, 0, 1);
vehicle = PointMassVehicle(733, body, wing, 1.8, 695e3, 0.96);
simulation = Simulation(track, vehicle);

cX = [track.RacingLine.X track.RacingLine.X(1)];
cY = [track.RacingLine.Y track.RacingLine.Y(1)];
lX = [track.LeftLine.X track.LeftLine.X(1)];
lY = [track.LeftLine.Y track.LeftLine.Y(1)];
rX = [track.RightLine.X track.RightLine.X(1)];
rY = [track.RightLine.Y track.RightLine.Y(1)];

% Plotting the circuit
figure; hold on; axis equal; axis off; grid off;
plot(cX, cY, lX, lY, rX, rY);
title(sprintf("Circuit: %s, Length (m): %.0f", track.Name, track.LengthM));
legend("Racing line", "Left line", "Right line");
hold off;

% Plotting the curvature
K = track.Curvature;
K = [K K(1)];

n = 256;
stops  = [0     0.40   0.65     0.85   1];
colors = [0 1 0; 1 1 0; 1 0.5 0; 1 0 0; 0.5 0 0.5];         % green, yellow, orange, red, purple
curvatureCmap = interp1(stops, colors, linspace(0, 1, n));

figure; axis equal; axis off;
title(sprintf("Circuit: %s, Corner curvature", track.Name));
patch([cX(:); NaN], [cY(:); NaN], [K(:); NaN], ...
    'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 2);
colormap(curvatureCmap);
colorbar;

% Plotting the maximum speed 

[F, B, t] = simulation.runSimulation();
F = [F F(1)] * 3.6;
B = [B B(1)] * 3.6;

% Lap time as "m:ss.sss" (e.g. 75.0259 s -> "1:15.026")
tMs = round(t, 3);                 % round first, so 59.9996 s gives 1:00.000
lapTime = sprintf("%d:%06.3f", floor(tMs/60), mod(tMs, 60));
fprintf("Lap time (%s): %s\n", track.Name, lapTime);

stops  = linspace(0, 1, 9);
colors = [0.050 0.030 0.528;
          0.274 0.012 0.623;
          0.452 0.003 0.660;
          0.614 0.093 0.618;
          0.746 0.220 0.519;
          0.851 0.349 0.416;
          0.934 0.484 0.318;
          0.985 0.636 0.221;
          0.989 0.810 0.145];
speedCmap = interp1(stops, colors, linspace(0, 1, n));

figure; axis equal; axis off;
title(sprintf("Circuit: %s, Forward pass speed (km/h)", track.Name));
patch([cX(:); NaN], [cY(:); NaN], [F(:); NaN], ...
    'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 2);
colormap(speedCmap);
cb = colorbar;
cb.Label.String = "Speed (km/h)";

figure; axis equal; axis off;
title(sprintf("Circuit: %s, Backward pass speed (km/h)", track.Name));
patch([cX(:); NaN], [cY(:); NaN], [B(:); NaN], ...
    'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 2);
colormap(speedCmap);
cb = colorbar;
cb.Label.String = "Speed (km/h)";
