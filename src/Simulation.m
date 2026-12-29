classdef Simulation
    properties
        Track Track                      % Track
        Vehicle PointMassVehicle         % Vehicle
        Weather Weather                  % Weather
    end

    properties (Constant)
        g = 9.81                         % m/s^2
    end

    methods
        function obj = Simulation(track, vehicle, weather)
            obj.Track = track;
            obj.Vehicle = vehicle;
            obj.Weather = weather;
        end

        % Runs the simulation and returns the results of each pass
        % (top speed, forward, backward) and the lap time
        function [F, B, t, V] = getResults(obj)
            [F, B] = obj.computeSpeedProfile();

            T = obj.Track.MiniSectorLength ./ B;
            t = sum(T);

            V = obj.getMaximumSpeedVector();
        end
    end

    methods(Access = private)
        function [F, B] = computeSpeedProfile(obj)
            F = obj.computeSpeedProfileForwardPass(0);

            startSpeed = F(end);

            F = obj.computeSpeedProfileForwardPass(startSpeed);

            B = obj.computeSpeedProfileBackwardPass(F);
        end

        function S = getMaximumSpeedVector(obj)
            mu = obj.Vehicle.FrictionCoefficient;
            rho = obj.Weather.AirDensity;
            m = obj.Vehicle.TotalMass;

            A_b = obj.Vehicle.Body.Area;
            Cd_b = obj.Vehicle.Body.DragCoeff;
            Cl_b = obj.Vehicle.Body.LiftCoeff;

            A_w = obj.Vehicle.Wing.Area;
            Cd_w = obj.Vehicle.Wing.DragCoeff;
            Cl_w = obj.Vehicle.Wing.LiftCoeff;

            Drag = (1/2) * rho * ( A_b*Cd_b + A_w*Cd_w );
            Lift = (1/2) * rho * ( A_b*Cl_b + A_w*Cl_w );

            % Normal load: Fn = mg*cos(theta)
            theta = obj.Track.Inclination;
            N0 = m * obj.g * cos(theta);

            kappa = obj.Track.Curvature;

            % V = nthroot(((mu*Fn) ^ 2) ./ ((m ./ (1 ./ kappa) .^ 2) + ( (1/2) * rho * A * Cd ) ^ 2), 4);
            % sometimes it returns imaginary numbers for very high speed
            num = (mu * N0);
            den = ( sqrt((m .* kappa) .^ 2 + Drag^2) + mu * Lift );

            % temporary solution to avoid imaginary numbers
            % den <= 0: the grip added by downforce grows faster with v^2 than
            % the force the corner needs, so grip never limits the speed here.
            % These points get no cornering limit (Inf); the forward pass
            % (power and drag) will set their speed later.
            S = Inf(size(kappa));
            gripLimited = den > 0;
            S(gripLimited) = sqrt(num(gripLimited) ./ den(gripLimited));
        end

        function Sf = computeSpeedProfileForwardPass(obj, startSpeed)
            Sf = zeros(1, obj.Track.NbSimulationPoints);
            V = obj.getMaximumSpeedVector();
            Sf(1) = min(startSpeed, V(1));
            kappa = obj.Track.Curvature;
            theta = obj.Track.Inclination;

            for n = 1:obj.Track.NbSimulationPoints-1
                k = (kappa(n) + kappa(n+1)) / 2;
                entryV = Sf(n);

                a = obj.Vehicle.getAvailableAcceleration(entryV, k, obj.Weather.AirDensity, obj.g, theta(n));

                d = obj.Track.MiniSectorLength(n);

                exitV = min(sqrt(entryV^2 + 2 * a * d), V(n+1));

                Sf(n+1) = exitV;
            end
        end

        function Sb = computeSpeedProfileBackwardPass(obj, Sf)
            Sb = Sf;
            kappa = obj.Track.Curvature;
            theta = obj.Track.Inclination;

            for n = obj.Track.NbSimulationPoints-1:-1:1
                k = (kappa(n) + kappa(n+1)) / 2;

                Vexit = Sb(n+1);

                decel = obj.Vehicle.getAvailableDeceleration(Vexit, k, obj.Weather.AirDensity, obj.g, theta(n));

                d = obj.Track.MiniSectorLength(n);

                VaccEntry = min(sqrt(Vexit^2 + 2 * decel * d), Sf(n));

                Sb(n) = VaccEntry;
            end
        end
    end
end
