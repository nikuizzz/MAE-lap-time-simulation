classdef TrackLine
    properties
        X (1, :) double
        Y (1, :) double
        Z (1, :) double % relative height in meters (m)
        LengthM double;
        NbPoints double;
    end

    methods
        function obj = TrackLine(x, y, step, z)
            arguments
                x (1, :) double
                y (1, :) double
                step (1, 1) double {mustBeInteger, mustBeNonnegative} = 0   % 0 = no interpolation
                z (1, :) double = zeros(size(x))                            % 0 = flat track
            end
            assert(numel(x) == numel(y), "Coordinate vectors sizes must be equal");
            assert(numel(x) == numel(z), "There must be one height per point");

            if step > 0
                [x, y, z] = TrackLine.resamplePoints(x, y, z, step);
            end

            obj.X = x;
            obj.Y = y;
            obj.Z = z;
            obj.LengthM = getLengthMeters(obj);
            obj.NbPoints = size(x, 2);
        end
    end

    methods(Static, Access = private)
        function [x, y, z] = resamplePoints(x, y, z, step)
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

                % average of n-1 and n+1
                zMid = (z + [z(2:end) z(1)]) / 2;
                z = reshape([z; zMid], 1, []);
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