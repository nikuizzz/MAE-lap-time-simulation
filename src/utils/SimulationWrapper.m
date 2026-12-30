classdef SimulationWrapper
    properties
        Simulation Simulation                % Simulation
    end

    properties (Constant)
        SpeedCap = 400                       % km/h, highest speed shown in the plots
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

            if opts.showTrack
                SimulationWrapper.plotTrack(axes(figure), obj.Simulation.Track, opts.plotWithInclination);
            end

            if opts.showCurvature
                SimulationWrapper.plotTrackCurvature(axes(figure), obj.Simulation.Track, opts.plotWithInclination);
            end

            if opts.showMaximumSpeedPass
                obj.plotSpeedPass(V, opts.plotWithInclination, "Maximum cornering speed (km/h)");
            end

            if opts.showForwardPass
                obj.plotSpeedPass(F, opts.plotWithInclination, "Forward pass speed (km/h)");
            end

            if opts.showBackwardPass
                obj.plotSpeedPass(B, opts.plotWithInclination, "Backward pass speed (km/h)");
            end

            if opts.showWind
                obj.plotWind(opts.showWindVariation);
            end

            if opts.plotSpeedCurves
                obj.plotSpeedCurves(V, F, B, lapTime);
            end

            if opts.compareWithF1Data
                obj.compareWithFastF1Data(B, t);
            end
        end
    end

    % Static GUI plotting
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

            K = track.Curvature;
            K = [K K(1)];

            SimulationWrapper.plotColouredTrack( ...
                ax, ...
                track, ...
                K, ...
                withInclination, ...
                SimulationWrapper.getCurvatureColorMap(), ...
                "Curvature (1/m)", ...
                2 ...
            );

            if opts.showTitle
                title(ax, sprintf("Circuit: %s, Corner curvature", track.Name));
            end
        end

        % Plot the final speed of given simulations against the distance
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

            xlim(ax, [0 distance(end)]); ylim(ax, [0 SimulationWrapper.SpeedCap]);
            xlabel(ax, "Distance along the lap (m)");
            ylabel(ax, "Speed (km/h)");
            legend(ax, "Location", "southoutside", "Interpreter", "none");
            hold(ax, "off");
        end

        % Plot the headwind of given simulations against the distance
        function plotHeadwind(ax, track, results, names)
            distance = SimulationWrapper.getDistance(track);

            hold(ax, "on"); grid(ax, "on");

            for n = 1:numel(results)
                if isempty(results(n).headwind)
                    % empty simulation
                    continue;
                end

                headwind = [results(n).headwind, results(n).headwind(1)];

                plot(ax, ...
                    distance, ...
                    headwind, ...
                    "LineWidth", 1.2, ...
                    "SeriesIndex", n, ...
                    "DisplayName", names(n) ...
                );
            end

            % reference line at 0 m/s (handleVisibility off = not in legend)
            yline(ax, 0, "--", "HandleVisibility", "off");

            strongest = max(abs([results.headwind]));
            xlim(ax, [0 distance(end)]); ylim(ax, [-1.1 1.1] * strongest);
            xlabel(ax, "Distance along the lap (m)");
            ylabel(ax, "Headwind (m/s)");
            title(ax, "Positive = headwind, negative = tailwind");
            legend(ax, "Location", "southoutside", "Interpreter", "none");
            hold(ax, "off");
        end

        % Plot the time that a simulation has lost compared with the reference, at each place on the track
        function plotDeltaTime(ax, track, chosenResult, referenceResult)
            distance = SimulationWrapper.getDistance(track);
            deltaTime = SimulationWrapper.getTimeAlongLap(distance, chosenResult.speed) ...
                - SimulationWrapper.getTimeAlongLap(distance, referenceResult.speed);

            hold(ax, "on"); grid(ax, "on");

            plot(ax, distance, deltaTime);
            yline(ax, 0, "--");

            xlim(ax, [0 distance(end)]);
            xlabel(ax, "Distance along the lap (m)");
            ylabel(ax, "Delta time (s)");
            title(ax, sprintf("Lap time delta: %+.3f s", deltaTime(end)));
            hold(ax, "off");
        end

        % Plot where a simulation loses (red) or wins (green) time compared with the reference
        function plotDeltaMap(ax, track, withInclination, chosenResult, referenceResult)
            % For each point, we average the time lost over 100m (+-50 m) bcs the first results
            % were choppy & jumped alot. Averaging gives a better visual representation despite the loss of precision,
            % which is not that important for this plot as the delta time curve plot (plotDeltaTime) 
            % is anyways the one used when looking for precision.
            averagingDistance = 100;

            % 1 / speed = time needed for 1 m, * 100 = over 100m
            timeLost = averagingDistance * (1 ./ chosenResult.speed - 1 ./ referenceResult.speed);

            % The lap is a loop, so we add the end before the start, and the start after the end.
            % number of points on one side of the averaging window
            n = round(averagingDistance / 2 / mean(track.MiniSectorLength));

            % Adding the points before and after the finish line
            timeLost = [timeLost(end-n+1:end), timeLost, timeLost(1:n)];
            timeLost = movmean(timeLost, 2*n + 1); % moving average over the window
            
            timeLost = timeLost(n+1:end-n); % cutting back to actual values
            timeLost = [timeLost timeLost(1)]; % looping around

            SimulationWrapper.plotColouredTrack( ...
                ax, ...
                track, ...
                timeLost, ...
                withInclination, ...
                SimulationWrapper.getDeltaColorMap(), ...
                sprintf("Time lost (s per %d m), negative = time won", averagingDistance), ...
                4 ...
            );

            if any(timeLost)
                clim(ax, [-1 1] * max(abs(timeLost)));
            end
        end

        % Plot the headwind on the track map, with arrows for the wind direction & speed
        function plotWindMap(ax, track, weather)
            h = weather.getHeadwind(track);
            h = [h h(1)];

            [rX, rY, ~] = SimulationWrapper.plotColouredTrack( ...
                ax, ...
                track, ...
                h, ...
                false, ... % no inclination for wind map
                SimulationWrapper.getWindColorMap(), ...
                "Headwind (m/s), negative = tailwind", ...
                4 ...
            );

            clim(ax, [-1 1] * max(abs(h)));
            title(ax, sprintf("Circuit: %s, Headwind acting on the car, with a %.1f m/s wind from %s", ...
                track.Name, weather.WindSpeed, string(weather.WindDirection)));

            [u, v] = weather.getWind(track);
            maxWindSpeed = max(hypot(u, v));
            i = 1:100:numel(u);
            trackSize = max(max(rX) - min(rX), max(rY) - min(rY));
            arrowScale = 0.05 * trackSize / maxWindSpeed;
            hold(ax, "on");
            quiver(ax, rX(i), rY(i), u(i) * arrowScale, v(i) * arrowScale, 0, 'black');
            hold(ax, "off");
        end
    end

    % Validation plots
    methods(Access = private)
        % Plot the speed of vector S against the track (works for max speed
        % pass, forward pass, backward pass).
        function plotSpeedPass(obj, S, withInclination, titleText)
            S = min(S, obj.SpeedCap);
            ax = axes(figure);

            SimulationWrapper.plotColouredTrack( ...
                ax, ...
                obj.Simulation.Track, ...
                S, ...
                withInclination, ...
                SimulationWrapper.getSpeedColorMap(), ...
                "Speed (km/h)", ...
                2 ...
            );

            if max(S) > min(S)
                clim(ax, [min(S) max(S)]);
            end
            title(ax, sprintf("Circuit: %s, %s", obj.Simulation.Track.Name, titleText));
        end

        % Plot the headwind on the track map.
        % showVariation = true adds a second figure: the wind speed along the lap.
        function plotWind(obj, showVariation)
            track = obj.Simulation.Track;
            weather = obj.Simulation.Weather;

            if weather.WindSpeed == 0
                warning("The wind speed is 0, there is no wind to plot.");
                return;
            end

            % Figure 1: headwind map
            SimulationWrapper.plotWindMap(axes(figure), track, weather);

            % Figure 2: wind speed along the lap
            if showVariation
                [u, v] = weather.getWind(track);
                windSpeed = hypot([u u(1)], [v v(1)]);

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

    % Plotting helpers
    methods(Static, Access = private)
        % Distance (m) of each race line point from the start. The last value closes the lap.
        function distance = getDistance(track)
            % MiniSectorLength(n) goes from point n-1 to point n, so we shift it by one
            sectors = [track.MiniSectorLength(2:end), track.MiniSectorLength(1)];
            distance = [0, cumsum(sectors)];
        end

        % time of each position across the lap.
        function time = getTimeAlongLap(distance, speed)
            nspeed = [speed(2:end), speed(1)];
            time = [0, cumsum(diff(distance) ./ nspeed)];
        end

        % Helper function for plotting any coloured map (speed passes, curvature, headwind, delta time)
        %   values: (1, N) vector of values to colour the track with
        %   colours: custom color map
        %   label: text of the colour bar
        function [rX, rY, rZ] = plotColouredTrack(ax, track, values, withInclination, colours, label, lineWidth)
            [rX, rY, rZ] = track.getTrackLines();

            if ~withInclination
                rZ = rZ .* 0;
            end

            axis(ax, "equal"); axis(ax, "off");
            patch(ax, [rX(:); NaN], [rY(:); NaN], [rZ(:); NaN], [values(:); NaN], ...
                'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', lineWidth);

            colormap(ax, colours);
            cb = colorbar(ax);
            cb.Label.String = label;
            SimulationWrapper.plotWithInclination(ax, rZ);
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

        % Delta color map: green = wins time, grey = 0, red = loses time.
        function cmap = getDeltaColorMap()
            n = 256;
            stops  = [0 0.3 0.5 0.7 1];
            colors = [0 0.35 0; 0 0.7 0; 0.85 0.85 0.85; 0.95 0.1 0.1; 0.5 0 0];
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
