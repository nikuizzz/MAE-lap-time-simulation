% Main windows of the app. Allows us to compare up to three simulations (car + weather) on the same track.
classdef LapSimulatorGUI < handle
    properties (Constant)
        TrackFile = "..\data\track\altitude.csv"
        MaxSimulations = 3
    end

    properties (SetAccess = private)
        Figure                           % The window
        TrackTable                       % Content of TrackFile, one row per track
        TrackList                        % Drop-down list with the tracks
        TrackPressure                    % Default pressure of the selected track, hPa
        SimulationGrid                   % Contains one card per simulation
        Simulations                      % Settings, one struct per simulation
    end

    methods
        % Builds the window
        function obj = LapSimulatorGUI()
            obj.TrackTable = readtable(obj.TrackFile, "TextType", "string");
            obj.TrackPressure = obj.TrackTable.pressure_hPa(1);

            obj.drawUI();

            obj.Simulations = SimulationSettings.getDefault(obj.TrackPressure);
        end

        % Custom setter that always triggers a redraw when a simulation changes
        function set.Simulations(obj, simulations)
            obj.Simulations = simulations;
            obj.draw();
        end
    end

    % GUI UI methods
    methods (Access = private)
        function drawUI(obj)
           obj.Figure = uifigure("Name", "F1 lap time simulation", ...
                "Position", [100 100 1200 700]);

            % Inputs on the left (fixed width), results on the right
            mainGrid = uigridlayout(obj.Figure, [1 2]);
            mainGrid.ColumnWidth = {380, "1x"};

            inputGrid = uigridlayout(mainGrid, [2 1]);
            inputGrid.RowHeight = {"fit", "1x"};
            inputGrid.Padding = [0 0 0 0];

            uipanel(mainGrid, "Title", "Results");

            trackGrid = uigridlayout(uipanel(inputGrid, "Title", "Track"), [1 1]);
            trackGrid.RowHeight = {"fit"};
            obj.TrackList = uidropdown(trackGrid, "Items", obj.TrackTable.name, ...
                "ValueChangedFcn", @(~, ~) obj.changeTrack());

            obj.SimulationGrid = uigridlayout(inputGrid, [obj.MaxSimulations 1]);
            obj.SimulationGrid.RowHeight = repmat({"fit"}, 1, obj.MaxSimulations);
            obj.SimulationGrid.Padding = [0 0 0 0];
        end
    end

    % GUI logic methods
    methods (Access = private)
        function changeTrack(obj)
            newPressure = obj.TrackTable.pressure_hPa(obj.TrackList.ValueIndex);

            % Keep old pressure values for simulations that had custom ones
            for n = 1:numel(obj.Simulations)
                if obj.Simulations(n).pressure == obj.TrackPressure
                    obj.Simulations(n).pressure = newPressure;
                end
            end
            
            obj.TrackPressure = newPressure;
            obj.draw();
        end
    end

    % Simulation card UI methods
    methods (Access = private)
        function draw(obj)
            obj.drawSimulationGrid();
        end

        % Draws all the cards again
        function drawSimulationGrid(obj)
            delete(obj.SimulationGrid.Children);
            for n = 1:numel(obj.Simulations)
                obj.createSimulationCard(n);
            end
        end

        % Card of simulation n: its name, its settings and its buttons
        function createSimulationCard(obj, n)
            s = obj.Simulations(n);
            nbSimulations = numel(obj.Simulations);

            grid = uigridlayout(uipanel(obj.SimulationGrid), [4 3]);
            grid.RowHeight = {"fit", "fit", "fit", "fit"};
            grid.RowSpacing = 6;

            % Simulation name
            nameField = uieditfield(grid, "Value", s.name, "FontWeight", "bold", ...
                "ValueChangedFcn", @(field, ~) obj.rename(n, field.Value));
            nameField.Layout.Column = [1 2];

            % Delete button
            uibutton(grid, "Text", "Delete", "Enable", nbSimulations > 1, ...
                "ButtonPushedFcn", @(~, ~) obj.deleteSimulation(n));

            % Car setup
            carSetupPreviewText = sprintf(...
                "Wing %g %%, %s tyres, %g kW\n%g kg + %g kg fuel\nBody: downforce %g %%, drag %g %%", ...
                s.wingLevel, ...
                string(s.mu), ...
                s.power, ...
                s.mass, ...
                s.fuel, ...
                s.bodyDownforce, ...
                s.bodyDrag ...
            );

            uibutton(grid, "Text", "Car setup", ...
                "ButtonPushedFcn", @(~, ~) obj.openCarSetup(n));
            carLabel = uilabel(grid, "Text", carSetupPreviewText);
            carLabel.Layout.Column = [2 3];

            % Weather
            weatherSetupPreviewText = sprintf(...
                "%g °C, %g hPa, %g %% humidity\n%s wind, %g m/s ± %g %%", ...
                s.temperature, ...
                s.pressure, ...
                s.humidity, ...
                string(s.windDirection), ...
                s.windSpeed, ...
                s.windVariation ...
            );

            uibutton(grid, "Text", "Weather setup", ...
                "ButtonPushedFcn", @(~, ~) obj.openWeatherSetup(n));
            weatherLabel = uilabel(grid, "Text", weatherSetupPreviewText);
            weatherLabel.Layout.Column = [2 3];

            % Tools
            uibutton(grid, "Text", "Import", "ButtonPushedFcn", @(~, ~) obj.importSimulation(n));
            uibutton(grid, "Text", "Export", "ButtonPushedFcn", @(~, ~) obj.exportSimulation(n));
            uibutton(grid, "Text", "Duplicate", "Enable", nbSimulations < obj.MaxSimulations, ...
                "ButtonPushedFcn", @(~, ~) obj.duplicateSimulation(n));
        end
    end

    % Simulation card logic methods
    methods (Access = private)
        function openCarSetup(obj, n)
            s = obj.Simulations(n);

            window = SettingsWindow(...
                s.name + ": car setup", ...
                SimulationSettings.getCarParameters(), ...
                s, ...
                @LapSimulatorGUI.getCarInfo ...
            );
            obj.Simulations(n) = window.waitForSettings();
        end

        function openWeatherSetup(obj, n)
            s = obj.Simulations(n);

            window = SettingsWindow(...
                s.name + ": weather setup", ...
                SimulationSettings.getWeatherParameters(obj.TrackPressure), ...
                s, ...
                @LapSimulatorGUI.getWeatherInfo ...
            );
            obj.Simulations(n) = window.waitForSettings();
        end

        % Renames simulation n (ignores empty names)
        function rename(obj, n, name)
            if strlength(strip(name)) > 0
                obj.Simulations(n).name = string(name);
            else
                obj.draw();
            end
        end

        function duplicateSimulation(obj, n)
            newSimulation = obj.Simulations(n);
            obj.Simulations = [obj.Simulations(1:n), newSimulation, obj.Simulations(n+1:end)];
        end

        function deleteSimulation(obj, n)
            obj.Simulations(n) = [];
        end

        % Calls the export function of SimulationSettings with a file dialog
        function exportSimulation(obj, n)
            [file, folder] = uiputfile("*.mat", "Export simulation", obj.Simulations(n).name + ".mat");
            if ~isequal(file, 0)
                SimulationSettings.exportToFile(obj.Simulations(n), fullfile(folder, file));
            end
        end

        % Calls the import function of SimulationSettings with a file dialog
        function importSimulation(obj, n)
            [file, folder] = uigetfile("*.mat", "Import simulation");
            figure(obj.Figure);

            if isequal(file, 0)
                return;
            end

            try
                obj.Simulations(n) = SimulationSettings.importFromFile(fullfile(folder, file));
            catch exception
                uialert(obj.Figure, exception.message, "Import failed, does this file contain a simulation?");
            end
        end
    end

    % Helper functions to create the sully summary labels of the car and the weather setup windows
    methods (Static, Access = private)
        % Summary label with car info: total mass, downforce and drag
        function text = getCarInfo(settings)
            vehicle = SimulationSettings.createVehicle(settings);
            downforce = -(vehicle.Body.LiftCoeff + vehicle.Wing.LiftCoeff);
            drag = vehicle.Body.DragCoeff + vehicle.Wing.DragCoeff;
            text = sprintf("Whole car: total mass %g kg, downforce %.2f m², drag %.2f m²", ...
                vehicle.TotalMass, downforce, drag);
        end

        % Summary label with air density
        function text = getWeatherInfo(settings)
            weather = SimulationSettings.createWeather(settings);
            text = sprintf("Air density: %.3f kg/m³", weather.AirDensity);
        end
    end
end
