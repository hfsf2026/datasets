# SuperNtuples (event-level ROOT ntuples)

Event-level ROOT ntuples (SuperNtuples) produced with the HJD task-force framework
[SuperHJD](https://gitlab.cern.ch/atlas-jetetmiss/hjdtaskforce/SuperHJD) from HL-LHC (mc21, Run 4 / ITk + HGTD)
AODs with calorimeter cells. One TTree called `ntuple`, **one entry per event**, every object collection stored as
`<Collection>_<variable>` vectors.

| Sample | S3DF location | Notes |
|---|---|---|
| ttbar (601229, PhPy8, single lepton), mu ~ 200 | `/sdf/data/atlas/g/HFSWorkshop/data/superntuple/ttbar/` | one file (13,900 events, 4.2 GB) of the full grid sample, see the data catalogue in the [README](../README.md). Newer production: tracks with pT > 0.5 GeV only, extra truth flags `*Jets_isHS` and `Track_isTruthHS` |
| VBF H to ZZ to 4nu (600026, PhH7), mu ~ 200 | `/sdf/data/atlas/g/HFSWorkshop/data/superntuple/vbf/` | 100-event test file (older production) |

```python
from common import load_superntuple, collection
ev = load_superntuple("ttbar", ["AntiKt4EMPFlowJets_*", "TruthHSJet_*", "RecoVtx_z"], n_events=1000)
jets = collection(ev, "AntiKt4EMPFlowJets")       # jagged array of jet records: jets.pt, jets.eta, ...
```

Read only the branches you need (an event has roughly 2000 tracks and 500-650 cells), and use
`common.common_branches(files)`: the two productions differ by a few branches
(`distFrontBunchTrain` only in VBF; `Track_isTruthHS` and the jet `isHS` flags only in ttbar).

## Units

| Quantity | Unit |
|---|---|
| momenta, energies, masses | **GeV** |
| positions, impact parameters | mm |
| all times (`Track_time`, `RecoVtx_time`, `TruthVtx_time`, `TruthPart_prodVtx_time`, `Cell_time`) | **ps** |
| `Track_qOverP`, `Track_var_*`, `Track_cov_*` | raw ATLAS units (e/MeV, mm, rad) |
| invalid track / vertex time | -999 |
| invalid LAr cell time | 0 (see `Cell_provenance`) |

## Index branches

Branches ending in `_idx` are indices **into another collection of the same event**
(e.g. `AntiKt4EMPFlowJets_ghostTrack_idx[i][j]` indexes `Track_*[i]`). Missing links are -1 for the track links
(e.g. `Track_recoVtx_idx`) and **-999** for the jet to truth-jet links.

Use `common.gather(values, index)` to follow nested index branches, e.g.
`gather(ev.Track_pt, ev.AntiKt4EMPFlowJets_ghostTrack_idx)` gives the ghost-track pT per jet. Plain awkward indexing
does not work for this, and hand-made `ak.unflatten` recipes easily shift jets without tracks into the next event.

## Collections

### Event
| Branch | Meaning |
|---|---|
| `eventNumber`, `runNumber` | event identifiers |
| `weight` | nominal generator weight (`mcEventWeights()[0]`), no pile-up or cross-section weight; can be negative |
| `mcEventWeight` | full generator weight vector (with variations in ttbar, a single entry in VBF) |
| `averageInteractionsPerCrossing` | mu |
| `BCID` | not filled in the VBF file; `distFrontBunchTrain` (VBF only) is not filled either |

### Truth
| Collection | Content |
|---|---|
| `TruthPart_*` (pt, eta, phi, m, charge, pdgId, prodVtx_x/y/z/time) | stable particles (no decay vertex) with pT > 0.5 GeV from the hard scatter. **Incomplete**: particles that convert or interact in the detector are replaced by their secondaries, so the list does not reconstruct the generator-level final state. It includes neutrinos and Geant4 secondaries, and there are no top/W/Higgs records. **Do not build truth jets or energy fractions from it.** `pdgId`/`charge` are stored as float. |
| `TruthVtx_*` (x, y, z, time, isHS) | only the hard-scatter signal vertex in these samples (`isHS == True`). `TruthVtx_track_idx` is empty. |
| `TruthHSJet_*` (pt, eta, phi, m, width) | `AntiKt4TruthJets`, rebuilt in the job: anti-kt R = 0.4 on stable, non-Geant4 particles excluding neutrinos and muons, pT > 5 GeV |
| `TruthITPUJet_*` | in-time pile-up truth jets (pT > 10 GeV), from the pile-up events of the same bunch crossing |
| `TruthOOTPUJet_*` | out-of-time pile-up truth jets (pT > 15 GeV), from other bunch crossings in [-125, +75] ns; the crossing is not stored |

Do not rely on the ordering of the truth-jet collections: the pile-up truth jets are not pT-ordered.

**Known issue ([ATLJETMET-2066](https://its.cern.ch/jira/browse/ATLJETMET-2066)):** in samples with *full pile-up
truth*, the hard-scatter truth jets were built from both hard-scatter and pile-up truth particles. The workshop
samples do not contain full pile-up truth and are not expected to be affected, but this has not been confirmed by the
ntuple producers.

### Reconstructed vertices `RecoVtx_*`
| Branch | Meaning |
|---|---|
| x, y, z, sumPt2 | all primary-vertex candidates, **sorted by sum pT^2** (index 0 = PV0); the last entry is the dummy vertex (no tracks, sumPt2 = 0) |
| `isHS` | **this is just PV0** (vertexType == PriVtx), *not* truth-matched; PV0 is not always the true hard-scatter vertex at mu = 200 |
| `isPU` | **do not use**: it accumulates across events (known bug) |
| time, timeRes, hasValidTime | HGTD vertex time [ps]; by construction only PV0 (the PriVtx) can get a time, all other vertices keep the default |
| track_idx, track_weight | tracks in the vertex fit (weight > 0) |

To find the reco vertex of the *true* hard scatter, take the vertex closest in z to `TruthVtx_z`
(|dz| < 0.1 mm): `common.hs_vertex_index(events)`, and `common.pv0_is_hs(events)` for the PV0 check.

### Tracks `Track_*`
| Branch | Meaning |
|---|---|
| pt, eta, phi, charge | kinematics. ITk reconstruction cuts: pT > 0.9 GeV (central) / 0.4 GeV (forward), abs(eta) < 4; the ttbar production additionally keeps only tracks with pT > 0.5 GeV. A few tracks are mis-measured with TeV-PeV pT: remove them with `pv_track_mask(..., max_rel_qoverp_err=0.5)`, which also removes other poorly measured tracks (a sizeable fraction of those with a reconstructed pT above a few tens of GeV), or clip track pT (e.g. at 2 x the jet pT) |
| d0, z0, phi0, theta, qOverP + var_*, cov_* | perigee parameters **w.r.t. the beamspot** (not the PV) |
| recoVtx_idx, recoVtx_weight | vertex with the highest fit weight, -1 if the track is in no vertex (about half of the tracks, including all tracks below 0.9 GeV). This is the vertex-fit assignment, not the track-to-vertex association (TTVA) used in the foundation H5 files |
| quality | ITk-like track selection. Its d0/z0 cuts are applied without absolute values (one-sided), so it is a loose flag that almost all tracks pass |
| nPixelHits, nStripHits, nPixelHoles, nStripHoles, nInmostPixelHits, chi2, ndof | hit content and fit quality |
| time, timeRes, hasValidTime | **HGTD** track time [ps]; only possible for abs(eta) above about 2.38; -999 if invalid |
| `<Layer>_eta/phi` (PreSamplerB, EMB1-3, PreSamplerE, EME1-3) | extrapolation to the calorimeter layer entrance; -999 if not crossed |
| truthPart_idx, truthProb | link to `TruthPart` and the match probability. Only hard-scatter particles stored in `TruthPart` can be linked: pile-up tracks have -1, but so do many genuine hard-scatter tracks (e.g. from hadrons that interacted and are missing from `TruthPart`), so **-1 is not a pile-up label**. **Truth: never a model input.** |
| truthVtx_idx, isTruthHS | not usable (always -1 / always false) |

PV-compatible tracks: `common.pv_track_mask(events)` = abs((z0 - z_PV0) sin(theta)) < 1 mm, pT > 1 GeV, `quality`
(add `max_rel_qoverp_err=0.5` to also drop the mis-measured tracks).

### Jets `AntiKt4EMPFlowJets_*` and `AntiKt4EMTopoJets_*`
Rebuilt in the job and calibrated; PFlow jets with calibrated pT > 10 GeV, EMTopo jets with pT > 15 GeV.

| Branch | Meaning |
|---|---|
| pt, eta, phi, m | calibrated kinematics (no energy branch: use `common.energy(pt, eta, m)`) |
| truthHSJet_idx, truthITPUJet_idx, truthOOTPUJet_idx | index of a truth jet of that collection within dR < 0.3, **-999 if none**. **Use these for truth matching.** |
| matchedTruth_*, matchedTruth_GhostFrac, response | from a ghost-fraction based labelling with **no dR requirement** (many matches are far away) and `matchedTruth_dR` is a dummy value. **Avoid.** |
| HadronConeExclTruthLabelID, ...Extended... | despite the name, filled from the *ghost* hadron labels (5 = b, 4 = c, 15 = tau, 0 = light) |
| ghostTrack_idx | ghost-associated tracks (indices into `Track_*`) |
| isHS (ttbar only) | identical to `truthHSJet_idx >= 0`: a **truth label**, never a model input |
| constituentPt/Eta/Phi | constituent kinematics (raw constituent scale) |
| nConstituents, width | |
| btagTrack_idx, GN2_* | **empty / default values** in these files |

Truth labels for reco jets (standard choice, e.g. for pile-up tagging):
* **HS**: a `TruthHSJet` (pT > 10 GeV) within dR < 0.3
* **QCD (in-time) pile-up**: no HS truth jet within 0.6, but a `TruthITPUJet` within 0.3
* **out-of-time pile-up**: no HS truth jet within 0.6, but a `TruthOOTPUJet` within 0.3
* **stochastic pile-up**: no truth jet of any kind within 0.6 (bounded by the stored truth-jet pT thresholds)

### Calorimeter cells `Cell_*`
Only cells with **E > 0.5 GeV and E/sigma_noise >= 2** are stored (positive energies only), so this is not the full
calorimeter readout.

| Branch | Meaning |
|---|---|
| e, eta, phi, x, y, z | cell energy [GeV] and position |
| time | [ps]; meaningful only if `common.cell_time_valid()` (LAr: provenance & 0x2000, Tile: provenance & 0x8080) |
| sampling | CaloSampling enum (0 PreSamplerB, 1-3 EMB1-3, 4 PreSamplerE, 5-7 EME1-3, 8-11 HEC0-3, 12-14 TileBar0-2, 15-17 TileGap1-3, 18-20 TileExt0-2, 21-23 FCAL0-2); `common.SAMPLING_NAMES` |
| layer | **use `sampling` instead** (layer is 0 for all Tile cells and module number for FCal) |
| detName | sampling name as a string (slow to read; prefer `sampling`) |
| totalNoise, electronicNoise, significance | noise [GeV] and E / totalNoise |
| isEM, isEM_Barrel, isEM_EndCap, isHEC, isFCAL, isTile | sub-detector flags (`isEM` covers the presamplers, EMB and EME only; all FCal modules have `isFCAL`) |
| ID, quality, provenance, badcell | raw identifiers and flags |

EM samplings for energy fractions: `common.EM_SAMPLINGS` (presamplers, EMB, EME, FCAL0); the rest is hadronic.

## Checklist before you trust a plot
1. Matched jets with `*_truthHSJet_idx >= 0`, not `matchedTruth_*`.
2. PV0 is not necessarily the hard-scatter vertex. Use `pv0_is_hs` to select or study events.
3. Times in ps, energies in GeV; LAr cell time 0 means "no time".
4. No `Truth*` branch and no `*truth*` index among the inputs of your model (`common.assert_no_truth`).
