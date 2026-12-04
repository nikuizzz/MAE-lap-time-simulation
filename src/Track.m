classdef Track
    properties
        Name string
        LeftLine TrackLine
        RightLine TrackLine
        RacingLine TrackLine
        LengthM double;
    end

    properties(Access = private)
        TrackPointsCount int16
    end

    properties (Constant)
        TrackFolder = "..\track_db\"
        TrackLineFolder = "tracks\"
        RacingLineFolder = "racelines\"

    end

    methods
        function obj = Track(name)
            obj.Name = name;

            [leftLine, rightLine, racingLine, centerLine] = getTrackLines(obj);

            obj.LeftLine = leftLine;
            obj.RightLine = rightLine;
            obj.RacingLine = racingLine;
            obj.LengthM = centerLine.LengthM;
        end

        function r = getCurvatureRadius(obj, n)
            assert(1 <= n && n <= obj.RacingLine.NbPoints,2);*

            r = 0;
        end
    end

    methods(Access = private)
        function [leftLine, rightLine, racingLine, centerLine] = getTrackLines(obj)
            % TODO: add validation

            racingLinePath = obj.TrackFolder + obj.RacingLineFolder + obj.Name + ".csv";
            trackLinePath = obj.TrackFolder + obj.TrackLineFolder + obj.Name + ".csv";

            racingLinePoints = readmatrix(racingLinePath)';
            trackLinePoints = readmatrix(trackLinePath)';

            % Racing line (trajectory)
            tX = racingLinePoints(1, :);
            tY = racingLinePoints(2, :);

            % Inner / outer lines
            cX = trackLinePoints(1, :);
            cY = trackLinePoints(2, :);
            cWR = trackLinePoints(3, :); % width to the right
            cWL = trackLinePoints(4, :); % width to the left

            % Each value contains the n+1 element of cX,cY, with the first
            % value being the last one (wrapping with mod)
            shiftedCX = [cX(end), cX(1:end-1)];
            shiftedCY = [cY(end), cY(1:end-1)];

            % Compass bearing (0° is north)
            thetaToNextPoint = atan2(shiftedCY - cY, shiftedCX - cX) - pi / 2;

            % We assume that all of the tracks are mapped in the same
            % direction and that the left border is the outer border.
            lX = cX - cWL .* sin(thetaToNextPoint - pi / 2);
            lY = cY + cWL .* cos(thetaToNextPoint - pi / 2);
            rX = cX - cWR .* sin(thetaToNextPoint + pi / 2);
            rY = cY + cWR .* cos(thetaToNextPoint + pi / 2);

            % Comment for later: when plotting, the first point of each
            % vector should be added to the end of that vector so that plot
            % draws a continuous line
 
            leftLine = TrackLine(lX, lY);
            rightLine = TrackLine(rX, rY);
            racingLine = TrackLine(tX, tY);
            centerLine = TrackLine(cX, cY);
        end
    end
end