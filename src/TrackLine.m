classdef TrackLine
    properties
        X (1, :) double
        Y (1, :) double
        LengthM double;
        NbPoints int16;
    end

    methods
        function obj = TrackLine(X, Y)
            assert(size(X,2) == size(Y,2), "Coordinate vectors sizes must be equal");
            assert(size(X,1) == size(Y,1) && size(Y,1) == 1, "Coordinate vectors must have 1 row");
            obj.X = X;
            obj.Y = Y;
            obj.LengthM = getLengthMeters(obj);
            obj.NbPoints = size(X, 2);
        end
    end

    methods(Access = private)
        function l = getLengthMeters(obj)
            shifted_X = [obj.X(end), obj.X(1:end-1)];
            shifted_Y = [obj.Y(end), obj.Y(1:end-1)];

            l = sum(sqrt((shifted_X - obj.X) .^ 2 + (shifted_Y - obj.Y) .^ 2));
        end
    end
end