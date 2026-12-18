# OCCT source used by HandCAD

| | |
|---|---|
| Library | Open CASCADE Technology (OCCT) |
| Version | 7.9.3 |
| Git tag | `V7_9_3` |
| Git commit | `a016080bf6738d6aeae020badee4e888ad1540a5` |
| Source | https://github.com/Open-Cascade-SAS/OCCT |
| License | GNU LGPL 2.1 with the Open CASCADE Exception 1.0 (see `LICENSES/`) |
| Modified by HandCAD | Since HandCAD 1.1.0: two small patches (patch level `hc1`), in [`build/occt-patches/`](build/occt-patches/). HandCAD 1.0.0 used OCCT unmodified. |

Get the source:

```
git clone https://github.com/Open-Cascade-SAS/OCCT.git
cd OCCT
git checkout V7_9_3
```

HandCAD builds OCCT statically with a minimal set of modules (FoundationClasses, ModelingData, ModelingAlgorithms, DataExchange). FreeType, FreeImage, Tcl/Tk, TBB, VTK and OpenGL are disabled, so no other third-party code is linked in. The exact flags are in `build/build-occt.sh`; the version pin is `build/occt.env`.

## HandCAD's patches (since 1.1.0)

HandCAD 1.1.0 and later build OCCT 7.9.3 with two small fixes for crashes in the fillet code (ChFi3d). Each patch file starts with a note that says what it changes and why.

| Patch | File it changes | What it fixes |
|---|---|---|
| `0001-chfi3d-two-corner-null-pivot.patch` | `src/ChFi3d/ChFi3d_FilBuilder_C2.cxx` | A crash (null pivot) when two fillets end at one vertex on different edges. It falls back to OCCT's own corner method, or fails the fillet instead of crashing. |
| `0002-chfi3d-more-surfdata-wrong-stripe.patch` | `src/ChFi3d/ChFi3d_Builder_C1.cxx` | A crash from reading another stripe's data at a vertex. It reads the vertex's own stripe and fails cleanly on a bad index. |

`build/build-occt.sh` applies them in name order to a copy of the checkout. To apply them by hand:

```
cd OCCT
git checkout V7_9_3
git apply ../HandCADOpenSource/build/occt-patches/*.patch
```

The patches are licensed under the LGPL 2.1 with the Open CASCADE Exception 1.0, like the files they change.
