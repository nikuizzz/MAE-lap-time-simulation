classdef Utils
    % Small helper functions shared by the project, called as Utils.name(...)

    methods(Static)

        % Lap time as "m:ss.sss" (e.g. 75.0259 s -> "1:15.026")
        function lapTime = formatLapTime(t)
            tMs = round(t, 3);              % round first, so 59.9996 s gives 1:00.000
            lapTime = sprintf("%d:%06.3f", floor(tMs/60), mod(tMs, 60));
        end
    end
end
