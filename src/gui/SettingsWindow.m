% Pop-up window to edit car setup / weather settings of a simulation.
classdef SettingsWindow < handle
    properties (Access = private)
        Settings                         % The settings to edit
        Parameters                       % List of parameters, their limits and presets
        GetSummaryLabel                  % Function returning the setup summary text from the settings

        % UI, controls
        Figure
        Grid
        SummaryLabel
        PresetLists
        Spinners
        Sliders
    end

    methods
        % Builds the window and shows the current settings
        function obj = SettingsWindow(titleText, parameters, settings, getSummaryLabel)
            obj.Parameters = parameters;
            obj.Settings = settings;
            obj.GetSummaryLabel = getSummaryLabel;

            obj.drawUI(titleText);

            % Filling with current values
            for n = 1:numel(parameters)
                obj.setValue(n, settings.(parameters(n).field));
            end
        end

        % Waits until the user closes the window and returns the modified settings
        function settings = waitForSettings(obj)
            uiwait(obj.Figure);
            settings = obj.Settings;
        end
    end

    % UI methods
    methods (Access = private)
        function drawUI(obj, titleText)
            nbParameters = numel(obj.Parameters);
            nbSliders = sum([obj.Parameters.control] == ControlType.Slider);

            obj.Figure = uifigure(...
                "Name", titleText, ...
                "WindowStyle", "modal", ... % blocks the main window until this one is closed
                "Position", [0 0 520 430] ...
                );

            movegui(obj.Figure, "center");

            % one row per parameter, per slider, one for summary text and one for close button
            nbRows = nbParameters + nbSliders + 2;
            nbColumns = 3; % at most 3 columns: label, selectbox, inputbox

            obj.Grid = uigridlayout(...
                obj.Figure, ...
                [nbRows, nbColumns] ...
                );
            obj.Grid.ColumnWidth = {"1x", 160, 80};
            obj.Grid.RowHeight = repmat({"fit"}, 1, nbRows);
            obj.Grid.RowHeight{nbRows - 1} = "1x"; % align summary & close button to the bottom

            obj.PresetLists = gobjects(nbParameters, 1);
            obj.Spinners = gobjects(nbParameters, 1);
            obj.Sliders = gobjects(nbParameters, 1);

            for n = 1:nbParameters
                obj.createRow(n);
            end

            % Summary text
            obj.SummaryLabel = uilabel(obj.Grid, "VerticalAlignment", "bottom");
            obj.SummaryLabel.Layout.Column = [1 3];

            % Close button
            closeButton = uibutton(...
                obj.Grid, ...
                "Text", "Save", ...
                "ButtonPushedFcn", @(~, ~) delete(obj.Figure) ...
                );
            closeButton.Layout.Column = [1 3];
        end

        % Creates the controls of parameter n.
        % Layout:
        %   Label | Preset list | Spinner
        %   Slider (if any)
        function createRow(obj, n)
            p = obj.Parameters(n);

            uilabel(...
                obj.Grid, ...
                "Text", p.label, ...
                "FontWeight", "bold" ...
                );

            switch p.control
                % List of presets + spinner + slider
                case ControlType.Slider
                    obj.createList(n, [p.presetNames, "Custom"]);
                    obj.createSpinner(n);
                    obj.createSlider(n);

                % List of presets + spinner
                case ControlType.Preset
                    obj.createList(n, [p.presetNames, "Custom"]);
                    obj.createSpinner(n);

                % List only
                case ControlType.List
                    obj.createList(n, p.presetNames);
                    obj.PresetLists(n).Layout.Column = [2 3];

                % Input only
                case ControlType.Number
                    obj.createSpinner(n);
            end
        end

        function createList(obj, n, names)
            obj.PresetLists(n) = uidropdown(...
                obj.Grid, ...
                "Items", names, ...
                "ValueChangedFcn", @(list, ~) obj.selectPreset(n, list.Value) ...
                );
            obj.PresetLists(n).Layout.Column = 2;
        end

        function createSpinner(obj, n)
            p = obj.Parameters(n);
            obj.Spinners(n) = uispinner(...
                obj.Grid, ...
                "Limits", p.limits, ...
                "Step", p.step, ...
                "ValueDisplayFormat", "%g", ...
                "ValueChangedFcn", @(spinner, ~) obj.setValue(n, spinner.Value) ...
                );
            obj.Spinners(n).Layout.Column = 3;
        end

        function createSlider(obj, n)
            p = obj.Parameters(n);
            obj.Sliders(n) = uislider(...
                obj.Grid, ...
                "Limits", p.limits, ...
                "Step", p.step, ...
                "ValueChangingFcn", @(~, event) obj.changeSetting(n, event.Value), ...
                "ValueChangedFcn", @(slider, ~) obj.setValue(n, slider.Value) ...
                );
            obj.Sliders(n).Layout.Column = [1 3];
        end
    end

    % Logic methods
    methods (Access = private)
        function selectPreset(obj, n, presetName)
            p = obj.Parameters(n);
            value = p.presetValues(p.presetNames == presetName);
            if isempty(value)
                value = obj.Settings.(p.field);
            end
            obj.setValue(n, value);
        end

        % Set value of parameter n to value
        function setValue(obj, n, value)
            obj.changeSetting(n, value);
            
            % Update the slider if applicable
            if obj.Parameters(n).control == ControlType.Slider
                obj.Sliders(n).Value = value;
            end
        end

        % Changes a setting and shows it in the spinner, the list and the text.
        % Also called while the slider is being dragged.
        function changeSetting(obj, n, value)
            p = obj.Parameters(n);
            obj.Settings.(p.field) = value;

            % Update spinner input box value if applicable
            if p.control ~= ControlType.List
                obj.Spinners(n).Value = value;
            end
            
            % Update the selected preset if the custom input value falls on a value from the presets.
            if p.control ~= ControlType.Number
                preset = p.presetNames(p.presetValues == value);
                if isempty(preset)
                    preset = "Custom";
                end
                obj.PresetLists(n).Value = preset;
            end

            updateSummaryLabelText(obj);
        end

        function updateSummaryLabelText(obj)
            obj.SummaryLabel.Text = obj.GetSummaryLabel(obj.Settings);
        end
    end
end
