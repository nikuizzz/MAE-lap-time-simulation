clear; clc; close all;

track = Track("Catalunya");
body = AerodynamicSurface(0, 0.525, 1.46);
vehicle = PointMassVehicle(1000, body, 1.4);
simulation = Simulation(track, vehicle);


% figure; hold on; axis equal; grid on;
% plot([track.RacingLine.X track.RacingLine.X(1)], [track.RacingLine.Y track.RacingLine.Y(1)], "-o");
% plot([track.LeftLine.X  track.LeftLine.X(1)],  [track.LeftLine.Y  track.LeftLine.Y(1)]);
% plot([track.RightLine.X track.RightLine.X(1)], [track.RightLine.Y track.RightLine.Y(1)]);
% title(sprintf("Circuit: %s, Length (m): %.0f", track.Name, track.LengthM));
% legend("Racing line", "Left line", "Right line")

cX = [track.RacingLine.X track.RacingLine.X(1)];
cY = [track.RacingLine.Y track.RacingLine.Y(1)];
V = simulation.getVelocityVector();
V = [V V(1)];

n = 256;
lowSpeedColor  = [1 0 0];    % red
highSpeedColor = [1 1 0];    % yellow
cmap = interp1([0 1], [lowSpeedColor; highSpeedColor], linspace(0,1,n));

patch([cX(:); NaN], [cY(:); NaN], [V(:); NaN], ...
    'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 2);
axis equal; axis off;
colormap(cmap);
colorbar;
