# From one decay to a correction factor

[Project overview](README.md) | [Numerical checks](docs/Checks.md) | [Python edition](https://github.com/ripan711/proton-trap-simulator-python/blob/HEAD/METHODS.md)

## Geometry

Electrode 1 is upstream and z increases upstream. The program starts from the downstream face of the last electrode, at 22 mm for Mark II and 25.4 mm for Mark III, and adds each length and spacer until it reaches electrode 1. A length scan fixes the door and moves the mirror toward smaller z.

![Igor panel with the axial potential and the positions of the mirror and door](docs/screenshots/panel-model-ready.png)

## Electric potential

Each biased group is a band on the wall of a cylinder with radius $R$. For a band from $a$ to $b$ at voltage $V$, the potential inside follows the Bertram solution:

$$
\phi(r,z)=\frac{2V}{\pi}\int_0^\infty
\frac{I_0(kr)}{I_0(kR)}
\frac{\cos\left[k\left(z-\frac{a+b}{2}\right)\right]\sin\left[\frac{k(b-a)}{2}\right]}{k}dk
$$

The mirror and door add linearly, so they can have different voltages. The integral runs to 32 mm⁻¹ in steps of 0.005 mm⁻¹. More than one bore radius away from both bands, the potential is tiny and the integral loses precision. There the program sums 16 decaying Bessel terms instead. It stops if any grid value is negative, nonfinite or above the applied voltage.

## Magnetic field

The nine files in `Inputs` hold the planes y = 0 to 8 mm, with 17 x positions and 400 z positions in each. Columns are x, y and z in metres, then Bx, By, Bz and the magnitude in tesla. Values at negative y come from reflection, with the sign of By reversed. Nothing is extrapolated. A proton whose path needs a point outside the map is reported as unresolved.

The field is a synthetic solenoid built from a smooth on-axis profile and its derivatives. It uses the same vectors as the public Python edition.

## Beam

After background subtraction the image is averaged in rings to give a radial profile. The program draws a radius $r_i$ from that profile at the source plane, z = 400 mm by default, and then widens it with distance:

$$
r_0=r_i\left[1+\frac{(z_s-z_0)\tan\theta}{r_1}\right]
$$

Here $z_0$ is the decay position, $r_1$ is the upstream beam radius and $\theta$ is the half-angle. You can enter the angle or calculate it from two beam radii and their separation. The default profile uses the ring mean as the radial weight. The other option multiplies it by the ring area. They describe different sources, so note which one you used.

## Proton motion

Recoil energies follow the Nachtmann spectrum up to 751 eV and directions are isotropic. The program moves from the birth point to the center of the gyration and follows that guiding center along the field with a fourth-order Runge-Kutta step. The default step is five cyclotron periods, about 0.07 microseconds in the plateau.

The magnetic moment and total energy stay fixed:

$$
\mu=\frac{m v_\perp^2}{2B},\qquad
K_\parallel=E-e\phi-\mu B
$$

When the parallel energy would become negative, the proton turns around. It counts as trapped once it has turned at both ends. It counts as escaped when it leaves past the mirror or the door. The simulation ends there and does not follow protons to the detector.

## Uncertainty

For $T$ trapped protons out of $N$ decays, the trapped fraction is $p=T/N$ with standard error $\sqrt{p(1-p)/N}$. The correction factor and its error are

$$
C=\frac{p_{ideal}}{p_{model}},\qquad
\sigma_C=C\sqrt{\frac{1-p_{ideal}}{T_{ideal}}+\frac{1-p_{model}}{T_{model}}}
$$

These errors cover counting statistics only. Uncertainties in the field, beam and electrode lengths need their own study. Before quoting a small effect, repeat the run with a finer mesh and a shorter step.

If measured ratios are fitted with these factors, the relative change in lifetime at fixed normalization is the original slope divided by the corrected slope, minus one.
