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

        function V = getMaximumVelocityVector(obj)
            mu = obj.Vehicle.FrictionCoefficient;
            rho = obj.AirDensity;
            m = obj.Vehicle.Mass;

            A_b = obj.Vehicle.Body.Area;
            Cd_b = obj.Vehicle.Body.DragCoeff;
            Cl_b = obj.Vehicle.Body.LiftCoeff;

            A_w = obj.Vehicle.Wing.Area;
            Cd_w = obj.Vehicle.Wing.DragCoeff;
            Cl_w = obj.Vehicle.Wing.LiftCoeff;

            Drag = (1/2) * rho * ( A_b*Cd_b + A_w*Cd_w );
            Lift = (1/2) * rho * ( A_b*Cl_b + A_w*Cl_w );

            N0 = m * obj.g; % Fn = mg*cos(theta), theta being 0 in our case (no track inclination)

            kappa = obj.Track.getCurvature;

            % V = nthroot(((mu*Fn) ^ 2) ./ ((m ./ (1 ./ kappa) .^ 2) + ( (1/2) * rho * A * Cd ) ^ 2), 4);
            % sometimes it returns imaginary numbers for very high speed
            V = sqrt( (mu * N0) ./ ( sqrt((m .* kappa) .^ 2 + Drag^2) + mu * Lift ));
        end
    end
end
