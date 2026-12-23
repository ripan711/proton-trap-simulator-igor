# Proton trap nonlinearity in Igor Pro

Ripan Biswas | Igor Pro 9 | Version 1.3.2

How does trap nonlinearity affect the measured free neutron lifetime in the BL2 experiment?

I studied this question as part of my PhD research at Tulane University, working on the BL2 neutron lifetime experiment at the National Institute of Standards and Technology (NIST). This is the Igor Pro edition of my [Python proton trap simulator](https://github.com/ripan711/proton-trap-simulator). It grew out of the trap procedure I wrote in Igor in September 2023.

A free neutron lives for about 880 seconds on average before it decays into a proton, an electron and an electron antineutrino. BL2 sends a cold neutron beam through a segmented quasi-Penning trap and counts the decay protons that stay inside. If every added electrode lengthened the trap by the same effective amount, the ratio of proton to neutron counts would rise along a straight line. The real trap bends that line slightly. The magnetic field weakens near the ends, the beam spreads as it travels, and no two electrodes are cut to exactly the same length. That departure is the **trap nonlinearity**.

This package follows simulated protons through the Mark II and Mark III traps, one decay at a time, and compares each trap length with an ideal trap. Everything runs from a single Igor panel.

![The Igor panel after a length scan of the Mark II trap from three to ten grounded electrodes](docs/screenshots/length-scan.png)

[Screenshot tour](docs/Screenshots.md) · [Using the panel](docs/Panel.md) · [Equations and assumptions](METHODS.md) · [Numerical checks](docs/Checks.md)

The magnetic field and beam image in this repository are **synthetic**. The Mark II electrode dimensions are the published ones from Nico et al. (2005). The numbers below show how the simulation behaves. They are not experimental lifetime results.

## Ten thousand decays

I grounded five electrodes, put 800 V on the three electrodes at each end, and released 10,000 protons along 400 mm of beam.

| Decay vertices | Trapped | Escaped upstream | Escaped downstream | Unresolved | Trapped fraction |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 10,000 | 3,294 | 2,139 | 4,567 | 0 | 0.3294 ± 0.0047 |

Where a proton is born decides most of its fate. These are the protons that escaped:

![Birth positions of escaped protons, with an empty band between about 190 and 300 mm](docs/screenshots/births-escaped.png)

The empty band is the trap. These are the ones that stayed:

![Birth positions of trapped protons, thinning out below 185 mm and above 315 mm](docs/screenshots/births-trapped.png)

The two pictures overlap at the edges. A proton born on the slope of the mirror or the door already carries some electric potential energy, so its recoil energy and direction decide whether it gets out. The end regions are where the straight line starts to bend, and most of this code exists to treat them carefully.

![Electrostatic potential of the Mark II trap drawn in three dimensions](docs/screenshots/potential-3d.png)

## Run it yourself

You need Igor Pro 9.

1. Download the repository and keep `BL2Trap.ipf` next to the `Inputs` folder.
2. Start a new experiment. Open `BL2Trap.ipf` as a procedure file and compile it.
3. Choose **Proton Trap > Run numerical checks**. The history should end with `86 of 86 checks passed`.
4. Choose **Proton Trap > Open trap panel** and click **Load inputs**. Mark II, Case 5 and five grounded electrodes are selected for you.
5. Set **Target** to 10000, keep **Fixed seed** at 711 and click **Run sample**.
6. Click **Length** to scan from three to ten grounded electrodes.

The [panel guide](docs/Panel.md) picks up from there.

## Two ways to move the trap

**Length** holds the door still and moves the mirror farther downstream with each added electrode. Every length is also run with an ideal trap, which has nominal dimensions, a line beam and a uniform field. The correction factor is the ideal trapped fraction divided by the simulated one.

**Position** keeps the well the same length and slides all of it through the magnet. If the trapped fraction changes, the location in the field and beam is responsible.

![Trapped fraction as the same well is moved through six positions](docs/screenshots/position-scan.png)

At 10,000 decays per point the error bars are about as large as the movement between points. This is a quick look. A correction worth quoting needs far more events.

## Igor and Python side by side

Both editions read the same synthetic field and beam image. Their random number generators differ, so individual protons will not match, but the trapped fractions should agree within their uncertainties.

| Five grounded electrodes, 10,000 decays | Trapped fraction |
| --- | ---: |
| Igor Pro, this repository | 0.3294 ± 0.0047 |
| [Python](https://github.com/ripan711/proton-trap-simulator#one-run-from-start-to-finish) | 0.3343 ± 0.0047 |

The difference is 0.0049 with a combined standard error of 0.0066. One setting was not identical. The Igor run stops the source at a radius of 3.31 mm, which leaves out 4.8% of the radial probability, while the Python example uses the full profile. Set **Edge (0 = full)** to zero in **Settings** to remove that limit.

Use Igor when you want different voltages on the door and mirror, or when the rest of your analysis already lives there. Use Python for the browser dashboard and batch jobs.

## What is in the repository

| File | Purpose |
| --- | --- |
| [BL2Trap.ipf](BL2Trap.ipf) | The whole program in one procedure file |
| [Inputs](Inputs) | Nine synthetic field planes and one synthetic beam image |
| [Nico2005.tsv](Nico2005.tsv) | Published Mark II electrode and spacer lengths |
| [METHODS.md](METHODS.md) | Geometry, potential, beam, transport and uncertainties |
| [docs](docs) | Screenshots, panel guide and numerical checks |
| [SHA256SUMS.txt](SHA256SUMS.txt) | Checksums for the procedure and its inputs |

The experimental beam images, original field maps and historical run tables are not included. Please keep saved results from real inputs outside this folder.

## Related work

[Proton trap simulator in Python](https://github.com/ripan711/proton-trap-simulator) has the same physics with a Streamlit dashboard.

[BL2 neutron lifetime analysis](https://github.com/ripan711/bl2-neutron-lifetime-analysis) turns digitizer records into proton counts and fits the lifetime.

## References

R. Biswas, *Precise Measurement of the Free Neutron Lifetime Using an Improved In-beam Technique*, Tulane University, 2024. Chapter 5 describes the simulation.

J. S. Nico et al., *Measurement of the neutron lifetime by counting trapped protons in a cold neutron beam*, [Physical Review C 71, 055502](https://doi.org/10.1103/PhysRevC.71.055502) (2005), Table I.
