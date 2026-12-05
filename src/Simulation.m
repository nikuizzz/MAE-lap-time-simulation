classdef Simulation
    properties
        Track Track                      % Track         
        Vehicle PointMassVehicle         % Vehicle
        AirDensity = 1.225               % rho: kg/m^3
    end

    properties (Constant)
        g = 9.81                         % kg/m^2
    end

    methods
        function obj = Simulation(track, vehicle)
            obj.Track = track;
            obj.Vehicle = vehicle;
        end

        function V = getVelocityVector(obj)
            V = 1:obj.Track.RacingLine.NbPoints;

            mu = obj.Vehicle.FrictionCoefficient;
            rho = obj.AirDensity;
            m = obj.Vehicle.Mass;
            A = obj.Vehicle.Body.Area;
            Cd = obj.Vehicle.Body.DragCoeff;
            R = m; % R needs V to be calculated (depends on Fd & Fl) but V depends on R: what is the solution?

            kappa = obj.Track.getCurvature;

            V = nthroot(((mu*R) ^ 2) ./ ((m ./ (1 ./ kappa) .^ 2) + ( (1/2) * rho * A * Cd ) ^ 2), 4);
        end
    end
end
