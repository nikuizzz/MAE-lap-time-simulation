classdef Track
    properties
        Name string
        LeftLine TrackLine
        RightLine TrackLine
        RacingLine TrackLine
        LengthM double
        NbSimulationPoints double
        Curvature (1, :) double             % 1/m
        MiniSectorLength (1, :) double     % meters
        Inclination (1, :) double          % rad, positive = uphill
        AirPressure double                 % standard pressure at the altitude of the track (hPa)
    end

    properties (Constant)
        TrackFolder = "..\data\track\"
        TrackLineFolder = "tracks\"
        RacingLineFolder = "racelines\"
        AltitudeFile = "altitude.csv"
    end

    methods
        function obj = Track(Name)
            obj.Name = Name;

            [LeftLine, RightLine, RacingLine, CenterLine] = obj.getTrackLinesFromCsv();

            obj.LeftLine = LeftLine;
            obj.RightLine = RightLine;
            obj.RacingLine = RacingLine;
            obj.LengthM = CenterLine.LengthM;
            obj.NbSimulationPoints = RacingLine.NbPoints;
            obj.Curvature = obj.getCurvature();
            obj.MiniSectorLength = obj.getMiniSectorsLength();
            obj.Inclination = obj.getInclination();
            obj.AirPressure = obj.getAirPressureFromCsv();
        end

        function [rX, rY, rZ, blX, blY, brX, brY, cZ] = getTrackLines(obj)
            rX = [obj.RacingLine.X obj.RacingLine.X(1)];
            rY = [obj.RacingLine.Y obj.RacingLine.Y(1)];
            rZ = [obj.RacingLine.Z obj.RacingLine.Z(1)];
            blX = [obj.LeftLine.X obj.LeftLine.X(1)];
            blY = [obj.LeftLine.Y obj.LeftLine.Y(1)];
            brX = [obj.RightLine.X obj.RightLine.X(1)];
            brY = [obj.RightLine.Y obj.RightLine.Y(1)];
            cZ = [obj.RightLine.Z obj.RightLine.Z(1)];
        end
    end

    methods(Access = private)
        function [LeftLine, RightLine, RacingLine, CenterLine] = getTrackLinesFromCsv(obj)
            % TODO: add validation

            RacingLinePath = obj.TrackFolder + obj.RacingLineFolder + obj.Name + ".csv";
            TrackLinePath = obj.TrackFolder + obj.TrackLineFolder + obj.Name + ".csv";

            racingLinePoints = readmatrix(RacingLinePath)';
            trackLinePoints = readmatrix(TrackLinePath)';

            % Inner / outer lines
            cX = trackLinePoints(1, :);
            cY = trackLinePoints(2, :);
            cWR = trackLinePoints(3, :); % width to the right
            cWL = trackLinePoints(4, :); % width to the left
            cZ = trackLinePoints(5, :); % height

            % Racing line (trajectory)
            rX = racingLinePoints(1, :);
            rY = racingLinePoints(2, :);
            rZ = Track.getRacingLineHeight(rX, rY, cX, cY, cZ);

            % Each value contains the n+1 element of cX,cY, with the first
            % value being the last one (wrapping with mod)
            shifted_cX = [cX(end), cX(1:end-1)];
            shifted_cY = [cY(end), cY(1:end-1)];

            % Compass bearing (0° is north)
            thetaToNextPoint = atan2(shifted_cY - cY, shifted_cX - cX) - pi / 2;

            % We assume that all of the tracks are mapped in the same
            % direction and that the left border is the outer border.
            blX = cX - cWL .* sin(thetaToNextPoint - pi / 2);
            blY = cY + cWL .* cos(thetaToNextPoint - pi / 2);
            brX = cX - cWR .* sin(thetaToNextPoint + pi / 2);
            brY = cY + cWR .* cos(thetaToNextPoint + pi / 2);

            LeftLine = TrackLine(blX, blY, 0, cZ);
            RightLine = TrackLine(brX, brY, 0, cZ);
            CenterLine = TrackLine(cX, cY, 0, cZ);
            RacingLine = TrackLine(rX, rY, 2, rZ);
        end

        % Returns the air pressure (hPa) of the track
        function pressure = getAirPressureFromCsv(obj)
            altitudeTable = readtable(obj.TrackFolder + obj.AltitudeFile, "TextType", "string");

            row = altitudeTable.name == obj.Name;
            assert(any(row), "No air pressure found for the track %s", obj.Name);

            pressure = altitudeTable.pressure_hPa(row);
        end

        function D = getMiniSectorsLength(obj)
            aX = obj.RacingLine.X;
            aY = obj.RacingLine.Y;

            bX = [aX(end), aX(1:end-1)];
            bY = [aY(end), aY(1:end-1)];

            D = hypot(aX - bX, aY - bY);
        end

        % Returns a (1, N) matrix where each element n is the inclination angle (positive = uphill)
        % of the track in the mini-sector (n, n+1)
        function theta = getInclination(obj)
            Z = obj.RacingLine.Z;
            dZ = [Z(2:end), Z(1)] - Z;

            D = [obj.MiniSectorLength(2:end), obj.MiniSectorLength(1)];

            theta = atan(dZ ./ D);
        end

        % Returns a (1, N) matrix where each element n is the curvature of the track at point n
        function K = getCurvature(obj)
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

            K = (4 * area) ./ ( abs(ab) .* abs(ac) .* abs(bc));
        end
    end

    methods(Static, Access = private)
        % Height of each racing line point = height of the closest centre line point.
        function tZ = getRacingLineHeight(rX, rY, cX, cY, cZ)
            D = hypot(rX' - cX, rY' - cY);

            % % of the lap each point is at
            tLap = (0:numel(rX)-1)' / numel(rX);
            cLap = (0:numel(cX)-1) / numel(cX);

            % gap between positions
            gap = abs(mod(tLap - cLap + 0.5, 1) - 0.5);

            % filtering out positions where the gape is more that 5% of the lap
            % this removes artifacts on tracks with bridges (ex: Suzuka), where a position
            % below the bridge can be counted as the closest one to one on the bridge
            D(gap > 0.05) = Inf;

            % each trajectory point's closest center point index
            [~, closest] = min(D, [], 2);
            tZ = cZ(closest);
        end
    end
end