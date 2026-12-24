# Proton trap nonlinearity in Igor Pro
Ripan Biswas | Igor Pro 9 | Version 1.3.2

How does trap nonlinearity affect the measured free neutron lifetime in the BL2 experiment?

I studied this question as part of my PhD research at Tulane University, working on the BL2 neutron lifetime experiment at the National Institute of Standards and Technology (NIST).

A free neutron is unstable and decays into a proton, an electron, and an electron antineutrino with a mean lifetime of about 880 seconds. The BL2 experiment measures this lifetime by passing a cold neutron beam through a segmented quasi-Penning trap, counting the trapped decay protons, and determining the number of neutrons within a well-defined decay volume. Ideally, the ratio of proton to neutron count rates should increase linearly with trap length. However, small magnetic field variations near the ends of the trap, finite neutron beam divergence, and slight variations in electrode and spacer dimensions cause departures from this linear relationship, known as **trap nonlinearity**.

I developed this Igor Pro package to calculate those departures and the neutron lifetime corrections that follow from them, for both the Mark II and Mark III traps. It is based on the trap procedure I wrote in Igor in September 2023. A single panel controls the trap geometry, the end voltages, the beam and the magnetic field, runs the Monte Carlo simulation and draws the results. There is also a [Python edition](https://github.com/ripan711/proton-trap-simulator-python) with a Streamlit dashboard.

[Screenshots](docs/Screenshots.md) · [Using the panel](docs/Panel.md) · [Equations and assumptions](METHODS.md) · [Numerical checks](docs/Checks.md)

<p align="center"><a href="docs/screenshots/potential-3d.png"><img src="docs/screenshots/potential-3d.png" width="760" alt="Electrostatic potential of the Mark II trap in three dimensions"></a></p>

The electric potential inside the Mark II trap. The protons are held in the valley between the two hills.

## At a glance

| Part | What is in it |
| --- | --- |
| Physics | Bertram solution for the electric potential, a mapped magnetic field, the neutron decay recoil spectrum and guiding-center motion with fourth-order Runge-Kutta steps |
| Traps | Mark II with 16 electrodes and Mark III with 12, with nominal or individual electrode lengths |
| Study cases | Eleven combinations of field, beam profile, divergence and electrode lengths, so their effects can be compared |
| End voltages | Set separately for the door and the mirror |
| Graphs | 31 graph views and five 3D scenes, all drawn in Igor |
| Records | Seed, geometry and settings saved in a run log for every calculation |
| Tests | 86 numerical checks that run from the Igor menu |
| Code | More than 4,200 lines in one procedure file |

## One run from start to finish

I used the Mark II dimensions from [Nico et al.](Nico2005.tsv) with five grounded electrodes and 800 V on both ends. Case 5 samples a divergent beam and follows the calculated magnetic field. The public example uses **synthetic field maps and a synthetic beam image**. The count below illustrates the simulation and carries no experimental lifetime result.

<p align="center"><a href="docs/screenshots/model-settings.png"><img src="docs/screenshots/model-settings.png" width="640" alt="Model settings window with the electrode, beam and integration controls"></a></p>

These are the settings I used. The top group sets the electrode lengths and the bore radius, the middle one controls how the beam image is cleaned and sampled, and the bottom one sets the beam divergence and the integration. The trap, the voltages and the number of protons are on the main panel.

| Decay vertices | Trapped | Escaped upstream | Escaped downstream | Unresolved | Trapped fraction |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 10,000 | 3,294 | 2,139 | 4,567 | 0 | 0.3294 ± 0.0047 |

All the graphs on this page were made in Igor.

| Where 10,000 protons were born | The same protons seen along the beam |
| --- | --- |
| [![Birth positions of 10,000 protons in three dimensions](docs/screenshots/births-3d.png)](docs/screenshots/births-3d.png) | [![Birth positions across the beam](docs/screenshots/birth-plane.png)](docs/screenshots/birth-plane.png) |

On the left, each point is the place where one proton was born, with the transverse scale enlarged. On the right, the darker pixels hold more protons.

## How the simulation works

### Build the trap

Three electrodes at each end sit at 800 V and the five between them are grounded. This makes a flat valley with a hill on either side. The upstream hill is the door and the downstream one is the mirror. A proton from neutron decay has at most 751 eV, so one born on the valley floor cannot climb out.

[![Igor panel with the axial potential and the positions of the mirror and the door](docs/screenshots/panel-model-ready.png)](docs/screenshots/panel-model-ready.png)

The panel gives the exact positions of the two ends. The solid curve is the potential on the axis and the dotted one is 4 mm away from it.

The magnetic field keeps the protons close to the axis. It stays near 4.57 T through the trap and falls toward both ends of the map. The field lines on the right spread apart where the field is weaker.

| Field along the axis | Field lines |
| --- | --- |
| [![Magnetic field magnitude along the axis](docs/screenshots/field-magnitude.png)](docs/screenshots/field-magnitude.png) | [![Nine magnetic field lines through the trap](docs/screenshots/field-lines.png)](docs/screenshots/field-lines.png) |

### Find where the protons start

A proton starts where a neutron decays, so the beam image sets the starting points. The image has a sloping background. I fit a plane to the border of the image and subtract it.

| Fitted background | Beam after subtraction |
| --- | --- |
| [![Background plane fitted to the beam image](docs/screenshots/beam-background.png)](docs/screenshots/beam-background.png) | [![Beam image after background subtraction](docs/screenshots/corrected-beam.png)](docs/screenshots/corrected-beam.png) |

The corrected image is averaged in rings to get the radial profile. The program draws the starting radius from this profile and widens it with distance to include the beam divergence. The energy comes from the decay spectrum, which ends at 751 eV.

| Radial profile | Proton recoil energy |
| --- | --- |
| [![Mean beam intensity against radius](docs/screenshots/radial-profile.png)](docs/screenshots/radial-profile.png) | [![Recoil energy spectrum for neutron decay](docs/screenshots/recoil-spectrum.png)](docs/screenshots/recoil-spectrum.png) |

### Follow them through the trap

The next two plots show where the escaped and trapped protons were born.

![Birth positions of the escaped protons](docs/screenshots/births-escaped.png)

Nearly all the protons born between 190 and 300 mm stayed in the trap, so this part of the first plot is empty.

![Birth positions of the trapped protons](docs/screenshots/births-trapped.png)

The second plot covers a shorter range of z. Some trapped protons were born on the inner slopes of the two hills, in the same places as some of the escaped ones. A proton born there already has electric potential energy, and whether it stays depends on its recoil energy and direction. These end regions are where the effective length of the trap is decided.

The program can also follow one proton at a time. Event 1 was born on top of the mirror hill. It crossed the trap, went over the door with about 145 eV of parallel energy left and escaped upstream after 0.86 microseconds.

![Energy of event 1 against time](docs/screenshots/energy-balance.png)

The electric energy turns into parallel energy as the proton comes down the first hill and turns back as it goes up the second. The total stays constant, which is a useful check on the integration.

### Measure the nonlinearity

[![Igor panel with a length scan of the Mark II trap from three to ten grounded electrodes](docs/screenshots/length-scan.png)](docs/screenshots/length-scan.png)

The length scan is the main use of the program. It covers eight trap lengths, from three to ten grounded electrodes. The door stays fixed and the mirror moves to smaller z as the trap gets longer. The trapped fraction rises from about 0.23 to 0.61 and the points sit close to a straight line. The small distances from the line contain the nonlinearity along with the statistical error.

Each length is run again with an ideal trap, which has nominal dimensions, a line beam and a uniform field. The correction factor is the ideal trapped fraction divided by the simulated one. The factors can then be applied to measured count ratios to find the change in lifetime.

The position scan keeps five electrodes grounded and moves the whole well along the magnet. This shows how much the result depends on where the trap sits in the field and the beam.

![Trapped fraction for six positions of the same well](docs/screenshots/position-scan.png)

With 10,000 decays per point, the error bars are about as large as the changes between neighboring points. This quick scan shows the method. A correction to a measured lifetime needs many more protons.

## Run it in Igor

You need Igor Pro 9.

1. Download the repository and keep `BL2Trap.ipf` next to the `Inputs` folder.
2. Start a new experiment. Open `BL2Trap.ipf` as a procedure file and compile it.
3. Choose **Proton Trap > Run numerical checks**. The history should end with `86 of 86 checks passed`.
4. Choose **Proton Trap > Open trap panel** and click **Load inputs**. Mark II, Case 5 and five grounded electrodes are already selected.
5. Set **Target** to 10000, keep **Fixed seed** at 711 and click **Run sample**. Check the unresolved count before interpreting the result.
6. Click **Length** to scan from three to ten grounded electrodes, or **Position** to move the well.

The [panel guide](docs/Panel.md) explains the other controls, the study cases and the run log.

## Comparison with the Python edition

Both editions read the same synthetic field and beam image. They have different random generators, so compare the trapped fractions rather than individual protons.

| Five grounded electrodes, 10,000 decays | Trapped fraction |
| --- | ---: |
| Igor Pro | 0.3294 ± 0.0047 |
| [Python](https://github.com/ripan711/proton-trap-simulator-python#one-run-from-start-to-finish) | 0.3343 ± 0.0047 |

The difference is 0.0049 with a combined standard error of 0.0066. One setting was different. The Igor run limits the source to a radius of 3.31 mm, which leaves out 4.8% of the radial probability, and the Python run uses the full profile. Set **Edge (0 = full)** to zero in **Settings** to use the full profile in Igor.

Use the Igor edition for a study with different voltages on the door and the mirror. The Python edition has the browser dashboard and batch commands.

## Files

| File | Purpose |
| --- | --- |
| [BL2Trap.ipf](BL2Trap.ipf) | The complete Igor procedure |
| [Inputs](Inputs) | Nine synthetic field planes and one synthetic beam image |
| [Nico2005.tsv](Nico2005.tsv) | Published Mark II electrode and spacer lengths |
| [METHODS.md](METHODS.md) | Geometry, potential, beam, transport and uncertainties |
| [docs](docs) | Screenshots, panel guide and numerical checks |
| [SHA256SUMS.txt](SHA256SUMS.txt) | Checksums for the procedure and its inputs |

The experimental beam images, field maps and run tables are not included. Keep saved results from real inputs outside this folder.

## Related work

[BL2 neutron lifetime analysis](https://github.com/ripan711/bl2-neutron-lifetime-analysis) is my Igor package for the digitizer data. It counts the protons and fits the lifetime.

## References

R. Biswas, *Precise Measurement of the Free Neutron Lifetime Using an Improved In-beam Technique*, Tulane University, 2024. See Chapter 5 for the simulation.

J. S. Nico et al., *Measurement of the neutron lifetime by counting trapped protons in a cold neutron beam*, [Physical Review C 71, 055502](https://doi.org/10.1103/PhysRevC.71.055502) (2005), Table I.
