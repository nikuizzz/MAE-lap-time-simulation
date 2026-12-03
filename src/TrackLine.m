classdef TrackLine
    properties
        X (1, :) double
        Y (1, :) double
    end

    methods
        function obj = TrackLine(X, Y)
            assert(size(X) == size(Y), "Coordinate vector sizes must be equal");
            obj.X = X;
            obj.Y = Y;
        end
    end
end