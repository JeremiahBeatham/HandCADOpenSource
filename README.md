# HandCADOpenSource

Open-source compliance material for the HandCAD iPhone app.

HandCAD links Open CASCADE Technology (OCCT) 7.9.3, which is free software licensed under the GNU Lesser General Public License, version 2.1, with the Open CASCADE Exception 1.0. This repository gives you what you need to get the OCCT source we use, rebuild it (modified or not) and relink it with HandCAD's libraries.

## What is here

- [OCCT-SOURCE.md](OCCT-SOURCE.md): the exact OCCT version we use (tag and commit) and where to get its source.
- [build/](build/): the pin (`occt.env`), the script (`build-occt.sh`) that builds OCCT the way HandCAD does, and HandCAD's patches to OCCT (`occt-patches/`, since 1.1.0).
- [RELINK.md](RELINK.md): how to relink a rebuilt OCCT with HandCAD's libraries.
- [LICENSES/](LICENSES/): the LGPL-2.1 text, the Open CASCADE Exception 1.0 and the MIT license of a small bundled library (nlohmann/json 3.12.0).

## Releases

For each released version of the app, a GitHub release in this repository holds the OCCT source we built, the build script and pin for that version, and the relink kit (HandCAD's object files and static archives for each platform slice, and the app-level object files). Material for each version is kept for at least three years after that version's last distribution.

The first release, `occt-7.9.3`, holds the OCCT 7.9.3 source tarball (unmodified), its checksum, and the build script and pin. From HandCAD 1.1.0 on, HandCAD applies two small patches to that source; release `occt-7.9.3-hc1` holds the same source tarball with the patches, the pin and the build script. The relink kit for each app build is added to the release for that build.

## What this repository is not

It holds no HandCAD application source code. HandCAD's own code is not offered under the LGPL, and the offer here covers OCCT only: it lets you swap in your own build of OCCT. It does not promise that a relinked app can be code-signed, installed or run on any device; Apple controls that, not us.

The scripts in `build/` are provided so you can rebuild OCCT and relink. They are licensed under the GNU Lesser General Public License, version 2.1, the same as OCCT (see `LICENSES/LGPL-2.1.txt`).

## Contact

Questions, support, bugs and feedback: handcadapp@gmail.com
