classdef Simulation
    properties
        Track Track                      % Track         
        AirDensity double                % kg/m^3
        Vehicle PointMassVehicle         % Vehicle
    end

    properties (Constant)
        g = 9.81                         % kg/m^2
    end
end
