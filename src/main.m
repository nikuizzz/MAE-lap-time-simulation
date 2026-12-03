clear; clc; close all;

track = Track("Catalunya");

figure; hold on; axis equal;
plot([track.RacingLine.X track.RacingLine.X(1)], [track.RacingLine.Y track.RacingLine.Y(1)]);
plot([track.LeftLine.X  track.LeftLine.X(1)],  [track.LeftLine.Y  track.LeftLine.Y(1)]);
plot([track.RightLine.X track.RightLine.X(1)], [track.RightLine.Y track.RightLine.Y(1)]);
legend("Racing line", "Left line", "Right line")


