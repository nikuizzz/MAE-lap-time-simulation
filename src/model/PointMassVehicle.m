classdef PointMassVehicle
    properties (Constant)
        MIN_FUEL_LOAD = 2.5;               % kg (assumed value for 1 flying lap)
    end

    properties
        Mass double;                     % kg, car and driver, without fuel
        FuelLoad double;                 % kg, assumed constant during the lap
        Body AerodynamicSurface;         % Body
        Wing AerodynamicSurface;         % Wing
        FrictionCoefficient double;      % µ (-)
        Power double;                    % kW
        DrivetrainEfficiency double;     % 0-1
    end

    properties (Dependent)
        TotalMass                        % kg, car + driver + fuel (used in all the forces)
    end

    methods
        function obj = PointMassVehicle(mass, body, wing, frictionCoefficient, power, drivetrainEfficiency, fuelLoad)
            obj.Mass = mass;
            obj.Body = body;
            obj.Wing = wing;
            obj.FrictionCoefficient = frictionCoefficient;
            obj.Power = power;
            obj.DrivetrainEfficiency = drivetrainEfficiency;
            obj.FuelLoad = fuelLoad;
        end

        function m = get.TotalMass(obj)
            m = obj.Mass + obj.FuelLoad;
        end

        function a = getAvailableAcceleration(obj, v, k, rho, g, theta, headwind)
            % Drag and downforce depend on the speed of the air around the car:
            % vAir = v + speed of the wind against the car
            % headwing is either positive (against the car, more deceleration) or negative (tailwind, more acceleration)
            vAir = max(0, v + headwind);

            P = obj.getCurrentPower();
            fEngine = P/v;
            % x = driving direction, y = cornering
            fY = obj.TotalMass * v^2 * abs(k);           % force used to take the corner

            fTotal = obj.getMaximumGripForce(rho, vAir, g, theta);

            % available grip = what is left of the max grip (µN) once the
            % cornering force fY is used (friction circle, Pythagoras).
            % If fY > fTotal, no grip is left: clamp at 0 before the sqrt
            % to avoid complex numbers.
            fAvailableGrip = sqrt(max(0, fTotal^2 - fY^2));

            % The actual available force is the minimum between the engine
            % force and the grip left over, minus the drag and the part of
            % the weight that pulls the car back when going uphill
            % a = F / m
            fSlope = obj.TotalMass * g * sin(theta);  % positive uphill, negative downhill, so uphill makes harder to accelerate
            fAccelerationAvailable = min(fEngine, fAvailableGrip) - obj.getCurrentDragForce(rho, vAir) - fSlope;
            a = fAccelerationAvailable / obj.TotalMass;
        end

        function d = getAvailableDeceleration(obj, v, k, rho, g, theta, headwind)
            vAir = max(0, v + headwind);

            % Same as in getAvailableAcceleration, we have to calculate the
            % grip used by cornering first

            fY = obj.TotalMass * v^2 * abs(k);
            fTotal = obj.getMaximumGripForce(rho, vAir, g, theta);
            fAvailableGrip = sqrt(max(0, fTotal^2 - fY^2));

            % We assume that there is no minimum fBrake and the brakes can
            % lock up the wheels at any moment. Thus, the available 
            % deceleration force is only limited by grip and is increased 
            % by the drag and by the weight when going uphill (both help to
            % decelerate).

            fSlope = obj.TotalMass * g * sin(theta); % positive uphill, negative downhill, so downhill makes harder to brake
            fDecelerationAvailable = fAvailableGrip + obj.getCurrentDragForce(rho, vAir) + fSlope;
            d = fDecelerationAvailable / obj.TotalMass;
        end
    end

    methods(Access = private)
        function P = getCurrentPower(obj)
            % Add power curve later
            P = obj.Power * obj.DrivetrainEfficiency * 1000; % kW to W
        end

        function nLoad = getNormalLoad(obj, rho, v, g, theta)
            % Lift is negative for downforce, so subtracting it adds load
            nLoad = obj.TotalMass * g * cos(theta) - obj.getCurrentLiftForce(rho, v);
        end

        function fGrip = getMaximumGripForce(obj, rho, v, g, theta)
            fGrip = obj.FrictionCoefficient * obj.getNormalLoad(rho, v, g, theta);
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
