clear; clc; close all;

track = Track("Catalunya");
body = AerodynamicSurface(0, 0.525, 1.46);
wing = AerodynamicSurface(-1, 0.2, 0.3);
vehicle = PointMassVehicle(1000, body, wing, 1.4);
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

K = track.getCurvature();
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

% Plotting the maximum velocity 

V = simulation.getMaximumVelocityVector();
V = [V V(1)];

lowSpeedColor  = [1 0 0];    % red
highSpeedColor = [1 1 0];    % yellow
speedCmap = interp1([0 1], [lowSpeedColor; highSpeedColor], linspace(0,1,n));

figure; axis equal; axis off;
title(sprintf("Circuit: %s, Maximum velocity", track.Name));
patch([cX(:); NaN], [cY(:); NaN], [V(:); NaN], ...
    'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 2);
colormap(speedCmap);
colorbar;
