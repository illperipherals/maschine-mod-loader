# Kosheqi's instrument panels as a mod

[Kosheqi's panels](https://kosheqi.github.io/maschine-plus-mods/panels.html) for Monark, Prism, Massive, FM8, Carbon 2,
Lazerbass, Retro Machines, Feel It, Newscool, Space Drone, and any other Massive layout or Kontakt instrument.

They are made as an extended copy of CreativeCave's PANEL page 0.1.5 and replace it, which takes away panels that
CreativeCave or others have added since. `build.py` turns a checkout of
[maschine-plus-mods](https://github.com/Kosheqi/maschine-plus-mods) into a mod that stands beside them:

    python3 build.py <maschine-plus-mods> <new folder>/kosheqi-panels
    python3 ../../modtool.py install <Custom/version> <new folder>/kosheqi-panels

It gives the page, its styles and its pictures names of their own, and keeps only the panels that Kosheqi added. The page
and the pictures are under the MIT licence, which the script puts in the mod folder. They are not in this repository.

Install it after the other panels: it recognises Reaktor and Kontakt instruments by their parameters, so it should be
asked last.
