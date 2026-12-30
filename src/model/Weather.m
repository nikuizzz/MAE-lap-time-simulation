% Weather conditions during the lap, assumed constant during simulation.
classdef Weather
    properties (SetAccess = private)
        Temperature double;              % °C
        Pressure double;                 % hPa, taking in count the track altitude
        Humidity double;                 % humidity, in %
        AirDensity double;               % rho: kg/m^3
        WindSpeed double;                % m/s, mean over the lap
        WindDirection WindDirection;     % where the wind comes from
        WindVariation double;            % largest local change of the wind, in % of the mean speed
        WindSeed double;                 % same number = exactly the same wind
    end

    properties (Constant)
        R_DRY_AIR = 287.058              % gas constant of dry air, J/(kg*K)
        R_WATER_VAPOUR = 461.495         % gas constant of water vapour, J/(kg*K)
        DEFAULT_TEMPERATURE_CELSIUS = 15
        DEFAULT_PRESSURE_HPA = 1013.25
        DEFAULT_HUMIDITY_PERCENT = 0
        DEFAULT_WIND_SPEED = 0
        DEFAULT_WIND_DIRECTION = WindDirection.North
        DEFAULT_WIND_VARIATION = 0
        DEFAULT_WIND_SEED = 0
        MEAN_WIND_GUST_LENGTH = 100      % meters, assumed (length during which the wind stays roughly the same)
    end

    methods
        function obj = Weather(temperature, pressure, humidity, windSpeed, windDirection, windVariation, windSeed)
            arguments
                temperature = Weather.DEFAULT_TEMPERATURE_CELSIUS
                pressure = Weather.DEFAULT_PRESSURE_HPA
                humidity = Weather.DEFAULT_HUMIDITY_PERCENT
                windSpeed = Weather.DEFAULT_WIND_SPEED
                windDirection (1,1) WindDirection = Weather.DEFAULT_WIND_DIRECTION
                windVariation = Weather.DEFAULT_WIND_VARIATION
                windSeed = Weather.DEFAULT_WIND_SEED
            end

            obj.Temperature = temperature;
            obj.Pressure = pressure;
            obj.Humidity = humidity;
            obj.AirDensity = obj.getAirDensity();
            obj.WindSpeed = windSpeed;
            obj.WindDirection = windDirection;
            obj.WindVariation = windVariation;
            obj.WindSeed = windSeed;
        end

        % Creates two (1, N) vectors representing the wind at each racing line point
        % u = towards the east (+x),
        % v = towards the north (+y).
        function [u, v] = getWind(obj, track)
            % Mean wind + local change at each point
            [changeU, changeV] = obj.getWindChange(track);

            u = -obj.WindSpeed * sind(obj.WindDirection) + changeU;
            v = -obj.WindSpeed * cosd(obj.WindDirection) + changeV;
        end

        % Wind against the car at each racing line point (m/s), (1, N)
        % vector: positive = headwind, negative = tailwind.
        function h = getHeadwind(obj, track)
            [uWind, vWind] = obj.getWind(track);

            tX = track.RacingLine.X;
            ntX = [track.RacingLine.X(2:end) track.RacingLine.X(1)];

            tY = track.RacingLine.Y;
            ntY = [track.RacingLine.Y(2:end) track.RacingLine.Y(1)];

            dCar = hypot(ntX - tX, ntY - tY);
            uCar = (ntX - tX) ./ dCar;
            vCar = (ntY - tY) ./ dCar;

            h = - (uWind .* uCar + vWind .* vCar);
        end
    end

    methods (Access = private)
        % Returns the local change of the wind, in m/s, for each racing line point
        function [changeU, changeV] = getWindChange(obj, track)
            % constant rand value generator to keep consistency across simulations
            stream = RandStream("mt19937ar", Seed=obj.WindSeed);

            changeU = obj.getSmoothNoise(track.MiniSectorLength, stream);
            changeV = obj.getSmoothNoise(track.MiniSectorLength, stream);

            % scaling the variations so the biggest one is WindVariation % of the wind speed
            longest = max(hypot(changeU, changeV));
            scale = obj.WindSpeed * obj.WindVariation / 100 / longest;

            changeU = changeU * scale;
            changeV = changeV * scale;
        end

        % https://en.wikipedia.org/wiki/Autoregressive_model
        function x = getSmoothNoise(obj, distances, stream)
            % part of the speed kept by the next speed value
            memory = exp(-mean(distances) / obj.MEAN_WIND_GUST_LENGTH); % = 0.988

            x = zeros(size(distances));

            for n = 2:numel(distances)
                x(n) = memory * x(n-1) + randn(stream);
            end

            % Mean of 0, so the mean wind over the lap does not change
            x = x - mean(x);
        end

        % Air density (kg/m^3) formula
        function rho = getAirDensity(obj)
            T_kelvin = obj.Temperature + 273.15;

            pv_hPa = obj.getVapourPressure();
            pd_hPa = obj.Pressure - pv_hPa;

            pv_Pa = pv_hPa * 100;
            pd_Pa = pd_hPa * 100;

            rho = pd_Pa / (obj.R_DRY_AIR * T_kelvin) + pv_Pa / (obj.R_WATER_VAPOUR * T_kelvin);
        end

        % Tetens' equation (temperature in °C, result in hPa)
        function pv = getVapourPressure(obj)
            phi = obj.Humidity / 100;  % relative humidity
            pSat = 6.1078 * exp(17.27 * obj.Temperature / (obj.Temperature + 237.3));

            pv = phi * pSat; % pv = ϕ*p_sat
        end
    end
end
