classdef PointMassVehicle
    properties
        Mass double;                     % kg
        Body AerodynamicSurface;         % Body
        Wing AerodynamicSurface;         % Wing
        FrictionCoefficient double;      % µ 
    end

    methods
        function obj = PointMassVehicle(mass, body, wing, frictionCoefficient)
            obj.Mass = mass;
            obj.Body = body;
            obj.Wing = wing;
            obj.FrictionCoefficient = frictionCoefficient;
        end
    end

    % NEXT STEP: add available acceleration & deceleration functions, calculate the speed profile
    % report: track mapping, curvature, maximum speed, downforce action
end