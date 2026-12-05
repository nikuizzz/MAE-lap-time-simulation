classdef PointMassVehicle
    properties
        Mass double;                     % kg
        Body AerodynamicSurface;         % Body
        FrictionCoefficient double;      % µ 
    end

    methods
        function obj = PointMassVehicle(mass, body, frictionCoefficient)
            obj.Mass = mass;
            obj.Body = body;
            obj.FrictionCoefficient = frictionCoefficient;
        end
    end
end