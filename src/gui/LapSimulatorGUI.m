% Main windows of the app. Allows us to compare up to three simulations (car + weather) on the same track.
classdef LapSimulatorGUI < handle
    properties (Constant)
        TrackFile = "..\data\track\altitude.csv"
        MaxSimulations = 3
    end

    properties (Constant, Access = private)
        PlotPadding = [10 10 40 10]
    end

    properties (SetAccess = private)
        % UI
        Figure                           % The window
        TrackTable                       % Content of TrackFile, one row per track
        TrackList                        % Drop-down list with the tracks
        TrackPressure                    % Default pressure of the selected track, hPa
        SimulationGrid                   % Contains one card per simulation
        Track                            % Selected track
        PlotWithInclination              % Tick box to show the track in 3D

        % Plot axes
        TrackPlotAx
        CurvaturePlotAx
        SpeedPlotAx
        DeltaPlotAx                      % Delta time curve
        DeltaMapAx                       % Delta time map (where is time lost)
        WindDeltaPlotAx                  % Delta time curve(in the wind tab)
        HeadwindPlotAx                   % Headwind plot
        WindMapAx                        % Axes for the track map with the headwind

        % Results UI
        DeltaSimulationList              % Drop-down list for the simulation to show in the delta time plot (delta tab)
        DeltaReferenceList               % Drop-down list for the simulation to compare the shown simulation with (delta tab)
        WindMapSimulationList            % Drop-down list: simulation shown in the wind map

        % Run
        Simulations                      % Simulation settings
        SelectedSimulations              % (1, 2, 3) is true if the simulation is selected
        RunButton
        Results                          % Speed (m/s), headwind (m/s) and lap time (s)
    end

    methods
        % Builds the window
        function obj = LapSimulatorGUI()
            obj.TrackTable = readtable(obj.TrackFile, "TextType", "string");
            obj.TrackPressure = obj.TrackTable.pressure_hPa(1);

            obj.drawUI();

            obj.SelectedSimulations = [true];
            obj.Simulations = SimulationSettings.getDefault(obj.TrackPressure);

            obj.loadTrack();
        end

        % Custom setter that always triggers a redraw when a simulation changes.
        % The old results are removed, because they do not match the new settings.
        function set.Simulations(obj, simulations)
            obj.Simulations = simulations;
            obj.Results = obj.createEmptyResults();
            obj.draw();
        end
    end

    % GUI UI methods
    methods (Access = private)
        function drawUI(obj)
           obj.Figure = uifigure("Name", "F1 lap time simulation", ...
                "Position", [100 100 1200 750]);

            % Inputs on the left (fixed width), results on the right
            mainGrid = uigridlayout(obj.Figure, [1 2]);
            mainGrid.ColumnWidth = {380, "1x"};

            % Track, simulation cards, Run button (always at the bottom)
            inputGrid = uigridlayout(mainGrid, [3 1]);
            inputGrid.RowHeight = {"fit", "1x", "fit"};
            inputGrid.Padding = [0 0 0 0];

            obj.drawResultsPanel(uipanel(mainGrid, "Title", "Results"));

            trackGrid = uigridlayout(uipanel(inputGrid, "Title", "Track"), [2 1]);
            trackGrid.RowHeight = {"fit", "fit"};
            obj.TrackList = uidropdown(trackGrid, "Items", obj.TrackTable.name, ...
                "ValueChangedFcn", @(~, ~) obj.changeTrack());
            obj.PlotWithInclination = uicheckbox(trackGrid, "Text", "Plot with inclination", ...
                "ValueChangedFcn", @(~, ~) obj.drawMaps());

            obj.SimulationGrid = uigridlayout(inputGrid, [obj.MaxSimulations 1]);
            obj.SimulationGrid.RowHeight = repmat({"fit"}, 1, obj.MaxSimulations);
            obj.SimulationGrid.Padding = [0 0 0 0];
            obj.SimulationGrid.Scrollable = "on";

            obj.RunButton = uibutton(inputGrid, "Text", "Run simulations", "FontWeight", "bold", ...
                "ButtonPushedFcn", @(~, ~) obj.runSimulations());
        end

        % One tab per plot
        function drawResultsPanel(obj, panel)
            tabs = uitabgroup(uigridlayout(panel, [1 1]));

            obj.TrackPlotAx = LapSimulatorGUI.createPlotTab(tabs, "Track");
            obj.CurvaturePlotAx = LapSimulatorGUI.createPlotTab(tabs, "Curvature");
            obj.drawSpeedTab(uitab(tabs, "Title", "Speed"));
            obj.DeltaMapAx = LapSimulatorGUI.createPlotTab(tabs, "Delta map");
            obj.drawWindTab(uitab(tabs, "Title", "Wind"));
            obj.drawWindMapTab(uitab(tabs, "Title", "Wind map"));
        end

        % Initialize speed tab: speed curve choice of the two simulations to compare, delta time
        function drawSpeedTab(obj, tab)
            % 3 rows, speed curve, choice of the sims to compare, delta time
            grid = uigridlayout(tab, [3 1]);
            grid.RowHeight = {"3x", "fit", "2x"};

            % Speed curve
            obj.SpeedPlotAx = uiaxes(grid);

            % Choice of the sims to compare
            choiceGrid = LapSimulatorGUI.createChoiceGrid(grid, 2);
            uilabel(choiceGrid, "Text", "Delta time of");
            obj.DeltaSimulationList = uidropdown(choiceGrid, "Items", {}, ...
                "ValueChangedFcn", @(~, ~) obj.drawDeltaTime());
            uilabel(choiceGrid, "Text", "compared with");
            obj.DeltaReferenceList = uidropdown(choiceGrid, "Items", {}, ...
                "ValueChangedFcn", @(~, ~) obj.drawDeltaTime());

            % Delta time
            obj.DeltaPlotAx = uiaxes(grid);
        end

        % Initialize wind tab: delta time in the wind, headwind
        function drawWindTab(obj, tab)
            % 2 rows: delta time, headwind
            grid = uigridlayout(tab, [2 1]);

            obj.WindDeltaPlotAx = uiaxes(grid);
            obj.HeadwindPlotAx = uiaxes(grid);
        end

        % Initialize wind map tab: headwind of the selected simulation
        function drawWindMapTab(obj, tab)
            % 2 rows: choice of the simulation, wind map
            grid = uigridlayout(tab, [2 1]);
            grid.RowHeight = {"fit", "1x"};
            grid.Padding = LapSimulatorGUI.PlotPadding;

            % Choice of the simulation to plot
            choiceGrid = LapSimulatorGUI.createChoiceGrid(grid, 1);
            uilabel(choiceGrid, "Text", "Wind of");
            obj.WindMapSimulationList = uidropdown(choiceGrid, "Items", {}, ...
                "ValueChangedFcn", @(~, ~) obj.drawWindMap());

            % Wind map
            obj.WindMapAx = uiaxes(grid);
        end
    end

    % GUI logic methods
    methods (Access = private)
        % Loads the selected track and plots it (no simulation needed here)
        function loadTrack(obj)
            dialog = obj.showProgress("Loading the track…");

            obj.Track = Track(obj.TrackList.Value);
            obj.drawTrack();

            close(dialog);
        end

        % Triggers redraw of maps (withInclination switch)
        function drawMaps(obj)
            obj.drawTrack();
            obj.drawDeltaTime();
        end

        % Track tab
        function drawTrack(obj)
            % Resettings plots
            cla(obj.TrackPlotAx, "reset");
            cla(obj.CurvaturePlotAx, "reset");

            % Plotting
            SimulationWrapper.plotTrack( ...
                obj.TrackPlotAx, ...
                obj.Track, ...
                obj.PlotWithInclination.Value, ...
                showTitle = false ...
            );
            SimulationWrapper.plotTrackCurvature( ...
                obj.CurvaturePlotAx, ...
                obj.Track, ...
                obj.PlotWithInclination.Value, ...
                showTitle = false ...
            );
        end

        % Speed tab: speed curves of the simulations that have results
        function drawSpeedCurves(obj)
            cla(obj.SpeedPlotAx, "reset");

            if isempty([obj.Results.lapTime])
                LapSimulatorGUI.showMessage(obj.SpeedPlotAx, "Run the simulations to see their speed curves");
                return;
            end

            SimulationWrapper.plotSpeedComparison( ...
                obj.SpeedPlotAx, ...
                obj.Track, ...
                obj.Results, ...
                obj.getSimulationNames() ...
            );
        end

        % Plots the delta time between the two simulations chosen in the lists: curves (speed and wind tabs) and map
        function drawDeltaTime(obj)
            % Unlink reset 
            linkaxes([obj.SpeedPlotAx, obj.DeltaPlotAx], "off");
            linkaxes([obj.WindDeltaPlotAx, obj.HeadwindPlotAx], "off");

            chosenSimulation = obj.DeltaSimulationList.Value;
            referenceSimulation = obj.DeltaReferenceList.Value;
            hasResults = ~isempty(obj.Results(chosenSimulation).speed) && ~isempty(obj.Results(referenceSimulation).speed);

            % Guards
            for ax = [obj.DeltaPlotAx, obj.WindDeltaPlotAx, obj.DeltaMapAx]
                cla(ax, "reset");
                if ~hasResults
                    LapSimulatorGUI.showMessage(ax, "Run both simulations to see their delta time");
                end
            end

            if ~hasResults
                return;
            end

            % Delta time plots (speed & wind tabs)
            for ax = [obj.DeltaPlotAx, obj.WindDeltaPlotAx]
                SimulationWrapper.plotDeltaTime( ...
                    ax, ...
                    obj.Track, ...
                    obj.Results(chosenSimulation), ...
                    obj.Results(referenceSimulation) ...
                );
            end

            % Link zoom between plots
            linkaxes([obj.SpeedPlotAx, obj.DeltaPlotAx], "x");
            linkaxes([obj.WindDeltaPlotAx, obj.HeadwindPlotAx], "x");

            % Delta map
            SimulationWrapper.plotDeltaMap( ...
                obj.DeltaMapAx, ...
                obj.Track, ...
                obj.PlotWithInclination.Value, ...
                obj.Results(chosenSimulation), ...
                obj.Results(referenceSimulation) ...
            );

            names = obj.getSimulationNames();
            comparison = names(chosenSimulation) + " compared with " + names(referenceSimulation);
            title(obj.DeltaMapAx, comparison, "Interpreter", "none");
            subtitle(obj.WindDeltaPlotAx, comparison, "Interpreter", "none");
        end

        % Plots the headwind of the simulations that have results
        function drawHeadwind(obj)
            cla(obj.HeadwindPlotAx, "reset");

            if isempty([obj.Results.lapTime])
                LapSimulatorGUI.showMessage(obj.HeadwindPlotAx, "Run the simulations to see their headwind");
                return;
            end

            if ~any([obj.Results.headwind])
                LapSimulatorGUI.showMessage(obj.HeadwindPlotAx, "These simulations have no wind");
                return;
            end

            SimulationWrapper.plotHeadwind( ...
                obj.HeadwindPlotAx, ...
                obj.Track, ...
                obj.Results, ...
                obj.getSimulationNames() ...
            );
        end

        % Plot wind map of the chosen simulation
        function drawWindMap(obj)
            cla(obj.WindMapAx, "reset");

            chosenSimulation = obj.WindMapSimulationList.Value;

            if isempty(obj.Results(chosenSimulation).headwind)
                LapSimulatorGUI.showMessage(obj.WindMapAx, "Run this simulation to see its wind map");
                return;
            end
            if ~any(obj.Results(chosenSimulation).headwind)
                LapSimulatorGUI.showMessage(obj.WindMapAx, "This simulation has no wind");
                return;
            end

            SimulationWrapper.plotWindMap( ...
                obj.WindMapAx, ...
                obj.Track, ...
                SimulationSettings.createWeather(obj.Simulations(chosenSimulation)) ...
            );
        end

        % Update the drop-down lists values
        function updateSimulationLists(obj)
            nbSimulations = numel(obj.Simulations);
            updated = numel(obj.DeltaSimulationList.Items) ~= nbSimulations;

            % map simulation number as the .Value
            for list = [obj.DeltaSimulationList, obj.DeltaReferenceList, obj.WindMapSimulationList]
                list.Items = obj.getSimulationNames();
                list.ItemsData = 1:nbSimulations;
            end

            if updated
                obj.DeltaSimulationList.Value = min(2, nbSimulations);   % chosen simulation
                obj.DeltaReferenceList.Value = 1;                        % simulation to compare the chosen one with
                obj.WindMapSimulationList.Value = 1;
            end
        end

        % Example: ["1: Simulation 1", "2: Low wing"]
        function names = getSimulationNames(obj)
            names = (1:numel(obj.Simulations)) + ": " + [obj.Simulations.name];
        end

        % Runs the selected simulations. The new results replace all the old ones.
        function runSimulations(obj)
            dialog = obj.showProgress("Running…");

            try
                results = obj.createEmptyResults();

                for n = find(obj.SelectedSimulations)
                    vehicle = SimulationSettings.createVehicle(obj.Simulations(n));
                    weather = SimulationSettings.createWeather(obj.Simulations(n));
                    [~, speed, lapTime] = Simulation(obj.Track, vehicle, weather).getResults();

                    results(n).speed = speed;
                    results(n).headwind = weather.getHeadwind(obj.Track);
                    results(n).lapTime = lapTime;
                end

                obj.Results = results;
                obj.draw();
            catch exception
                uialert(obj.Figure, exception.message, "Simulation failed");
            end

            close(dialog);
        end

        function results = createEmptyResults(obj)
            results = repmat(struct("speed", [], "headwind", [], "lapTime", []), 1, numel(obj.Simulations));
        end

        % Progress dialog 
        function dialog = showProgress(obj, message)
            dialog = uiprogressdlg(obj.Figure, "Message", message, "Indeterminate", "on");
            drawnow;
        end

        function changeTrack(obj)
            newPressure = obj.TrackTable.pressure_hPa(obj.TrackList.ValueIndex);

            % Keep old pressure values for simulations that had custom ones
            simulations = obj.Simulations;
            for n = 1:numel(simulations)
                if simulations(n).pressure == obj.TrackPressure
                    simulations(n).pressure = newPressure;
                end
            end

            obj.TrackPressure = newPressure;
            obj.Simulations = simulations; % removes the results and draws the cards again, only once
            obj.loadTrack();
        end
    end

    % Simulation card UI methods
    methods (Access = private)
        function draw(obj)
            obj.drawSimulationGrid(); % draws simulation cards
            obj.updateRunButton(); % enables / disabled the run button depending on whether there's any simulations selected
            obj.drawSpeedCurves(); % draws the speed curves of the simulations that have results
            obj.updateSimulationLists(); % updates the simulations that can be chosen in the plots
            obj.drawHeadwind(); % draws the headwind of the simulations that have results
            obj.drawDeltaTime(); % draws the delta time of the two chosen simulations (after the plots it is linked to)
            obj.drawWindMap(); % draws the headwind of the chosen simulation on the track map
        end

        function updateRunButton(obj)
            obj.RunButton.Enable = any(obj.SelectedSimulations);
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

            grid = uigridlayout(uipanel(obj.SimulationGrid), [5 3]);
            grid.RowHeight = {"fit", "fit", "fit", "fit", "fit"};
            grid.RowSpacing = 6;

            % Simulation name
            nameField = uieditfield(grid, "Value", s.name, "FontWeight", "bold", ...
                "ValueChangedFcn", @(field, ~) obj.rename(n, field.Value));
            nameField.Layout.Column = [1 2];

            % Delete button
            uibutton(grid, "Text", "Delete", "Enable", nbSimulations > 1, ...
                "ButtonPushedFcn", @(~, ~) obj.deleteSimulation(n));

            % Select box "include in run"
            uicheckbox(grid, "Text", "Include in run", "Value", obj.SelectedSimulations(n), ...
                "ValueChangedFcn", @(box, ~) obj.selectSimulation(n, box.Value));

            % Lap time result
            lapTimeText = "–";
            if ~isempty(obj.Results(n).lapTime)
                lapTimeText = Utils.formatLapTime(obj.Results(n).lapTime);
            end
            lapTimeLabel = uilabel(grid, "Text", "Lap time: " + lapTimeText, "FontWeight", "bold");
            lapTimeLabel.Layout.Column = [2 3];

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
                "%s track, %g °C\n%g hPa, %g %% humidity\n%s wind, %g m/s ± %g %%", ...
                string(s.trackCondition), ...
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
            s = window.waitForSettings();
            figure(obj.Figure); % brings the main app back to front
            obj.Simulations(n) = s;
        end

        function openWeatherSetup(obj, n)
            s = obj.Simulations(n);

            window = SettingsWindow(...
                s.name + ": weather setup", ...
                SimulationSettings.getWeatherParameters(obj.TrackPressure), ...
                s, ...
                @LapSimulatorGUI.getWeatherInfo ...
            );
            s = window.waitForSettings();
            figure(obj.Figure); % to brings the main app back to front
            obj.Simulations(n) = s;
        end

        % Renames simulation n (ignores empty names)
        function rename(obj, n, name)
            if strlength(strip(name)) > 0
                obj.Simulations(n).name = string(name);
            else
                obj.draw();
            end
        end

        % Includes simulation n in the run, or leaves it out
        function selectSimulation(obj, n, isSelected)
            obj.SelectedSimulations(n) = isSelected;
            obj.updateRunButton();
        end

        % Selected is changed first, because changing Simulations draws the cards
        function duplicateSimulation(obj, n)
            newSimulation = obj.Simulations(n);
            newSimulation.name = newSimulation.name + " (copy)";
            obj.SelectedSimulations = [obj.SelectedSimulations(1:n), true, obj.SelectedSimulations(n+1:end)];
            obj.Simulations = [obj.Simulations(1:n), newSimulation, obj.Simulations(n+1:end)];
        end

        function deleteSimulation(obj, n)
            obj.SelectedSimulations(n) = [];
            obj.Simulations(n) = [];
        end

        % Calls the export function of SimulationSettings with a file dialog
        function exportSimulation(obj, n)
            [file, folder] = uiputfile("*.mat", "Export simulation", obj.Simulations(n).name + ".mat");
            figure(obj.Figure); % brings the main app back to front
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

    % GUI helpers
    methods (Static, Access = private)
        function ax = createPlotTab(tabs, titleText)
            grid = uigridlayout(uitab(tabs, "Title", titleText), [1 1]);
            grid.Padding = LapSimulatorGUI.PlotPadding;
            ax = uiaxes(grid);
        end

        function grid = createChoiceGrid(parent, nbLists)
            grid = uigridlayout(parent, [1 2 * nbLists]);
            grid.ColumnWidth = repmat({"fit", "1x"}, 1, nbLists);
            grid.RowHeight = {"fit"};
            grid.Padding = [0 0 0 0];
        end

        function showMessage(ax, message)
            title(ax, message);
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
