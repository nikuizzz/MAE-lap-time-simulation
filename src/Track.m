classdef Track
    properties
        Name string
        LeftLine TrackLine
        RightLine TrackLine
        RacingLine TrackLine
    end

    properties (Constant)
        TrackFolder = "..\track_db\"
        TrackLineFolder = "tracks\"
        RacingLineFolder = "racelines\"

    end

    methods
        function obj = Track(Name)
            obj.Name = Name;

            [LeftLine, RightLine, RacingLine] = GetTrackLines(obj);

            obj.LeftLine = LeftLine;
            obj.RightLine = RightLine;
            obj.RacingLine = RacingLine;
        end
    end

    methods(Access = private)
        function [LeftLine, RightLine, RacingLine] = GetTrackLines(obj)
            % TODO: add validation

            RacingLinePath = obj.TrackFolder + obj.RacingLineFolder + obj.Name + ".csv";
            TrackLinePath = obj.TrackFolder + obj.TrackLineFolder + obj.Name + ".csv";

            racingLinePoints = readmatrix(RacingLinePath);
            trackLinePoints = readmatrix(TrackLinePath);

            % Racing line (trajectory)
            tX = racingLinePoints(:, 1)';
            tY = racingLinePoints(:, 2)';

            % Inner / outer lines
            cX = trackLinePoints(:, 1)';
            cY = trackLinePoints(:, 2)';
            cWR = trackLinePoints(:, 3); % width to the right
            cWL = trackLinePoints(:, 4); % width to the left

            nbPoints = size(trackLinePoints, 1);
                
            [lX, lY, rX, rY] = deal(zeros(1, nbPoints));

            for n = 1:size(trackLinePoints, 1)
                cx = cX(n);
                cy = cY(n);
                
                next = mod(n, nbPoints) + 1; % so that the last point checks it's direction to the first one

                ncx = cX(next);
                ncy = cY(next);

                theta = atan2(ncy - cy, ncx - cx) - pi / 2; % 0 deg = North

                % We assume that all of the tracks are mapped in the same
                % direction and that the left border is the outer border.
                lX(n) = cx - cWL(n) * sin(theta - pi / 2);
                lY(n) = cy + cWL(n) * cos(theta - pi / 2);
                rX(n) = cx - cWR(n) * sin(theta + pi / 2);
                rY(n) = cy + cWR(n) * cos(theta + pi / 2);
            end

            % Comment for later: when plotting, the first point of each
            % vector should be added to the end of that vector so that plot
            % draws a continuous line
 
            LeftLine = TrackLine(lX, lY);
            RightLine = TrackLine(rX, rY);
            RacingLine = TrackLine(tX, tY);
        end
    end
end