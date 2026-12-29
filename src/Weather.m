% Weather conditions during the lap, assumed constant during simulation.
classdef Weather
    properties (SetAccess = private)
        Temperature double;              % °C
        Pressure double;                 % hPa, taking in count the track altitude
        Humidity double;                 % humidity, in %
        AirDensity double;               % rho: kg/m^3
    end

    properties (Constant)
        R_DRY_AIR = 287.058              % gas constant of dry air, J/(kg*K)
        R_WATER_VAPOUR = 461.495         % gas constant of water vapour, J/(kg*K)
        DEFAULT_TEMPERATURE_CELSIUS = 15
        DEFAULT_PRESSURE_HPA = 1013.25
        DEFAULT_HUMIDITY_PERCENT = 0
    end

    methods
        function obj = Weather(temperature, pressure, humidity)
            arguments
                temperature = Weather.DEFAULT_TEMPERATURE_CELSIUS
                pressure = Weather.DEFAULT_PRESSURE_HPA
                humidity = Weather.DEFAULT_HUMIDITY_PERCENT
            end

            obj.Temperature = temperature;
            obj.Pressure = pressure;
            obj.Humidity = humidity;
            obj.AirDensity = obj.getAirDensity();
        end
    end

    methods (Access = private)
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
