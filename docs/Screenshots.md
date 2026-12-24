# Screenshots

[Project overview](../README.md) | [Using the panel](Panel.md) | [Methods](../METHODS.md)

I took these screenshots in Igor Pro on a Mac. They show the Mark II trap with five grounded electrodes, 800 V on both ends, a half-angle of 2.1 mrad and seed 711. The field and beam are synthetic.

## Build the trap

**Load inputs** reads the field and the beam, then builds the model. The mirror occupies 129.834 to 191.630 mm and the door 302.559 to 364.289 mm. The solid and dotted curves show the potential on the axis and 4 mm away from it.

[![Panel with the axial potential after the model is built](screenshots/panel-model-ready.png)](screenshots/panel-model-ready.png)

**Settings** holds the dimensions, the beam image controls and the integration step.

[![Model settings window](screenshots/model-settings.png)](screenshots/model-settings.png)

## The magnet

The field sits near 4.57 T across the trap and falls toward both ends of the map. Field lines spread where the field weakens. A line that starts 4 mm from the axis at z = 0 is pulled in to about 3.4 mm on the plateau.

| Field strength | Field lines |
| --- | --- |
| [![Field magnitude along the axis](screenshots/field-magnitude.png)](screenshots/field-magnitude.png) | [![Nine field lines](screenshots/field-lines.png)](screenshots/field-lines.png) |

## The beam

The image sits on a sloping background. I fit a plane to the border, subtract it, and average what is left in rings around the center.

| Fitted background | Beam after subtraction |
| --- | --- |
| [![Sloping background plane fitted to the beam image](screenshots/beam-background.png)](screenshots/beam-background.png) | [![Two-dimensional beam image after background subtraction](screenshots/corrected-beam.png)](screenshots/corrected-beam.png) |

[![Mean intensity against radius](screenshots/radial-profile.png)](screenshots/radial-profile.png)

## Starting points

The recoil spectrum ends near 751 eV, below the 800 V barriers. A proton born in the middle of the well cannot climb out.

[![Recoil energy spectrum](screenshots/recoil-spectrum.png)](screenshots/recoil-spectrum.png)

Neutrons travel from high z to low z. The beam widens on the way, which is why the cloud reaches about 4 mm on the left of the next plot and only 3.3 mm on the right.

[![Birth radius against axial position for all decays](screenshots/births-all.png)](screenshots/births-all.png)

| Birth radius | Seen along the beam |
| --- | --- |
| [![Histogram of birth radius](screenshots/birth-radius.png)](screenshots/birth-radius.png) | [![Birth positions in the transverse plane](screenshots/birth-plane.png)](screenshots/birth-plane.png) |

[![Birth positions in three dimensions](screenshots/births-3d.png)](screenshots/births-3d.png)

## Trapped and escaped protons

| Trapped | Escaped |
| --- | --- |
| [![Births of trapped protons](screenshots/births-trapped.png)](screenshots/births-trapped.png) | [![Births of escaped protons](screenshots/births-escaped.png)](screenshots/births-escaped.png) |

The horizontal scales differ. The trapped plot covers only the well and its edges. Between roughly 165 and 195 mm, and again between 295 and 330 mm, some protons are kept and others are lost.

## One escaped proton

Event 1 is born near z = 150 mm, on top of the mirror hill. It has about 300 eV of kinetic energy, half of it along the axis, and nearly 800 eV of electric potential energy. It rolls down into the well, crosses it with more than 900 eV along the axis, climbs the door with about 145 eV to spare and leaves upstream. The trip takes 0.86 microseconds.

| Position | Energy |
| --- | --- |
| [![Guiding center position against time](screenshots/guiding-center-path.png)](screenshots/guiding-center-path.png) | [![Total, parallel, transverse and electric energy against time](screenshots/energy-balance.png)](screenshots/energy-balance.png) |

The total stays constant. The electric energy turns into parallel energy on the way down and back again on the way up.

## Length and position scans

The length scan moves the mirror. The position scan moves the whole well. The dotted line in each is an unweighted straight line drawn to guide the eye.

[![Length scan from three to ten grounded electrodes](screenshots/length-scan.png)](screenshots/length-scan.png)

[![Position scan with five grounded electrodes](screenshots/position-scan.png)](screenshots/position-scan.png)

## Run log

The log lists the electrodes used as door, ground and mirror in each run. Row 0 is the 10,000-proton sample. Rows 1 to 16 are the length scan, with an ideal reference after each length. Rows 17 to 22 are the position scan.

[![Run log with one row per calculation](screenshots/run-log.png)](screenshots/run-log.png)
