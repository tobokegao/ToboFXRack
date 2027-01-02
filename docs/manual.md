# TOBO FX RACK manual

[日本語](manual_ja.md) | [Back to the README](../README.md)

See the [README](../README.md#installation) for installation. This manual covers each part of the rack and the plug-ins that have a panel of their own.

- [The rack at a glance](#the-rack-at-a-glance)
- [Knobs](#knobs)
- [Panel headers](#panel-headers)
- [Macros](#macros)
- [MOD](#mod)
- [Step sequencer](#step-sequencer)
- [Tracker](#tracker)
- [Parallel FX and crossfades](#parallel-fx-and-crossfades)
- [Containers](#containers)
- [Level meters and analyzers](#level-meters-and-analyzers)
- [Presets](#presets)
- [Links to other tracks](#links-to-other-tracks)
- [Other tools](#other-tools)
- [Custom panels](#custom-panels)
  - [Equalizers and filters](#equalizers-and-filters)
  - [Dynamics](#dynamics)
  - [Channel strips and amps](#channel-strips-and-amps)
  - [Color](#color)
  - [Reverb, delay and modulation](#reverb-delay-and-modulation)
  - [Stereo and routing](#stereo-and-routing)
  - [Repair and meters](#repair-and-meters)
  - [Pitch, MIDI and instruments](#pitch-midi-and-instruments)
- [Troubleshooting](#troubleshooting)

## The rack at a glance

The rack shows the FX of the selected track from left to right.

<img src="img/whole.png" width="880" alt="The whole rack">

1. **MACRO**: knobs that move several other knobs at once. You can use 8 or 16.
2. **MOD**: modulators such as LFOs that move knobs for you. There are four per track.
3. **FX panels**: one per FX. Plug-ins with a custom panel also show graphs and buttons.
4. **Level meters**: the level after each FX. Add them from the menu.
5. **OUT**: the level at the end of the track.

Right-click an empty part of the rack for its menu. The zoom can be 1x, 1.25x, 1.5x or 2x. Choose "Dark colours" there for greys that match REAPER 7's default theme, and "Light colours" to go back. "Colours of the REAPER theme" puts the rack on the background colour of the theme you use and picks light or dark panels to go with it. It follows when you change the theme. The rack remembers your choice.

<img src="img/dark.png" width="752" alt="The rack in the dark colours">

REAPER's Undo takes back each change you make in the rack. The space bar still starts and stops playback while you work in the rack.

## Knobs

<img src="img/plain.png" width="236" alt="A panel with plain knobs">

| Action | Result |
|---|---|
| Drag up or down | Change the value |
| Shift + drag | Change it in fine steps |
| Double-click | Reset to the default |
| Right-click a linked knob | Set its range and mode, or remove the link |
| Right-click a knob with no link | Link it to a macro or a modulator |
| Drag a knob's name onto another knob | Swap the two knobs |

The orange arc shows how a macro or modulator moves the knob. The bright part shows the current value and the pale part the whole range.

Plug-ins without a custom panel show eight knobs at a time. The arrows at the top right go to the next or previous eight.

## Panel headers

- **Power symbol**: turns the FX on or off.
- **Preset**: chooses a preset. It appears only when the FX has presets.
- **Button with three lines**: lists every setting that is a choice, such as modes and quality.
- **Knobs / Graph**: switches between the custom panel and plain knobs.
- **Double-click**: folds the panel into a narrow strip. Double-click again to open it.
- **Right-click**: opens the list of parameters.

<img src="img/fold.png" width="880" alt="A folded panel">

In the list of parameters you can search by name and choose which ones appear as knobs. Press Listen and play some sound to find parameters that move by themselves, such as meters. They get an orange dot.

Fold in the MACRO header folds the whole rack.

## Macros

Drag the `+` at the lower right of a macro onto the knob you want to move. One macro can move any number of knobs.

**To set the range**, right-click the linked knob.

- **On / Off**: stops the link for now and keeps its range.
- **at 0 % / at the top**: the value when the macro is at 0% and at 100%.
- **Mod**: moves up from the knob's own position.
- **Mod +-**: moves both ways around the knob's own position.
- **Remote**: only the macro moves it. The knob can no longer be turned by hand.
- **Add curve**: gives the link a curve of its own.
- **Unlink**: removes the link.

### Link curves

<img src="img/link_curve.png" width="315" alt="The curve of a link">

With curves, each link can follow its source in its own way. One macro can open a filter right away and bring in the reverb only in the second half.

Click an empty spot to add a point (up to 8) and right-click a point to remove it. Drag the small circle between two points to bend the line. The buttons below load ready-made shapes. A track can have up to 16 curves.

### The list of links

<img src="img/link_list.png" width="528" alt="The list of links">

**Links** in the MOD header lists every link on the track. You can switch links on and off, set their ranges, add curves and remove links (x) there.

Use **Learn** for a parameter that you can only reach in the plug-in's own window. Press Learn, press the `+` of a macro, then move the parameter in the plug-in.

<img src="img/macro_var.png" width="329" alt="The macros and the Var column">

- **16**: shows 16 macros.
- **Rand**: sets all macros to random values.
- **Var**: opens a column where you can store sets of macro values. `+ Save` stores the current values, and a click on a name brings them back. Right-click a name to overwrite, rename or delete it.

Right-click a macro to keep it out of Var or Rand. "Its link..." links the macro itself to a modulator or another macro.

Point at a macro or modulator to see what it moves. Those panels and knobs turn orange.

## MOD

The four tiles on the left are the four modulators. Select a tile and choose its type from the list on the right. Drag the `+` of the tile onto a knob to link it. The range works in the same way as with macros.

You can also right-click a knob and choose a type under "New modulator". The rack creates a new modulator in a free tile and links it to that knob.

The knobs of a modulator can be linked too, for example to make an LFO speed up. Links that would go round in a circle are refused. If you change a modulator's type, the links to its own knobs are removed.

The speed can be in Hz or in beats. Beat follows the tempo of the project.

Right-click a tile to send its movement as a MIDI CC.

There are two more buttons in the header.

- **Preset**: saves the settings of the selected modulator under a name, for use in any project. Links are not saved.
- **Note FX**: when it is on, the modulators hear the notes after note FX such as an arpeggiator. When it is off, they hear the notes as they come into the track.

### LFO

<img src="img/mod_lfo.png" width="290" alt="The MOD panel: lfo">

Repeats a wave. There are seven shapes. Depth sets the amount, Phase the starting point, and Smooth rounds off the wave.

<img src="img/mod_lfo_more.png" width="290" alt="The MOD panel: lfo more"> <img src="img/mod_lfo_2nd.png" width="290" alt="The MOD panel: lfo 2nd">

<img src="img/mod_lfo_time.png" width="290" alt="The MOD panel: lfo time">

- **More**: Shape bends the wave, Steps turns it into a stepped wave, Jitter adds randomness and Offset moves it up or down. Hold stops at the current value. R starts the wave again. A note, an onset in the sound (Ons) or a macro (Mac) can start it again too.
- **2nd**: adds, subtracts or multiplies a second wave, or combines the two in other ways.
- **Time**: Swing makes every second cycle start late. Delay is the wait before the movement starts, and Fade-in is how long it takes to reach full depth. Both count from the trigger chosen at "Start at", or from the start of playback when it is Off. For a delayed vibrato, set the link to Mod +-.

### Follow

<img src="img/mod_follow.png" width="290" alt="The MOD panel: follow">

Follows the level of a sound: this track (1/2), a sidechain (3/4) or another track (Track). With Track, the rack makes the send for you.

Duck inverts the movement, so a louder sound gives a lower value. You can use it to push a reverb down while the kick plays.

### Step

<img src="img/mod_step.png" width="290" alt="The MOD panel: step"> <img src="img/mod_step_more.png" width="290" alt="The MOD panel: step more">

Plays a row of bars. Drag across the bars to draw them. Steps sets the length from 1 to 64, and Randomize makes a random row. Swing makes every second step late.

More sets the direction (forward, back, ping-pong or random) and what sends it back to step 1.

### ADSR

<img src="img/mod_adsr.png" width="290" alt="The MOD panel: adsr">

Runs once each time it is triggered. Drag the points to change times and levels. The small point in the middle of each stage changes its curve.

The trigger can be a note, an onset in the sound, a beat or a macro.

### Random

<img src="img/mod_random.png" width="290" alt="The MOD panel: random">

Gives random values. S&H jumps from value to value and Wander moves smoothly. With Rep, the pattern is the same each time you play, and Seed chooses the pattern. With Free, it is different every time.

### MIDI

<img src="img/mod_midi.png" width="290" alt="The MOD panel: midi">

Follows MIDI: velocity (Vel), key, CC, pitch bend (PB) or aftertouch (AT). Rnd gives a random value for each note, and Inc goes up one step for each note. For CC, press Learn and move the controller.

### Shape

<img src="img/mod_shape.png" width="290" alt="The MOD panel: shape">

Draw your own shape. Click an empty place to add a point and right-click a point to remove it. A shape can have up to 16 points. Points snap to a 1/16 grid from left to right; hold Shift to move them freely.

Loop repeats the shape, 1-shot plays it once for each trigger, and Manual lets you move the position yourself. Shapes has ready-made ones such as a triangle and a stepped shape.

### Math

<img src="img/mod_math.png" width="290" alt="The MOD panel: math">

Makes a new movement out of two values. Choose macros or other modulators, then multiply, add, subtract, or take the smaller, the larger or the mean. For example, an LFO times a macro makes the macro the depth of the LFO.

## Step sequencer

Choose "Add step sequencer" from the menu. It goes in front of the instrument and plays notes from a grid of 16 steps by 8 rows.

<img src="img/seq.png" width="352" alt="The step sequencer">

- Click a cell to add a note, or drag to add several. Click it again to remove it.
- Drag a note name on the left up or down to change the note.
- VEL at the bottom sets the velocities of the selected row.
- **A to D**: four patterns.
- **st** is the number of steps, **Sw** the swing and **Gt** the note length. Drag them up or down.
- **PT**: follows the clips of Playtime. Only for use with Playtime.
- **To item**: writes the pattern as a MIDI item.

## Tracker

Choose "Add tracker" from the menu. It changes the notes you play, following the rows of a table. It works in the same way as the tables of TOBO SAMPLER.

<img src="img/tracker.png" width="658" alt="The tracker">

- The 32 numbers on the left are the tables. Each has 16 rows.
- **VOL** is the volume and **TSP** the pitch in semitones. Drag a number up or down to change it, or right-click to clear it.
- Click the letter under **CMD 1** or **CMD 2** for the list of commands.
- **ROWS**: how the rows advance. Step uses a set speed, Ticks uses finer steps, and Note moves one row for each note.
- **M1 / M2**: the values sent by command M. Drag the `+` onto a knob and the rows will move it.

| Command | Result | Command | Result |
|---|---|---|---|
| A | Go to another table | L | Slide from the last note |
| B | Sometimes hop to a row | M | Send a value to M1 or M2 |
| C | Play a chord one note at a time | O | Pan |
| D | Delay the note | P | Bend the pitch |
| E | Change the level over time | R | Play the note again |
| H | Hop to a row | V | Vibrato |
| K | Stop the note | Z | Change the last command at random |

Point at a cell to see what its command does.

## Parallel FX and crossfades

FX set to run in parallel in REAPER's FX chain share one place in the rack. Click the dots on the left or use the mouse wheel to switch between them.

<img src="img/crossfade.png" width="288" alt="The crossfade bar">

Right-click the gap on the left and turn on "Crossfade" to get a blue bar. Move the dot on the bar to go from one FX to the next. The bar can also be linked to a macro or modulator.

<img src="img/zones.png" width="447" alt="The crossfade zones">

Choose "Zones per branch" in the same menu to set where each FX plays and how much they overlap.

Turning the crossfade on puts each parallel FX in a container. Turning it off takes them out again.

## Containers

The panel of a container lists the FX inside it. Press the triangle next to the name to open them on the right. They work like any other FX in the rack.

<img src="img/container.png" width="880" alt="An open container">

## Level meters and analyzers

"Add level meters" in the menu shows the level after each FX. The custom compressor panels then also draw the input and output levels in their graph.

Some panels have a button such as Spectrum, Reduction, Scope or Meter. It puts small measuring JSFX around that FX. They do not change the sound. Press the button again to remove them.

The rack does not add measuring JSFX to parallel FX or inside containers, because they could change the sound there.

## Presets

"Save rack preset..." in the menu saves the track's FX together with its macros and modulators.

Use "Rack presets" to load one.

- **Insert as a new track**: adds it as a new track.
- **Load onto this track**: replaces the FX on this track.

A rack preset is a REAPER track template, so you can also load it from REAPER's Track Templates menu.

## Links to other tracks

A macro or modulator can move knobs on other tracks too. Press Learn, press the `+` you want to use, then move the parameter in the plug-in's window on the other track.

"Links from this track to other tracks" in the menu lists these links. You can remove them there.

If the movement is late, for example on a track armed for recording, choose "a send (exact when armed)" in the menu.

## Other tools

Two more tools can be added from the menu.

- **Add note gate**: lets notes through by chance or by their place in the beat.
- **Add Dynameter**: measures PSR (peak minus loudness), PLR and loudness.

## Custom panels

These plug-ins have a panel of their own. The plug-ins themselves are not included, except those marked "Comes with the rack".

The pictures show each plug-in just after it was added, or with sound playing. The header color depends on its place in the rack.

### Equalizers and filters

**ReaEQ**: Drag the points on the curve to change frequency and gain. The mouse wheel changes the bandwidth. The selected band is shown on the right.

<img src="img/p_c23.png" width="374" alt="ReaEQ">

**Pro-Q 4**: Work on the bands and the curve in the rack. Filter shapes can be chosen from a list.

<img src="img/p_c24.png" width="374" alt="Pro-Q 4">

**Pro-Q 3**: Works in the same way as Pro-Q 4.

<img src="img/p_c25.png" width="374" alt="Pro-Q 3">

**ReaFir**: Draw the line for the EQ, Gate, Compressor or Subtract mode. Spectrum shows the input and output behind it.

<img src="img/p_rfi.png" width="566" alt="ReaFir">

**soothe2**: Move the sensitivity curve. Reduction shows which frequencies are being cut.

<img src="img/p_c26.png" width="458" alt="soothe2">

**soothe3**: The sensitivity curve, the main knobs and the modes. Reduction shows which frequencies are being cut.

<img src="img/p_c27.png" width="458" alt="soothe3">

**TDR Infrasonic**: Shows the low-cut curve. Analyzer shows the low end of the sound.

<img src="img/p_is.png" width="412" alt="TDR Infrasonic">

**Lindell PEX-500**: Boost and attenuation for the lows and highs, grouped as on the plug-in.

<img src="img/p_pex.png" width="374" alt="Lindell PEX-500">

**Disperser**: Shows where the phase is shifted, with amount and pinch.

<img src="img/p_disp.png" width="346" alt="Disperser">

### Dynamics

**Pro-C 3**: The level history with the threshold as a dashed line and the gain reduction in orange.

<img src="img/p_c1.png" width="434" alt="Pro-C 3">

**Pro-C 2**: The same view as Pro-C 3.

<img src="img/p_c2.png" width="434" alt="Pro-C 2">

**ReaComp**: Level history, threshold and gain reduction, with the main knobs.

<img src="img/p_c17.png" width="434" alt="ReaComp">

**SSL Native Bus Compressor 2**: The gain reduction history with ratio, sidechain filter and the other controls.

<img src="img/p_c3.png" width="400" alt="SSL Native Bus Compressor 2">

**TDR Limiter 6**: The main controls of the compressor, clipper and limiter.

<img src="img/p_c4.png" width="400" alt="TDR Limiter 6">

**Pro-L 2**: The history of what the limiter takes off, with Style and True Peak.

<img src="img/p_c5.png" width="434" alt="Pro-L 2">

**Orange Clip**: The history of the clipping, with the multi-band switch.

<img src="img/p_c6.png" width="400" alt="Orange Clip">

**Vulf Compressor**: The compressor together with Wow and Lo-Fi.

<img src="img/p_c7.png" width="400" alt="Vulf Compressor">

**LA-210**: Compression, clipping and tape, and the order they run in.

<img src="img/p_c8.png" width="400" alt="LA-210">

**ReaLimit**: The threshold and ceiling lines in the plug-in's own colors.

<img src="img/p_c18.png" width="434" alt="ReaLimit">

**1175 Compressor**: Level history, with the ratio list.

<img src="img/p_c19.png" width="400" alt="1175 Compressor">

**Lindell 7X-500**: Input, output and mix, with the switches for attack, release and ratio.

<img src="img/p_x7.png" width="374" alt="Lindell 7X-500">

**UADx 1176**: Input and output meters can be added. All ratio buttons are in the list.

<img src="img/p_u76.png" width="384" alt="UADx 1176">

**SSL LMC+**: One knob for the amount, with input and output meters.

<img src="img/p_lmc.png" width="492" alt="SSL LMC+">

**OTT**: Shows where each of the three bands is lifted and pressed down. Meter adds the current level.

<img src="img/p_ott.png" width="548" alt="OTT">

**DynOne3**: The knobs of all five bands side by side.

<img src="img/p_d13.png" width="880" alt="DynOne3">

**Gateway**: The noise gate, EQ, amp model and IR on one panel.

<img src="img/p_gw.png" width="358" alt="Gateway">

**Neutron 5 Gate**: Set the open and close thresholds next to a view of the level.

<img src="img/p_ng5.png" width="634" alt="Neutron 5 Gate">

**DS-10 Drum Shaper**: Attack, sustain and the kick, snare and bus knobs, with meters.

<img src="img/p_ds10.png" width="254" alt="DS-10 Drum Shaper">

**kHs Compressor**: Level history and five knobs.

<img src="img/p_c9.png" width="434" alt="kHs Compressor">

**kHs Limiter**: The limiting history and four knobs.

<img src="img/p_c10.png" width="400" alt="kHs Limiter">

**kHs Clipper**: The clipping history and four knobs.

<img src="img/p_c11.png" width="400" alt="kHs Clipper">

**kHs Dynamics**: The low and high thresholds as dashed lines.

<img src="img/p_c12.png" width="400" alt="kHs Dynamics">

**kHs Compactor**: Threshold, range, stereo and the mode.

<img src="img/p_c13.png" width="400" alt="kHs Compactor">

**kHs Gate**: The gate's threshold as a dashed line, with Look-ahead and Flip.

<img src="img/p_c14.png" width="434" alt="kHs Gate">

**kHs Transient Shaper**: The history shows how attack, pump and sustain change the level.

<img src="img/p_c15.png" width="400" alt="kHs Transient Shaper">

### Channel strips and amps

**SSL Native Drumstrip**: Five sections, each with its power symbol and a triangle that folds it. The bottom row is the processing order.

<img src="img/p_ds.png" width="722" alt="SSL Native Drumstrip">

**SSL Native Vocalstrip 2**: De-esser, de-ploser, EQ and compander. Measure GR shows the reduction.

<img src="img/p_vs.png" width="874" alt="SSL Native Vocalstrip 2">

**bx_console SSL 4000 G**: Filters, compressor, expander, EQ and output on one panel.

<img src="img/p_g4.png" width="776" alt="bx_console SSL 4000 G">

**bx_console Focusrite SC**: Compressor, de-esser, gate, filters and EQ on one panel.

<img src="img/p_fsc.png" width="880" alt="bx_console Focusrite SC">

**Lindell 80 Channel**: Preamp, EQ, filters, compressor and gate on one panel.

<img src="img/p_l8.png" width="838" alt="Lindell 80 Channel">

**AmpliTube 5**: The names of the amp and cabinet in use, with the amp's main knobs.

<img src="img/p_at5.png" width="452" alt="AmpliTube 5">

**MODO BASS 2**: Reads the bass, playing style, pickups, strings and effects from the plug-in.

<img src="img/p_modo.png" width="452" alt="MODO BASS 2">

**MixWave Benson Germanium Boost**: The boost, the filters before and after it, and meters.

<img src="img/p_mwb.png" width="390" alt="MixWave Benson Germanium Boost">

**MixWave Benson Germanium Fuzz**: The fuzz, the filters before and after it, and meters.

<img src="img/p_mwf.png" width="390" alt="MixWave Benson Germanium Fuzz">

**MixWave 1981 DRV**: The distortion, the filters before and after it, and meters.

<img src="img/p_mwd.png" width="390" alt="MixWave 1981 DRV">

**MixWave EHX Big Muff**: The pedal's knobs and version, and the filters before and after it.

<img src="img/p_mwm.png" width="430" alt="MixWave EHX Big Muff">

**MixWave EHX Small Clone**: The chorus rate and depth, and the filters before and after it.

<img src="img/p_mwc.png" width="390" alt="MixWave EHX Small Clone">

### Color

**Tape Machine**: Record and playback calibration, tape type and speed.

<img src="img/p_tm.png" width="496" alt="Tape Machine">

**PORTA ONE**: Record and playback calibration, and the tape type.

<img src="img/p_po.png" width="456" alt="PORTA ONE">

**RC-20 Retro Color**: One knob for the whole effect, with the amounts of the modules in use.

<img src="img/p_rc20.png" width="388" alt="RC-20 Retro Color">

**Little Radiator**: Heat and mix, with the Noise and Bias switches.

<img src="img/p_lrad.png" width="180" alt="Little Radiator">

**Goodhertz Lossy**: The loss, the filter and the reverb, each in its own section.

<img src="img/p_lossy.png" width="484" alt="Goodhertz Lossy">

**chipcrusher**: DAC, compressor, gate, delay, noise and cabinet. Sections that are off are dimmed.

<img src="img/p_cc.png" width="820" alt="chipcrusher">

**NF Obliterate**: Distortion, two filters, morph, LFO and envelope in sections that fold.

<img src="img/p_nfo.png" width="880" alt="NF Obliterate">

**Airwindows Consolidated**: Choose from hundreds of effects by category. The knob names and the description follow the effect.

<img src="img/p_aw.png" width="296" alt="Airwindows Consolidated">

### Reverb, delay and modulation

**ReaVerbate**: Shows the room size, damping and the band that passes.

<img src="img/p_rvb.png" width="374" alt="ReaVerbate">

**ReaDelay**: Shows the echoes in time and level. Each tap can be selected.

<img src="img/p_rd.png" width="598" alt="ReaDelay">

**Cinematic Rooms**: Shows the filters of the reflections and the reverb as curves.

<img src="img/p_cr.png" width="374" alt="Cinematic Rooms">

**Illusion**: Shows the reverb dying away, by frequency.

<img src="img/p_il.png" width="374" alt="Illusion">

**Valhalla Supermassive**: In the plug-in's own colors, with large Delay and Warp knobs.

<img src="img/p_sm.png" width="340" alt="Valhalla Supermassive">

**Little Plate**: A large dial for the decay time.

<img src="img/p_lp.png" width="236" alt="Little Plate">

**Megaverb**: The reverb's shape, filter, lo-fi and gate, laid out as on the plug-in.

<img src="img/p_mv.png" width="358" alt="Megaverb">

**Mic Room**: Choose the microphone you used and the one it should sound like.

<img src="img/p_mr.png" width="330" alt="Mic Room">

**Valhalla FreqEcho**: Frequency shift on one large knob in the middle.

<img src="img/p_fe.png" width="360" alt="Valhalla FreqEcho">

**Valhalla Space Modulator**: Five colored knobs and a line about the selected mode.

<img src="img/p_vm.png" width="300" alt="Valhalla Space Modulator">

**EchoBoy**: Echo time, groove and the style of echo.

<img src="img/p_eb.png" width="414" alt="EchoBoy">

**Little PrimalTap**: In the plug-in's own colors: time, multiply and three faders.

<img src="img/p_pt.png" width="352" alt="Little PrimalTap">

**Space Delay**: The delay time and pan of the three heads, with the echo, reverb and tape controls.

<img src="img/p_sd.png" width="640" alt="Space Delay">

**Triad Chorus**: Three voices, each with its own switch, rate and phase.

<img src="img/p_tch.png" width="386" alt="Triad Chorus">

**AC Trem**: Shows the tremolo as a wave. The tremolo can come before or after the reverb.

<img src="img/p_act.png" width="480" alt="AC Trem">

**NULL Spectral Freeze**: Press Freeze to hold the sound of that moment.

<img src="img/p_nfz.png" width="220" alt="NULL Spectral Freeze">

**NULL Step FX**: Put effects on 16 steps. Generate makes a pattern for you.

<img src="img/p_nsf.png" width="584" alt="NULL Step FX">

**TIME-1**: Shows the curve that moves the playback position, with 16 patterns.

<img src="img/p_t1.png" width="610" alt="TIME-1">

**Time Adjustment Delay**: Shift the sound by milliseconds and samples, with the total shown.

<img src="img/p_tadj.png" width="280" alt="Time Adjustment Delay">

### Stereo and routing

**Tobo Imager**: Width in up to four bands. Scope shows the stereo image and the correlation.

<img src="img/p_ti.png" width="442" alt="Tobo Imager">

**Ozone 11 Imager**: The width of each band on a fader.

<img src="img/p_oz.png" width="508" alt="Ozone 11 Imager">

**kHs Stereo**: Mid, width and pan.

<img src="img/p_ks.png" width="196" alt="kHs Stereo">

**kHs Haas**: The delay and the side it is on.

<img src="img/p_kh.png" width="140" alt="kHs Haas">

**Midside Matrix**: Mid and side faders, with the input and output format.

<img src="img/p_mm.png" width="220" alt="Midside Matrix">

**Panpot**: Panning by level, delay, spectrum and phase.

<img src="img/p_pp.png" width="196" alt="Panpot">

**Triple Fader**: Three faders with their ranges, and their sum.

<img src="img/p_tfd.png" width="254" alt="Triple Fader">

**Channel Mapper-Downmixer**: Click the grid to change which input goes to which output.

<img src="img/p_cmap.png" width="338" alt="Channel Mapper-Downmixer">

**Channel Router**: Choose the input and output channels and the polarity.

<img src="img/p_prt.png" width="300" alt="Channel Router">

**Mid/Side Encoder**: Splits the sound into mid and side. The decoder can be added from here.

<img src="img/p_mse.png" width="176" alt="Mid/Side Encoder">

**Snap Heap**: Eight macros and the level and mix of seven lanes.

<img src="img/p_shp.png" width="546" alt="Snap Heap">

### Repair and meters

**RX 11 De-click**: Sensitivity and the algorithm.

<img src="img/p_dc.png" width="192" alt="RX 11 De-click">

**RX 11 Mouth De-click**: Sensitivity for mouth noises.

<img src="img/p_mdc.png" width="180" alt="RX 11 Mouth De-click">

**RX 11 De-clip**: The threshold and quality for repairing clipped sound.

<img src="img/p_dclp.png" width="314" alt="RX 11 De-clip">

**RX 11 De-crackle**: Strength and quality.

<img src="img/p_dcr.png" width="180" alt="RX 11 De-crackle">

**RX 11 De-hum**: Learn the hum, or remove it as it changes.

<img src="img/p_dhum.png" width="278" alt="RX 11 De-hum">

**RX 11 De-ess**: Threshold, frequency and the method.

<img src="img/p_des.png" width="250" alt="RX 11 De-ess">

**RX 11 De-plosive**: Reduces plosives.

<img src="img/p_dpl.png" width="152" alt="RX 11 De-plosive">

**RX 11 De-reverb**: How much reverb to take away, by band.

<img src="img/p_drv.png" width="338" alt="RX 11 De-reverb">

**RX 11 Breath Control**: The target level for breaths and the sensitivity.

<img src="img/p_brc.png" width="180" alt="RX 11 Breath Control">

**RX 11 Voice De-noise**: Move the threshold of each band with six points.

<img src="img/p_vdn.png" width="458" alt="RX 11 Voice De-noise">

**RX 11 Spectral De-noise**: Noise learning, threshold and reduction.

<img src="img/p_sdn.png" width="388" alt="RX 11 Spectral De-noise">

**RX 11 Guitar De-noise**: Reduces amp noise, squeaks and pick noise separately.

<img src="img/p_gdn.png" width="398" alt="RX 11 Guitar De-noise">

**RX 11 Dialogue Isolate**: The level of voice, reverb and noise.

<img src="img/p_dis.png" width="312" alt="RX 11 Dialogue Isolate">

**Acoustic Feedback**: The amount of feedback and the mix.

<img src="img/p_afb.png" width="176" alt="Acoustic Feedback">

**Goodhertz Loudness**: The target loudness. Meter shows the measured loudness over time.

<img src="img/p_gld.png" width="482" alt="Goodhertz Loudness">

**Good Dither**: Bit depth and dither. Meter shows the bits in use.

<img src="img/p_gdt.png" width="240" alt="Good Dither">

**MI7Dynameter**: PSR (peak minus loudness) over time.

<img src="img/p_dym.png" width="648" alt="MI7Dynameter">

**Tobo Dynameter**: Measures PSR, PLR and loudness together. Comes with the rack.

<img src="img/p_tdy.png" width="854" alt="Tobo Dynameter">

**NULL Null Test**: Listen to the difference between two sounds.

<img src="img/p_nnt.png" width="340" alt="NULL Null Test">

**NULL Test Signal**: Plays sine waves, sweeps, noise and other test signals.

<img src="img/p_nts.png" width="390" alt="NULL Test Signal">

### Pitch, MIDI and instruments

**ReaTune**: The amount of correction. Detect shows the current pitch.

<img src="img/p_rtn.png" width="250" alt="ReaTune">

**Graillon 3**: Pitch shift, correction and added voices, with the scale on a keyboard.

<img src="img/p_gr.png" width="880" alt="Graillon 3">

**Inner Pitch**: Pitch, formant, band levels and delay.

<img src="img/p_ip.png" width="618" alt="Inner Pitch">

**ReaSamplOmatic5000**: The sample's waveform, the part to play, the envelope and the key range.

<img src="img/p_rs.png" width="816" alt="ReaSamplOmatic5000">

**ReaSynth**: The shape of the envelope and the mix of waves.

<img src="img/p_rsy.png" width="456" alt="ReaSynth">

**Serum 2**: Eight macros and the main knobs of the oscillators, filter and envelope.

<img src="img/p_sr.png" width="780" alt="Serum 2">

**XO**: Mute, solo, level, pitch and decay of the eight sounds.

<img src="img/p_xo.png" width="792" alt="XO">

**MIDI Arpeggiator**: Shows the order of the notes.

<img src="img/p_arp.png" width="608" alt="MIDI Arpeggiator">

**MIDI Performer**: Four rows of routing, with the types of MIDI messages that pass.

<img src="img/p_mpf.png" width="434" alt="MIDI Performer">

**NULL Scale**: Moves notes to the chosen scale.

<img src="img/p_nsc.png" width="360" alt="NULL Scale">

**NULL Humanize**: Shifts timing and velocity a little.

<img src="img/p_nhu.png" width="380" alt="NULL Humanize">

**Tobo Note Gate**: Lets notes through by chance or by beat. Comes with the rack.

<img src="img/p_ng.png" width="478" alt="Tobo Note Gate">

## Troubleshooting

**The rack is empty**: select a track that has FX.

**A panel shows wrong names or values**: this can happen with another version of the plug-in. Press Knobs to use the plain knobs.

**A panel says "Offline"**: that FX is offline in REAPER. Set it online and its panel comes back.

**A value does not change while the FX is off**: some VST3 plug-ins ignore changes while they are off. Turn the FX on first.

**A knob keeps moving after the rack is closed**: links are made with REAPER's own features, so they keep working. Right-click the knob in the rack and choose Unlink to stop it.

Please report bugs in [Issues](https://github.com/tobokegao/ToboFXRack/issues).
