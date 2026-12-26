# Nightjar's panels as a mod

`mod.lua` is all that is needed on top of Nightjar's released page, stylesheet and pictures. They stay in
nightjar-network-audio, with their own licences, and `build.py` collects them:

    python3 build.py <nightjar-network-audio> <Built-in/version> build/nightjar-panel

If the panels were installed with `make_overlay.py` before, run `remove_overlay.py` on the Custom folder first. Otherwise both
versions run.
