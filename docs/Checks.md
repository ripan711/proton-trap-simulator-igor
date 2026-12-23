# Numerical checks

[Project overview](../README.md) | [Methods](../METHODS.md)

Choose **Proton Trap > Run numerical checks** in a fresh experiment. The history prints one line per test and ends with

```
BL2 Trap 1.3.2    86 of 86 checks passed.
```

If a test fails, read the line above it. For a graph it names the wave the program expected and the ones Igor found.

| Area | Examples |
| --- | --- |
| Geometry | Electrode faces for both traps, a fixed door in a length scan, both ends moving in a position scan |
| Potential | Known values at the mirror edge and in the well, separate door and mirror voltages adding linearly |
| Motion | A 100 eV proton reflecting at both ends, escapes in each direction, the guiding center in all four quadrants |
| Beam | The known background slopes, a peak of 51,000 after subtraction, overlapping boxes counted once |
| Field | By changing sign under reflection, no extrapolation outside the map |
| Records | Repeatable samples, one log row per run, earlier rows left alone |
| Drawing | 31 graph views and five 3D scenes |

## The potential, checked twice

I compared the grid with a separate Python calculation for 28 combinations of length and dimensions at 800 V. All 554,934 values were positive. At selected points, halving the integration step and extending the limit to 35 mm⁻¹ changed the potential by less than 3 × 10⁻¹² V. The largest difference from the Python series at those points was below 7 × 10⁻¹² V.

This tests the electrostatics. For the proton motion, repeat a run with a finer mesh and a smaller **Periods** value.

## Check the files

`SHA256SUMS.txt` lists the procedure, the inputs and the dimension table. On a Mac, run this in the repository folder:

```bash
shasum -a 256 -c SHA256SUMS.txt
```

On Linux, use `sha256sum -c SHA256SUMS.txt`.

## Changed in 1.3.2

Version 1.3.1 could report a failed graph while the curve was plainly visible. The checker now asks Igor for ordinary traces, which fixes the 26 trace views. The physics and the inputs are unchanged.
