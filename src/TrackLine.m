classdef TrackLine
    properties
        X (1, :) double
        Y (1, :) double
        LengthM double;
        NbPoints double;
    end

    methods
        function obj = TrackLine(x, y, step)
            arguments
                x (1, :) double
                y (1, :) double
                step (1, 1) double {mustBeInteger, mustBeNonnegative} = 0   % 0 = no interpolation
            end
            assert(numel(x) == numel(y), "Coordinate vectors sizes must be equal");

            if step > 0
                [x, y] = TrackLine.resamplePoints(x, y, step);
            end

            obj.X = x;
            obj.Y = y;
            obj.LengthM = getLengthMeters(obj);
            obj.NbPoints = size(x, 2);
        end
    end

    methods(Static, Access = private)
        function [x, y] = resamplePoints(x, y, step)
            % Uses the Curve Fitting Toolbox (csape, fnval).
            for pass = 1:step
                % close the loop
                xc = [x x(1)];
                yc = [y y(1)];

                % Spline parameter: distance along the line
                segLength = hypot(diff(xc), diff(yc));
                assert(all(segLength > 0), ...
                    "Two consecutive points are identical: cannot interpolate.");
                t = [0 cumsum(segLength)];

                pp = csape(t, [xc; yc], "periodic");        % one spline for x(t) and y(t)
                tMid  = (t(1:end-1) + t(2:end)) / 2;        % middle of each segment
                xyMid = fnval(pp, tMid);                    % row 1: x, row 2: y

                x = reshape([x; xyMid(1, :)], 1, []);       % interleave: P1, M1, P2, M2, ...
                y = reshape([y; xyMid(2, :)], 1, []);
            end
        end
    end

    methods(Access = private)
        function l = getLengthMeters(obj)
            shiftedX = [obj.X(end), obj.X(1:end-1)];
            shiftedY = [obj.Y(end), obj.Y(1:end-1)];

            l = sum(sqrt((shiftedX - obj.X) .^ 2 + (shiftedY - obj.Y) .^ 2));
        end
    end
end