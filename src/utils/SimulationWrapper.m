classdef SimulationWrapper
    properties
        Simulation Simulation                % Simulation
        SpeedCap = 400                       % km/h
    end

    properties (Constant)
        ValidationFolder = "..\data\validation\"
        HeightScale = 1.5                    % heights are drawn 1.5x bigger in the 3D plots
    end

    methods
        function obj = SimulationWrapper(simulation)
            obj.Simulation = simulation;
        end

        % Runs the simulation, plots the requested figures and returns the
        % lap time.
        function [t] = run(obj, opts)
            arguments
                obj
                opts.showTrack (1,1) logical = false
                opts.showCurvature (1,1) logical = false
                opts.showMaximumSpeedPass (1,1) logical = false
                opts.showForwardPass (1,1) logical = false
                opts.showBackwardPass (1,1) logical = false
                opts.plotSpeedCurves (1,1) logical = false
                opts.showWind (1,1) logical = false
                opts.showWindVariation (1,1) logical = false % has effect only if showWind = true
                opts.compareWithF1Data (1,1) logical = false
                opts.plotWithInclination (1,1) logical = false
            end

            [F, B, t, V] = obj.Simulation.getResults();

            % Closing the loop & converting to km/h
            F = [F F(1)] * 3.6;
            B = [B B(1)] * 3.6;
            V = [V V(1)] * 3.6;

            lapTime = Utils.formatLapTime(t);

            [rX, rY, rZ] = obj.Simulation.Track.getTrackLines();

            if ~opts.plotWithInclination
                rZ = rZ .* 0;
            end

            if opts.showTrack
                SimulationWrapper.plotTrack(axes(figure), obj.Simulation.Track, opts.plotWithInclination);
            end

            if opts.showCurvature
                SimulationWrapper.plotTrackCurvature(axes(figure), obj.Simulation.Track, opts.plotWithInclination);
            end

            if opts.showMaximumSpeedPass
                obj.plotSpeedPass(rX, rY, rZ, V, "Maximum cornering speed (km/h)");
            end

            if opts.showForwardPass
                obj.plotSpeedPass(rX, rY, rZ, F, "Forward pass speed (km/h)");
            end

            if opts.showBackwardPass
                obj.plotSpeedPass(rX, rY, rZ, B, "Backward pass speed (km/h)");
            end

            if opts.showWind
                obj.plotWind(rX, rY, opts.showWindVariation);
            end

            if opts.plotSpeedCurves
                obj.plotSpeedCurves(V, F, B, lapTime);
            end

            if opts.compareWithF1Data
                obj.compareWithFastF1Data(B, t);
            end
        end
    end

    % Static methods for plotting into given axes, which don't need a simulation object
    methods(Static)
        % Plot the track lines
        function plotTrack(ax, track, withInclination, opts)
            arguments
                ax
                track Track
                withInclination (1,1) logical
                opts.showTitle (1,1) logical = true
            end

            [rX, rY, rZ, blX, blY, brX, brY, cZ] = track.getTrackLines();

            if ~withInclination
                rZ = rZ .* 0;
                cZ = cZ .* 0;
            end

            hold(ax, "on"); axis(ax, "equal"); axis(ax, "off"); grid(ax, "off");
            plot3(ax, rX, rY, rZ, blX, blY, cZ, brX, brY, cZ);
            if opts.showTitle
                title(ax, sprintf("Circuit: %s, Length (m): %.0f", track.Name, track.LengthM));
            end
            legend(ax, "Racing line", "Left line", "Right line");
            SimulationWrapper.plotWithInclination(ax, rZ);
            hold(ax, "off");
        end

        % Plot the track curvature
        function plotTrackCurvature(ax, track, withInclination, opts)
            arguments
                ax
                track Track
                withInclination (1,1) logical
                opts.showTitle (1,1) logical = true
            end

            [rX, rY, rZ] = track.getTrackLines();

            if ~withInclination
                rZ = rZ .* 0;
            end

            K = track.Curvature;
            K = [K K(1)];

            axis(ax, "equal"); axis(ax, "off");
            if opts.showTitle
                title(ax, sprintf("Circuit: %s, Corner curvature", track.Name));
            end
            patch(ax, [rX(:); NaN], [rY(:); NaN], [rZ(:); NaN], [K(:); NaN], ...
                'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 2);
            colormap(ax, SimulationWrapper.getCurvatureColorMap());
            cb = colorbar(ax);
            cb.Label.String = "Curvature (1/m)";
            SimulationWrapper.plotWithInclination(ax, rZ);
        end

        % Plot the final speed of several simulations on the same track, against the distance
        %   results: one struct per simulation with speed (m/s) and lapTime (s), empty means the simulation was not run
        %   names: name of each simulation (for legend)
        function plotSpeedComparison(ax, track, results, names)
            distance = SimulationWrapper.getDistance(track);

            hold(ax, "on"); grid(ax, "on");

            for n = 1:numel(results)
                if isempty(results(n).speed)
                    % empty simulation
                    continue;
                end

                speed = [results(n).speed, results(n).speed(1)] * 3.6;
                lapTime = Utils.formatLapTime(results(n).lapTime);

                plot(ax, ...
                    distance, ...
                    speed, ...
                    "LineWidth", 1.2, ...
                    "SeriesIndex", n, ...
                    "DisplayName", names(n) + " (" + lapTime + ")" ...
                );
            end

            xlim(ax, [0 distance(end)]); ylim(ax, [0 inf]);
            xlabel(ax, "Distance along the lap (m)");
            ylabel(ax, "Speed (km/h)");
            legend(ax, "Location", "southoutside", "Interpreter", "none");
            hold(ax, "off");
        end

        % Add a vertical line for each corner to a plot against the distance
        %   corners: table with number, name and distance_m, one row per corner
        function addCornerLines(ax, corners, opts)
            arguments
                ax
                corners table
                opts.showNames (1,1) logical = true
            end

            labels = SimulationWrapper.getCornerLabels(corners);

            for n = 1:height(corners)
                line = xline(ax, corners.distance_m(n), ":", "HandleVisibility", "off"); % "off" = not in the legend
                if opts.showNames
                    line.Label = labels(n);
                    line.FontSize = 8;
                    line.Interpreter = "none";

                    % Names alternate between top and bottom, otherwise those of a chicane overlap
                    if mod(n, 2) == 0
                        line.LabelVerticalAlignment = "bottom";
                    end
                end
            end
        end

        % Add a dot and the name of each corner to a track map
        %   corners: table with number, name and distance_m, one row per corner
        function addCornerNames(ax, track, corners, withInclination)
            [rX, rY, rZ] = track.getTrackLines();

            if ~withInclination
                rZ = rZ .* 0;
            end

            distance = SimulationWrapper.getDistance(track);
            labels = SimulationWrapper.getCornerLabels(corners);

            hold(ax, "on");
            for n = 1:height(corners)
                [~, i] = min(abs(distance - corners.distance_m(n))); % closest race line point
                plot3(ax, rX(i), rY(i), rZ(i), "k.", "MarkerSize", 10, "HandleVisibility", "off");
                text(ax, rX(i), rY(i), rZ(i), "  " + labels(n), "FontSize", 8, "Interpreter", "none");
            end
            hold(ax, "off");
        end
    end

    methods(Access = private)
        % Plot the speed of vector S against the track (works for max speed
        % pass, forward pass, backward pass).
        function plotSpeedPass(obj, rX, rY, rZ, S, titleText)
            S = min(S, obj.SpeedCap);

            figure; axis equal; axis off;
            title(sprintf("Circuit: %s, %s", obj.Simulation.Track.Name, titleText));
            patch([rX(:); NaN], [rY(:); NaN], [rZ(:); NaN], [S(:); NaN], ...
                'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 2);

            colormap(SimulationWrapper.getSpeedColorMap());
            if max(S) > min(S)
                clim([min(S) max(S)]);
            end
            cb = colorbar;
            cb.Label.String = "Speed (km/h)";
            SimulationWrapper.plotWithInclination(gca, rZ);
        end

        % Plot the headwind against the track, with arrows for the wind.
        % showVariation = true adds a second figure: the wind speed along the lap.
        function plotWind(obj, rX, rY, showVariation)
            track = obj.Simulation.Track;
            weather = obj.Simulation.Weather;

            if weather.WindSpeed == 0
                warning("The wind speed is 0, there is no wind to plot.");
                return;
            end

            [u, v] = weather.getWind(track);
            h = weather.getHeadwind(track);

            u = [u u(1)];
            v = [v v(1)];
            h = [h h(1)];
            windSpeed = hypot(u, v);

            % Figure 1: headwind map
            figure; hold on; axis equal; axis off;
            title(sprintf("Circuit: %s, Headwind acting on the car, with a %.1f m/s wind from %s", ...
                track.Name, weather.WindSpeed, string(weather.WindDirection)));
            patch([rX(:); NaN], [rY(:); NaN], [h(:); NaN], ...
                'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 4);

            colormap(SimulationWrapper.getWindColorMap());
            clim([-1 1] * max(abs(h)));
            cb = colorbar;
            cb.Label.String = "Headwind (m/s), negative = tailwind";

            % One arrow every 100 points, the longest is 6 % of the track size
            i = 1:100:numel(u);
            trackSize = max(max(rX) - min(rX), max(rY) - min(rY));
            arrowScale = 0.06 * trackSize / max(windSpeed);
            quiver(rX(i), rY(i), u(i) * arrowScale, v(i) * arrowScale, 0, 'black');
            hold off;

            % Figure 2: wind speed along the lap
            if showVariation
                d = linspace(0, sum(track.MiniSectorLength), numel(windSpeed));
                largestChange = weather.WindSpeed * weather.WindVariation / 100;

                figure; hold on; grid on;
                plot(d, windSpeed, "LineWidth", 1.2);
                yline(weather.WindSpeed, "--", "LineWidth", 1.2);
                yline(weather.WindSpeed + [-1 1] * largestChange, ":", "LineWidth", 1.2);

                xlim([0 d(end)]); ylim([0 1.2 * (weather.WindSpeed + largestChange)]);

                title(sprintf("Circuit: %s, Wind speed along the lap (variation %.0f %%)", ...
                    track.Name, weather.WindVariation));
                legend("Wind speed", "Mean wind", "Limits of the variation", "Location", "southeast");
                xlabel("Distance along the lap (m)");
                ylabel("Wind speed (m/s)");
                hold off;
            end
        end

        % Plot the speed curves against the distance along the lap
        function plotSpeedCurves(obj, V, F, B, lapTime)
            d = linspace(0, sum(obj.Simulation.Track.MiniSectorLength), size(V, 2));
            V = min(V, obj.SpeedCap);

            figure; hold on; grid on;

            plot(d, V, ":", "LineWidth", 1.2);       % Max cornering speed pass
            plot(d, F, "--", "LineWidth", 1.2);      % Forward pass
            plot(d, B, "LineWidth", 1.5);            % Backward pass

            xlim([0 d(end)]); ylim([0 obj.SpeedCap]);

            title(sprintf("Circuit: %s, Speed profile (lap time %s)", obj.Simulation.Track.Name, lapTime));
            legend("Maximum cornering speed (inf capped)", "Forward pass", "Backward pass", "Location", "southeast");
            xlabel("Distance along the lap (m)");
            ylabel("Speed (km/h)");

            hold off;
        end

        % Compare simulation results with FastF1 data (subject to have
        % loaded FastF1 telemetry into the validation folder as a .mat
        % file)
        function compareWithFastF1Data(obj, B, t)
            file = fullfile(obj.ValidationFolder, obj.Simulation.Track.Name + ".mat");
            FastF1 = load(file);

            trackName = obj.Simulation.Track.Name;

            d = linspace(0, sum(obj.Simulation.Track.MiniSectorLength), size(B, 2));
            figure; hold on; grid on;

            plot(FastF1.distance, FastF1.speed, "LineWidth", 1.5);    % FastF1 (real) speed curve
            plot(d, B, "LineWidth", 1.5);                             % Simulation speed curve

            xlim([0 d(end)]); ylim([0 obj.SpeedCap]);

            realLapTime = Utils.formatLapTime(FastF1.lapTime);
            simulationLapTime = Utils.formatLapTime(t);

            % negative = simulation is faster
            delta = t - FastF1.lapTime;

            realLegendText = sprintf("Real (%s)", realLapTime);
            simulationLegendText = sprintf("Simulation (%s)", simulationLapTime);

            title(sprintf("Circuit: %s, simulation vs real speed (delta %+.3f s)", trackName, delta));
            legend(realLegendText, simulationLegendText, "Location", "southeast");
            xlabel("Distance along the lap (m)");
            ylabel("Speed (km/h)");

            hold off;

            fprintf("---- Track: %s\n", trackName);
            fprintf("     Simulation lap time:        %s\n", simulationLapTime);
            fprintf("     Real lap time:              %s\n", realLapTime);
            fprintf("     Delta (simulation - real):  %+.3f s\n", delta);
            fprintf("     Speed range (real):         %.0f - %.0f km/h\n", min(FastF1.speed), max(FastF1.speed));
            fprintf("     Speed range (simulation):   %.0f - %.0f km/h\n", min(B), max(B));
            fprintf("\n");
        end
    end

    methods(Static, Access = private)
        % Distance (m) of each race line point from the start. The last value closes the lap.
        function distance = getDistance(track)
            % MiniSectorLength(n) goes from point n-1 to point n, so we shift it by one
            sectors = [track.MiniSectorLength(2:end), track.MiniSectorLength(1)];
            distance = [0, cumsum(sectors)];
        end

        % Example: ["T1 La Source", "T2 Eau Rouge", "T5"]. Not every corner has a name.
        function labels = getCornerLabels(corners)
            names = corners.name;
            names(ismissing(names)) = "";
            labels = strip("T" + corners.number + " " + names);
        end

        function plotWithInclination(ax, rZ)
            if any(rZ)
                view(ax, 3);
                daspect(ax, [1 1 1/SimulationWrapper.HeightScale]);
                set(ax, 'Clipping', 'off');   % don't cut the track when zooming in
            end
        end

        % Curvature color map. Most corners are far below the maximum (one tight
        % hairpin), so the colors change faster at the start of the scale.
        function cmap = getCurvatureColorMap()
            n = 256;
            stops  = [0 0.10 0.22 0.45 1];
            colors = [0 1 0; 1 1 0; 1 0.5 0; 1 0 0; 0.5 0 0.5];
            cmap = interp1(stops, colors, linspace(0, 1, n));
        end

        % Wind color map: blue = tailwind, grey = 0, red = headwind
        function cmap = getWindColorMap()
            n = 256;
            stops  = [0 0.5 1];
            colors = [0.13 0.40 0.67; 0.88 0.88 0.88; 0.70 0.09 0.17];
            cmap = interp1(stops, colors, linspace(0, 1, n));
        end

        % Speed color map
        function cmap = getSpeedColorMap()
            n = 256;
            stops  = linspace(0, 1, 9);
            colors = [0.050 0.030 0.528;
                0.274 0.012 0.623;
                0.452 0.003 0.660;
                0.614 0.093 0.618;
                0.746 0.220 0.519;
                0.851 0.349 0.416;
                0.934 0.484 0.318;
                0.985 0.636 0.221;
                0.989 0.810 0.145];
            cmap = interp1(stops, colors, linspace(0, 1, n));
        end
    end
end
