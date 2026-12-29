# Adds the elevation of the track to the track files of the TUMFTM database.
# FastF1 gives the position (X, Y, Z) of the cars during a session. We only use Z (the height): the
# X, Y points are too far apart (about 20 m) to replace the TUMFTM race line.
#
# For each circuit:
#   1. take the fastest qualifying lap of every driver
#   2. rotate and move the FastF1 coordinates so that they match the TUMFTM race line
#   3. find the race line point that is the closest to each FastF1 point
#   4. take the median height of all the laps
#   5. give each centre line point the height of the closest race line point (column z_m)
# We assume that the track has no banking: the height is the same on the whole width of the track.
#
# The track files are overwritten, but only z_m changes, so the script can be run again.
# Usage: python fastf1_elevation.py            (all circuits)
#        python fastf1_elevation.py Spa Monza  (only these ones)

import sys
from pathlib import Path

import fastf1
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree

root = Path(__file__).parent
raceline_folder = root / "data" / "track" / "racelines"
track_folder = root / "data" / "track" / "tracks"

# FastF1 has no 2018 positions for the last three circuits. The height of a track does not depend on
# the season, so we take them from 2021.
tracks = {
    "Monza":       (2018, "Italian Grand Prix"),
    "Spa":         (2018, "Belgian Grand Prix"),
    "Silverstone": (2018, "British Grand Prix"),
    "Suzuka":      (2018, "Japanese Grand Prix"),
    "Shanghai":    (2018, "Chinese Grand Prix"),
    "Catalunya":   (2021, "Spanish Grand Prix"),
    "Austin":      (2021, "United States Grand Prix"),
    "Zandvoort":   (2021, "Dutch Grand Prix"),
}

GRID_STEP = 5          # m, step of the height profile
SMOOTHING = 20         # m, width of the Gaussian average along the lap
SEARCH_WINDOW = 150    # m, see project_lap


def get_laps(year, event):
    """Fastest qualifying lap of each driver, as arrays of X, Y, Z in metres."""
    session = fastf1.get_session(year, event, "Q")
    session.load(weather=False, messages=False)

    laps = []
    for driver in session.drivers:
        lap = session.laps.pick_drivers(driver).pick_fastest()
        if lap is None:                                      # no timed lap
            continue
        xyz = lap.get_pos_data()[["X", "Y", "Z"]].to_numpy(float) / 10    # FastF1 uses 1/10 m
        moving = np.r_[True, np.hypot(*np.diff(xyz[:, :2], axis=0).T) > 0.05]
        if moving.sum() > 150:                               # ignore incomplete laps
            laps.append(xyz[moving])
    return laps


def align(points, line):
    """Rotation R and translation t that move the FastF1 points onto the race line (ICP method)."""
    tree = cKDTree(line)
    best_error = np.inf
    for angle in np.deg2rad(np.arange(0, 360, 20)):          # several starts, to avoid a wrong match
        R = np.array([[np.cos(angle), -np.sin(angle)], [np.sin(angle), np.cos(angle)]])
        t = line.mean(0) - R @ points.mean(0)
        for _ in range(40):
            target = line[tree.query(points @ R.T + t)[1]]
            U, _, Vt = np.linalg.svd((points - points.mean(0)).T @ (target - target.mean(0)))
            R = Vt.T @ np.diag([1, np.linalg.det(Vt.T @ U.T)]) @ U.T
            t = target.mean(0) - R @ points.mean(0)
        error = np.sqrt(np.mean(tree.query(points @ R.T + t)[0] ** 2))
        if error < best_error:
            best_error, best_R, best_t = error, R, t
    return best_R, best_t, best_error


def project_lap(points, line, s, length):
    """Distance along the race line of each point.

    We only search the closest race line point around the distance already driven. Otherwise, a point
    could be matched with another part of the track (Suzuka crosses over itself).
    """
    driven = np.r_[0, np.cumsum(np.hypot(*np.diff(points, axis=0).T))]
    closest = s[cKDTree(line).query(points)[1]]
    start = np.angle(np.mean(np.exp(2j * np.pi * (closest - driven) / length))) * length / (2 * np.pi)

    result = np.zeros(len(points))
    for i, point in enumerate(points):
        gap = np.abs((s - (start + driven[i]) + length / 2) % length - length / 2)
        candidates = np.flatnonzero(gap < SEARCH_WINDOW)
        result[i] = s[candidates[np.argmin(np.sum((line[candidates] - point) ** 2, axis=1))]]
    return result


def median_height(distances, heights, length):
    """Height every GRID_STEP metres: median of all the laps, then smoothed.

    Some laps contain wrong heights (up to 16 m off). The median ignores them, a mean would not.
    """
    grid = np.linspace(0, length, round(length / GRID_STEP), endpoint=False)
    profiles = [np.interp(grid, d, z, period=length) for d, z in zip(distances, heights)]
    profile = np.median(profiles, axis=0)
    return grid, gaussian_filter1d(profile, SMOOTHING / GRID_STEP, mode="wrap")     # the lap is a loop


def distance_along(line):
    """Distance of each point from the first one, and length of the whole loop."""
    steps = np.hypot(*(np.roll(line, -1, axis=0) - line).T)
    return np.r_[0, np.cumsum(steps)[:-1]], steps.sum()


def add_elevation(name, year, event):
    line = np.loadtxt(raceline_folder / f"{name}.csv", delimiter=",")
    s, length = distance_along(line)

    laps = get_laps(year, event)
    R, t, error = align(laps[0][:, :2], line)

    distances = [project_lap(lap[:, :2] @ R.T + t, line, s, length) for lap in laps]
    heights = [lap[:, 2] for lap in laps]
    grid, profile = median_height(distances, heights, length)

    # Both files start at the same place, so the centre line can be projected like a lap
    file = track_folder / f"{name}.csv"
    rows = [row.split(",")[:4] for row in file.read_text().splitlines()[1:] if row.strip()]
    centre = np.array(rows, dtype=float)[:, :2]
    z = np.interp(project_lap(centre, line, s, length), grid, profile, period=length)
    z -= z.min()                                             # lowest point of the lap = 0 m

    with open(file, "w", newline="\r\n") as f:
        f.write("# x_m,y_m,w_tr_right_m,w_tr_left_m,z_m\n")
        f.writelines(f"{','.join(row)},{height:.3f}\n" for row, height in zip(rows, z))

    print(f"{name}: {len(laps)} laps ({year}), alignment error {error:.1f} m, "
          f"highest point {z.max():.1f} m")


if __name__ == "__main__":
    cache = root / ".f1cache"
    cache.mkdir(exist_ok=True)
    fastf1.Cache.enable_cache(str(cache))
    fastf1.set_log_level("ERROR")

    for track_name in sys.argv[1:] or tracks:
        add_elevation(track_name, *tracks[track_name])
