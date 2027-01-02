# TOBO FX RACK

![TOBO FX RACK](docs/screenshot.png)

[日本語](README_ja.md) | [Manual](docs/manual.md)

TOBO FX RACK is a REAPER script by Tobokegao. It shows the FX of the selected track side by side in a docker, each as a panel you can work on without opening the plug-in's window.

- Any plug-in gets a panel with its knobs and switches. About 120 plug-ins get a panel made for them, with their curves, meters and buttons.
- 8 or 16 macros and 4 modulators per track: LFO, envelope follower, steps, ADSR, random, MIDI, drawn shapes and math. Drag from a macro or modulator onto a knob to link them.
- A step sequencer and a tracker that play notes. The tracker can also move knobs.
- FX in parallel are stacked in the rack, and can be crossfaded.
- Rack presets keep a track's FX together with its macros and modulators.

Links use REAPER's own parameter modulation, so a project keeps working while the rack is closed.

## Demo

[Demo video on YouTube](https://youtu.be/IVIohe_oS_0) (1 min 41 s)

## Requirements

- REAPER 7 or later. Tested with REAPER 7.86 on Windows 11 (other systems have not been tested).
- [ReaImGui](https://forum.cockos.com/showthread.php?t=250419) 0.10 or later (install it with [ReaPack](https://reapack.com/)).
- Optional: js_ReaScriptAPI (also in ReaPack). With it, the names on folded panels are written sideways instead of letter by letter, and the ReaFir panel can learn noise in Subtract mode.

The plug-ins themselves are not included. A panel appears when you add a plug-in you already have.

## Installation

### With ReaPack

1. In REAPER, choose Extensions > ReaPack > Import repositories..., paste this URL and click OK:
   `https://github.com/tobokegao/ToboFXRack/raw/main/index.xml`
2. Choose Extensions > ReaPack > Browse packages..., type `Tobo FX Rack` in the Filter box, right-click the package and choose Install. If you do not have ReaImGui yet, do the same for `ReaImGui`. Then click Apply.
3. Restart REAPER if you have just installed or updated ReaImGui.

### Manual installation

1. Download the ZIP file from [Releases](https://github.com/tobokegao/ToboFXRack/releases/latest).
2. In REAPER, choose Options > Show REAPER resource path in explorer/finder...
3. Copy the `Tobo FX Rack` folder from the ZIP file into the `Scripts` folder. Keep all its files together.
4. Choose Actions > Show action list..., click New action > Load ReaScript..., and load `Tobo_FX_Rack.lua`.

The rack copies its own small JSFX into `Effects/fx_rack_dock` when it first needs each one.

## Quick start

The [manual](docs/manual.md) explains everything with pictures and lists all custom panels.

1. Choose Actions > Show action list..., search for `Tobo_FX_Rack.lua` and run it. Then select a track that has FX.
2. Drag a knob up or down to change it. Hold Shift for fine steps, and double-click to reset it.
3. Drag the `+` of a macro onto a knob, then turn the macro. Right-click the knob to set the range or remove the link.
4. In the MOD panel, choose a modulator type (for example, LFO) and drag its `+` onto a knob in the same way.
5. Right-click an empty part of the rack for the menu: zoom, colours (light, dark or from your REAPER theme), folding, level meters, the step sequencer, the tracker, the note gate, the Dynameter, rack presets and docking.

A panel made for a plug-in has a Knobs button in its header. Click it to switch to the plain knobs, and click Graph to switch back. Double-click a header to fold the panel.

## Plug-ins with their own panel

The manual has [a picture of each panel](docs/manual.md#custom-panels).

- **Equalizers and filters:** ReaEQ, Pro-Q 3, Pro-Q 4, Neutron Equalizer, ReEQ, kHs 3-Band EQ, kHs Filter, kHs Ladder Filter, soothe2, soothe3, spiff, Fixate Midrange, TDR Infrasonic, Lindell PEX-500, Disperser, ReaFir
- **Dynamics:** ReaComp, ReaLimit, Pro-C 2, Pro-C 3, Pro-L 2, SSL Native Bus Compressor 2, SSL LMC+, TDR Limiter 6, Orange Clip, Vulf Compressor, LA-210, 1175 Compressor, Lindell 7X-500, UADx 1176, OTT, DynOne3, Gateway, Neutron 5 Gate, DS-10 Drum Shaper, and the Kilohearts Compressor, Limiter, Clipper, Dynamics, Compactor, Gate and Transient Shaper
- **Channel strips and amps:** SSL Native Drumstrip, SSL Native Vocalstrip 2, bx_console SSL 4000 G, bx_console Focusrite SC, Lindell 80 Channel, AmpliTube 5, MODO BASS 2, five MixWave pedals
- **Color:** Tape Machine, RC-20 Retro Color, PORTA ONE, Little Radiator, Goodhertz Lossy, chipcrusher, NF Obliterate, Airwindows Consolidated
- **Reverb, delay and modulation:** ReaVerbate, ReaDelay, Cinematic Rooms, Illusion, Little Plate, Mic Room, Megaverb, Valhalla Supermassive, Valhalla FreqEcho, Valhalla Space Modulator, EchoBoy, Little PrimalTap, Space Delay, Triad Chorus, AC Trem, TIME-1
- **Stereo and routing:** Ozone 11 Imager, Tobo Imager, Goodhertz Midside Matrix and Panpot, kHs Stereo, kHs Haas, Triple Fader, Channel Mapper-Downmixer, Channel Router, Mid/Side Encoder, Snap Heap
- **Repair and meters:** 13 modules of RX 11, Acoustic Feedback, Goodhertz Loudness, Good Dither, MI7Dynameter, Tobo Dynameter
- **Pitch, MIDI and instruments:** ReaTune, Graillon 3, Inner Pitch, Melodyne, ReaSamplOmatic5000, ReaSynth, ReaDrum Machine, Serum 2, XO, MIDI Performer, MIDI Arpeggiator, Poly Splitter, Tobo Note Gate, and six NULL JSFX

Panels were made for the versions installed on the author's computer. If an update of a plug-in changes its parameters, its panel can show wrong names or values. The Knobs view still works in that case.

## Troubleshooting

- **"Tobo FX Rack needs ReaImGui 0.10 or later":** install or update ReaImGui with ReaPack, then restart REAPER.
- **A panel looks wrong, or a knob does nothing:** press Knobs in its header, and please report the plug-in's name and version.
- **Using an APC40 mkII:** the rack can use its DEVICE section (Ableton Live mode). This is off by default; turn it on in the right-click menu.

Please send questions and bug reports through [Issues](https://github.com/tobokegao/ToboFXRack/issues), not to the authors of the plug-ins.

## Credits

- See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the work of others that is included.
- The macros, modulators and rack are inspired by Ableton Live and Bitwig Studio. Some of the modulator features are inspired by TK Bit Devices by TouristKiller. No code or graphics from any of them are included.
- Made with help from Claude (Anthropic)

## Trademarks

All product names are the property of their respective owners, and are used only for identification and compatibility. TOBO FX RACK is an independent project and is not affiliated with or endorsed by them.

## License

[GNU Affero General Public License v3.0](LICENSE)
