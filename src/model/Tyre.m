% Different tyres compounds with their corresponding friction coefficient on a dry track.
classdef Tyre < double
    enumeration
        SOFT (1.8)
        MEDIUM (1.77)
        HARD (1.74)
        INTERMEDIATE (1.52)
        WET (1.44)
    end

    methods
        % Friction coefficient based ontrack condition
        function mu = getFrictionCoefficient(obj, trackCondition)
            switch obj
                case Tyre.INTERMEDIATE
                    grip = trackCondition.IntermediateGrip;
                case Tyre.WET
                    grip = trackCondition.WetGrip;
                otherwise
                    % same for soft, medium and hard
                    grip = trackCondition.SlickGrip;
            end

            mu = double(obj) * grip;
        end
    end
end
