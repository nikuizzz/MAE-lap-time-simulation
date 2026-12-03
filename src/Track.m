classdef Track
    properties
        Name string
        InnerLine TrackLine
        OuterLine TrackLine
        RacingLine TrackLine
    end

    methods
        function obj = Track(Name)
            obj.Name = Name;

            [iX, iY, oX, oY] = GetTrackBoundaries(obj);
            obj.InnerLine = TrackLine(iX, iY);
            obj.OuterLine = TrackLine(oX, oY);
        end
    end

    methods(Access = private)
        function [iX, iY, oX, oY] = GetTrackBoundaries(obj)
            fprintf(obj.Name + "\n is loading")
            % dummy mapping atm
            iX = [0 1 2 0 3 1 2 3 4 5 7 1 9];
            iY = [0 8 5 9 7 4 1 6 9 0 6 4 7];
            oX = [2 3 4 7 8 9 0 8 5 4 3 3 2];
            oY = [7 8 9 0 1 5 3 4 6 8 1 9 3];
        end
    end
end