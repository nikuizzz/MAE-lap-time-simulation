# Our model's results are compared against real F1 data coming from FastF1.
# This script converts FastF1 data (pole lap time, speed curves) into .mat files that the validation script loads

import fastf1
from scipy.io import savemat
from pathlib import Path

root = Path(__file__).parent
fastf1.Cache.enable_cache(str(root / ".f1cache"))

mat_folder = root / "data" / "validation"
mat_folder.mkdir(parents=True, exist_ok=True)

tracks = {
    "Monza":       "Italian Grand Prix",
    "Spa":         "Belgian Grand Prix",
    "Silverstone": "British Grand Prix",
    "Suzuka":      "Japanese Grand Prix",
    "Shanghai":    "Chinese Grand Prix",
}

for track_name, event_name in tracks.items():
    session = fastf1.get_session(2018, event_name, "Q")   # year, event, session

    session.load()

    lap = session.laps.pick_fastest()

    lw = lap.get_weather_data()
    print(lw["AirTemp"], lw["Pressure"], lw["Humidity"])

    telemetry = lap.get_telemetry()

    savemat(str(mat_folder / f"{track_name}.mat"), {
        "distance": telemetry["Distance"].to_numpy(),
        "speed":    telemetry["Speed"].to_numpy(),
        "lapTime":  lap["LapTime"].total_seconds(),
    })