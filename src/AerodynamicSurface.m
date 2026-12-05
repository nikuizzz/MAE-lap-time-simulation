classdef AerodynamicSurface 
    properties 
        LiftCoeff double;                % C_l: kg/m^3
        DragCoeff double;                % C_d: kg/m^3  
        Area double;                     % A: m^2
    end

    methods
        function obj = AerodynamicSurface(liftCoeff, dragCoeff, area)
            obj.LiftCoeff = liftCoeff;
            obj.DragCoeff = dragCoeff;
            obj.Area = area;
        end

        function fd = getDragForce(rho, v)
            % Fd = Cd * ½ρv2 * A
            fd = obj.DragCoeff * 1/2 * rho * v^2 * obj.Area;
        end

        function fl = getDownforce(rho, v)
            % FL = CL * ½ρv2 * A
            fl = obj.LiftCoeff * 1/2 * rho * v^2 * obj.Area;
        end
    end
end