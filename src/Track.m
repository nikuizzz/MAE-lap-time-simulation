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
        function obj = Track(Name)
            obj.Name = Name;

            [LeftLine, RightLine, RacingLine, CenterLine] = GetTrackLines(obj);

            obj.LeftLine = LeftLine;
            obj.RightLine = RightLine;
            obj.RacingLine = RacingLine;
            obj.LengthM = CenterLine.LengthM;
        end

        function kappa = getCurvature(obj)
            P = 1:obj.RacingLine.NbPoints;

            prevIndex = mod(P-2, obj.RacingLine.NbPoints) + 1;
            nextIndex = mod(P, obj.RacingLine.NbPoints) + 1;
                
            aX = obj.RacingLine.X(prevIndex);
            aY = obj.RacingLine.Y(prevIndex);
            bX = obj.RacingLine.X(P);
            bY = obj.RacingLine.Y(P);
            cX = obj.RacingLine.X(nextIndex);
            cY = obj.RacingLine.Y(nextIndex);

            % Menger curvature formula (with area)

            vABx = bX - aX;
            vABy = bY - aY;
            vACx = cX - aX;
            vACy = cY - aY;

            ab = hypot(aX - bX, aY - bY);
            ac = hypot(aX - cX, aY - cY);
            bc = hypot(cX - bX, cY - bY);

            uv = vABx .* vACy - vABy .* vACx;

            area = (1/2) .* abs(uv);

            kappa = (4 * area) ./ ( abs(ab) .* abs(ac) .* abs(bc));
        end
    end

    methods(Access = private)
        function [LeftLine, RightLine, RacingLine, CenterLine] = GetTrackLines(obj)
            % TODO: add validation

            RacingLinePath = obj.TrackFolder + obj.RacingLineFolder + obj.Name + ".csv";
            TrackLinePath = obj.TrackFolder + obj.TrackLineFolder + obj.Name + ".csv";

            racingLinePoints = readmatrix(RacingLinePath)';
            trackLinePoints = readmatrix(TrackLinePath)';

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
            shifted_cX = [cX(end), cX(1:end-1)];
            shifted_cY = [cY(end), cY(1:end-1)];

            % Compass bearing (0° is north)
            thetaToNextPoint = atan2(shifted_cY - cY, shifted_cX - cX) - pi / 2;

            % We assume that all of the tracks are mapped in the same
            % direction and that the left border is the outer border.
            lX = cX - cWL .* sin(thetaToNextPoint - pi / 2);
            lY = cY + cWL .* cos(thetaToNextPoint - pi / 2);
            rX = cX - cWR .* sin(thetaToNextPoint + pi / 2);
            rY = cY + cWR .* cos(thetaToNextPoint + pi / 2);

            % Comment for later: when plotting, the first point of each
            % vector should be added to the end of that vector so that plot
            % draws a continuous line
 
            LeftLine = TrackLine(lX, lY);
            RightLine = TrackLine(rX, rY);
            RacingLine = TrackLine(tX, tY);
            CenterLine = TrackLine(cX, cY);
        end
    end
end