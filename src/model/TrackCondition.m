% Defines how wet the track is and how much grip, relative to the dry grip (1), is available
classdef TrackCondition
    % (slickGrip, intermediateGrip, wetGrip)
    % there's no need for soft, medium and hard separation as they all loose 
    % the same relative grip in rain 
    enumeration
        Dry (1, 1, 1)
        Damp (0.88, 0.95, 0.97)
        Wet (0.65, 0.86, 0.90)
        HeavyRain (0.30, 0.72, 0.79)
    end

    properties
        SlickGrip
        IntermediateGrip
        WetGrip
    end

    methods
        function obj = TrackCondition(slickGrip, intermediateGrip, wetGrip)
            obj.SlickGrip = slickGrip;
            obj.IntermediateGrip = intermediateGrip;
            obj.WetGrip = wetGrip;
        end
    end
end
