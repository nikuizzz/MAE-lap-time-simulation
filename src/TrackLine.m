classdef TrackLine
    properties
        X (1, :) double
        Y (1, :) double
        LengthM double;
        NbPoints int16;
    end

    methods
        function obj = TrackLine(x, y)
            assert(size(x,2) == size(y,2), "Coordinate vectors sizes must be equal");
            assert(size(x,1) == size(y,1) && size(y,1) == 1, "Coordinate vectors must have 1 row");
            obj.X = x;
            obj.Y = y;
            obj.LengthM = getLengthMeters(obj);
            obj.NbPoints = size(x, 2);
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