classdef TrackLine
    properties
        X (1, :) double
        Y (1, :) double
    end

    methods
        function obj = TrackLine(X, Y)
            assert(size(X,2) == size(Y,2), "Coordinate vector sizes must be equal");
            assert(size(X,1) == size(Y,1) && size(Y,1) == 1, "Coordinate vector sizes must be 1 row");
            obj.X = X;
            obj.Y = Y;
        end
    end
end