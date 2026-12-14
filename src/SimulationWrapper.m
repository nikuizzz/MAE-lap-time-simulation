classdef SimulationWrapper
    properties
        Simulation Simulation                % Simulation
        SpeedCap = 400                       % km/h
    end

    properties (Constant)
        ValidationFolder = "..\data\validation\"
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
                opts.compareWithF1Data (1,1) logical = false
            end

            [F, B, t, V] = obj.Simulation.getResults();

            % Closing the loop & converting to km/h
            F = [F F(1)] * 3.6;
            B = [B B(1)] * 3.6;
            V = [V V(1)] * 3.6;

            lapTime = Utils.formatLapTime(t);

            [cX, cY, lX, lY, rX, rY] = obj.getTrackLines();

            if opts.showTrack
                obj.plotTrack(cX, cY, lX, lY, rX, rY);
            end

            if opts.showCurvature
                obj.plotTrackCurvature(cX, cY);
            end

            if opts.showMaximumSpeedPass
                obj.plotSpeedPass(cX, cY, V, "Maximum cornering speed (km/h)");
            end

            if opts.showForwardPass
                obj.plotSpeedPass(cX, cY, F, "Forward pass speed (km/h)");
            end

            if opts.showBackwardPass
                obj.plotSpeedPass(cX, cY, B, "Backward pass speed (km/h)");
            end

            if opts.plotSpeedCurves
                obj.plotSpeedCurves(V, F, B, lapTime);
            end

            if opts.compareWithF1Data
                obj.compareWithFastF1Data(B, t);
            end
        end
    end

    methods(Access = private)
        % Track lines, looped around
        function [cX, cY, lX, lY, rX, rY] = getTrackLines(obj)
            track = obj.Simulation.Track;
            cX = [track.RacingLine.X track.RacingLine.X(1)];
            cY = [track.RacingLine.Y track.RacingLine.Y(1)];
            lX = [track.LeftLine.X track.LeftLine.X(1)];
            lY = [track.LeftLine.Y track.LeftLine.Y(1)];
            rX = [track.RightLine.X track.RightLine.X(1)];
            rY = [track.RightLine.Y track.RightLine.Y(1)];
        end

        % Plot the track lines
        function plotTrack(obj, cX, cY, lX, lY, rX, rY)
            track = obj.Simulation.Track;
            figure; hold on; axis equal; axis off; grid off;
            plot(cX, cY, lX, lY, rX, rY);
            title(sprintf("Circuit: %s, Length (m): %.0f", track.Name, track.LengthM));
            legend("Racing line", "Left line", "Right line");
            hold off;
        end

        % Plot the track curvature
        function plotTrackCurvature(obj, cX, cY)
            K = obj.Simulation.Track.Curvature;
            K = [K K(1)];

            figure; axis equal; axis off;
            title(sprintf("Circuit: %s, Corner curvature", obj.Simulation.Track.Name));
            patch([cX(:); NaN], [cY(:); NaN], [K(:); NaN], ...
                'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 2);
            colormap(SimulationWrapper.getCurvatureColorMap());
            cb = colorbar;
            cb.Label.String = "Curvature (1/m)";
        end

        % Plot the speed of vector S against the track (works for max speed
        % pass, forward pass, backward pass).
        function plotSpeedPass(obj, cX, cY, S, titleText)
            S = min(S, obj.SpeedCap);

            figure; axis equal; axis off;
            title(sprintf("Circuit: %s, %s", obj.Simulation.Track.Name, titleText));
            patch([cX(:); NaN], [cY(:); NaN], [S(:); NaN], ...
                'EdgeColor', 'interp', 'FaceColor', 'none', 'LineWidth', 2);

            colormap(SimulationWrapper.getSpeedColorMap());
            if max(S) > min(S)
                clim([min(S) max(S)]);
            end
            cb = colorbar;
            cb.Label.String = "Speed (km/h)";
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

        % Curvature color map
        function cmap = getCurvatureColorMap()
            n = 256;
            stops  = [0 0.40 0.65 0.85 1];
            colors = [0 1 0; 1 1 0; 1 0.5 0; 1 0 0; 0.5 0 0.5];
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
