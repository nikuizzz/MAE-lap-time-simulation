classdef AerodynamicSurface
    properties
        LiftCoeff double;                % C_l (-), negative = downforce
        DragCoeff double;                % C_d (-)
        Area double;                     % A: m^2
    end

    methods
        function obj = AerodynamicSurface(liftCoeff, dragCoeff, area)
            obj.LiftCoeff = liftCoeff;
            obj.DragCoeff = dragCoeff;
            obj.Area = area;
        end

        function fd = getDragForce(obj, rho, v)
            % Fd = Cd * ½ρv² * A  (N)
            fd = obj.DragCoeff * 1/2 * rho * v.^2 * obj.Area;
        end

        function fl = getLiftForce(obj, rho, v)
            % FL = CL * ½ρv² * A  (N), negative = downforce
            fl = obj.LiftCoeff * 1/2 * rho * v.^2 * obj.Area;
        end
    end
end
