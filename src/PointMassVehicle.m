classdef PointMassVehicle
    properties
        Mass double;                     % kg
        Body AerodynamicSurface;         % Body
        Wing AerodynamicSurface;         % Wing
        FrictionCoefficient double;      % µ (-)
        Power double;                    % W
        DrivetrainEfficiency double;     % 0-1
    end

    methods
        function obj = PointMassVehicle(mass, body, wing, frictionCoefficient, power, drivetrainEfficiency)
            obj.Mass = mass;
            obj.Body = body;
            obj.Wing = wing;
            obj.FrictionCoefficient = frictionCoefficient;
            obj.Power = power;
            obj.DrivetrainEfficiency = drivetrainEfficiency;
        end

        function a = getAvailableAcceleration(obj, v, k, rho, g)
            P = obj.getCurrentPower();
            fEngine = P/v;
            % x = driving direction, y = cornering
            fY = obj.Mass * v^2 * abs(k);           % force used to take the corner

            fTotal = obj.getMaximumGripForce(rho, v, g);

            % available grip = what is left of the max grip (µN) once the
            % cornering force fY is used (friction circle, Pythagoras).
            % If fY > fTotal, no grip is left: clamp at 0 before the sqrt
            % to avoid complex numbers.
            fAvailableGrip = sqrt(max(0, fTotal^2 - fY^2));

            % The actual available force is the minimum between the engine
            % force and the grip left over, minus the drag
            % a = F / m
            fAccelerationAvailable = min(fEngine, fAvailableGrip) - obj.getCurrentDragForce(rho, v);
            a = fAccelerationAvailable / obj.Mass;
        end

        function d = getAvailableDeceleration(obj, v, k, rho, g)
            % Same as in getAvailableAcceleration, we have to calculate the
            % grip used by cornering first

            fY = obj.Mass * v^2 * abs(k);
            fTotal = obj.getMaximumGripForce(rho, v, g);
            fAvailableGrip = sqrt(max(0, fTotal^2 - fY^2));

            % We assume that there is no minimum fBrake and the brakes can
            % lock up the wheels at any moment. Thus, the available 
            % deceleration force is only limited by grip and is increased 
            % by the drag (which helps to decelerate)

            fDecelerationAvailable = fAvailableGrip + obj.getCurrentDragForce(rho, v);
            d = fDecelerationAvailable / obj.Mass;
        end
    end

    methods(Access = private)
        function P = getCurrentPower(obj)
            % Add power curve later
            P = obj.Power * obj.DrivetrainEfficiency;
        end

        function nLoad = getNormalLoad(obj, rho, v, g)
            % Lift is negative for downforce, so subtracting it adds load
            nLoad = obj.Mass * g - obj.getCurrentLiftForce(rho, v);
        end

        function fGrip = getMaximumGripForce(obj, rho, v, g)
            fGrip = obj.FrictionCoefficient * obj.getNormalLoad(rho, v, g);
        end

        function fL = getCurrentLiftForce(obj, rho, v)
            % Negative = downforce
            fL = obj.Body.getLiftForce(rho, v) + obj.Wing.getLiftForce(rho, v);
        end

        function fD = getCurrentDragForce(obj, rho, v)
            fD = obj.Body.getDragForce(rho, v) + obj.Wing.getDragForce(rho, v);
        end
    end
end
