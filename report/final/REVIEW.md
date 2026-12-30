# Review of the final report

`MAE_final_work.pdf`: 13 pages, compiles without errors. Blue = new or changed, red = missing. Your other sentences are word for word from the draft.
Nothing was committed and no code was changed.

## What you have to do

Nothing is red any more. Turn the blue off when you are happy with the text (see below).

**Corrected on 30 December, after your review of all sections:**

- §4.1 names the source of the Catalunya lap (last reference). Check that the link is the page you used.
- §1.2: friction coefficients of the TUMFTM file removed, rear wing sentences changed.
- Power curve test and fuel burn test removed (§1.5, §1.8 and the conclusion).
- §1.7 Weather now has three parts: air density, wind, rain (before: §1.7 and §1.8). Limitations are now §1.8.
- The altitude and the default pressure moved from the weather to §2.3. The MathWorks reference is removed.
- §5.1 describes the six tabs of the merged code.
- §2.3 is shorter: no number of laps, median, smoothing or seasons, nothing about the effect of the slope on the lap time. Figure 2 has two parts, the height plot (drawn again with larger text) and the 3D plot of Spa.
- §1.7.1 cites the Wikipedia page of the Tetens equation. §1.7.2: the wind ignores elevation, vegetation and buildings.
- §4: green and red differences in Table 3, Spa sentence removed, top speed linked to the setup, new text for the rear wing, reasons for Suzuka and Austin (checked with the model).
- §5: your screenshots are Figures 8 and 9, shorter list of the tabs. §6: limitation of the base car, next steps and ideas.
- To stay at 13 pages: margins 2 cm (before 2.3 cm), some figures a little smaller, links of the references in the text font. **The last page is full:** any longer text gives a page 14.

Last step: turn the blue off (one line at the top of the `.tex`, the new version is in its comment). I tested it: still 13 pages.

## What is new

- **Introduction:** weather, application, new overview.
- **§1:** fuel, rear wing (Eq. 2), slope in the formulas, weather (1.7: air density, wind, rain), new limitations (1.8).
- **§2:** 8 circuits, elevation (2.3).
- **§4:** new lap times, wing (4.4), air density (4.5), wind and rain (4.6). "Coming from FastF1" is removed, because the Catalunya lap has another source.
- **§5:** the application (new). **§6:** rewritten, only the first paragraph is from the draft. **References:** 13 new ones.

**Removed to save space:** the zooms on curvature, maximum speed, forward and backward pass; plot titles; white space. The three passes are now one figure. References are in a smaller font.

## Differences and small problems found

1. `README.txt` is old: it says that `main.m` runs Catalunya (it runs Spa with 3 m/s of wind), and it does not mention `app`.
2. The notes say that 10 % too much or too little wing costs "almost nothing". It is up to 0.17 s (Silverstone, 90 %), so I wrote "less than 0.2 s".
3. Top speed: 319 to 322 km/h on the 6 validation circuits. The 317 km/h is Zandvoort, so it is not in §4.3.
4. The notes still have `695e3` W in one place. The code uses 695 kW.
5. Slope: the height comes from the closest centre line point, which makes small steps. The slope reaches 23 % at Austin, but 14 % as an average over 50 m. With or without slope, the lap time changes by 0.16 s at most, so it is not in the report.
6. `MiniSectorLength(n)` is the distance before point n, but the passes use it for the distance after it. All distances are 1.24 to 1.26 m, so the effect should be negligible (not tested).

## Removed from §2.3, for the README

> We also tried to use the FastF1 positions as the race line. Their points are typically 16 to 23 m apart and not exact, which creates false corners: the laps were 2.6 to 15.4 s slower on the 5 circuits that we tested. This is why we kept the TUMFTM race line.

These numbers come from the notes, I did not run this test again.

## Checked and not checked

- **Run again tonight with the frozen model, all equal to the notes:** lap times, wing, air density, wind and rain studies, Monza example.
- **Read again in the source:** TUMFTM file, wing shares, Pirelli, Autosport, Formula Dream, NASA.
- The FIA, Wikipedia and NCAR pages were not opened again.
- **App:** I did not start it. §5 comes from the code, and your screenshots show the same values as Table 6.
