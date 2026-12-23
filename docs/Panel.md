# Using the panel

[Project overview](../README.md) | [Screenshots](Screenshots.md) | [Methods](../METHODS.md)

## Choose a trap and a case

**Mark II** has 16 electrodes and uses three at each end. **Mark III** has 12 and uses two. Each case adds one piece of the real experiment to an ideal trap, so you can see what that piece does.

| Case | Mark II | Mark III |
| ---: | --- | --- |
| 1 | Nominal lengths, line beam, uniform field | Nominal lengths, line beam, uniform field |
| 2 | Published lengths | Field map |
| 3 | Adds the beam image, parallel beam | Adds the beam image, parallel beam |
| 4 | Adds beam divergence | Adds beam divergence |
| 5 | Adds the field map | Adds individual lengths |
| 6 | Not defined | Case 4 with a uniform field |

The Mark III lengths in this package are nominal. Its table of individual lengths starts blank. Fill in all 12 lengths and 11 gaps before using Case 5.

## Run a sample

Set the number of decays in **Target** and click **Run sample**. **Fixed vertices** stops after that many decays. The other stopping rule waits for a chosen number of trapped protons, up to a ceiling.

Check **Unknown** before anything else. It counts the protons the program could not classify, for example because a path left the field map. They are not losses. If the count is above zero, find out why before using the fraction.

To follow one proton, enter its number in **Event ID** and click **Trace**. **3D path** draws the same track.

## Scan

**First n** and **Last n** set the range of grounded electrodes. **Length** runs each length and an ideal reference. **Position** moves the well one electrode at a time. **Repeat** runs the same setup with new seeds and shows how much the answer moves by chance.

To compare the four combinations of field and beam, choose **Proton Trap > Compare field and beam models**.

To correct measured ratios, run a length scan, then choose **Enter measured rate ratios** and **Fit ratios with scan factors** in the menu. The fit needs at least three lengths. It plots the original and corrected slopes and prints the relative change in lifetime.

## Work with the beam image

**Settings > Regions...** opens the image and lets you draw up to eight boxes away from the beam. **Apply plane** fits a sloping background. **Apply mean** subtracts one level. Pixels covered by two boxes count once. Build the model again after changing the boxes.

For your own image, choose **Import beam TIFF...** and check the pixel pitch, crop and center. Give each exposure its own ID so you can find it later in the log.

In the synthetic image the background is 135.7 + 0.18x − 0.11y in pixel coordinates. After subtraction the center should read 51,000 arbitrary units.

## Change voltages and dimensions

**Door V** and **Mirror V** are independent. **Study... > Use Nico** applies the published Mark II lengths. **Electrodes** shows where every electrode ends up. Electrode 1 is upstream, at the largest z.

## Repeat a run

**Fixed seed** repeats the same decays. **Random** draws a new seed for each sample or scan and records it. To replay one calculation, enter its **Seed** from the log and restore the same settings. To replay a whole scan, use **BatchSeed** with the original range.

## Read the log

**Run history** shows the main results. **Full run log** opens all 220 columns.

| Column | Meaning |
| --- | --- |
| ImageID, Image | Exposure ID and source. A line beam has no image. |
| Angle_mrad, Angle_rad | Half-angle applied in the run. Zero for a line or parallel beam. |
| DoorLow_mm to MirrorHigh_mm | Outer edges of the two biased groups. |
| CentralLow_mm, CentralHigh_mm | First to last grounded metal surface, including the spacers between them. |
| WellLow_mm, WellHigh_mm | Inner faces of the mirror and door. |
| AxisCenter_V, Minimum_V | Potential at the middle of the well and the smallest value on the grid. |
| Vertices, Trapped, Untrapped, Unresolved | The last three add up to Vertices. |
| E1_mm to E16_mm, Gap1_mm to Gap16_mm | Lengths and spacers used, starting upstream. |

## Save

**Study... > Export history...** writes a table for a spreadsheet. **Save result** keeps the latest calculation with its waves. For a figure, click **Open graph**, bring the new window to the front and choose **Proton Trap > Export front graph** for PDF, SVG or PNG. Export the history before you close the experiment.
