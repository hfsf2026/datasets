# Foundation H5 files (jet level)

Jet-level HDF5 files (r2h5 layout v03) made from SuperHJD "foundation" ntuples with
[R2H5](https://gitlab.cern.ch/bbullard/r2h5). **One row per jet**, plus fixed-size arrays of jet constituents and
context. They are the format used for SALT-style training.

| Sample | S3DF location (workshop subset) | Notes |
|---|---|---|
| mc21 (HL-LHC, Run 4), mu = 200, Pythia8 dijets JZ1-JZ6 | `/sdf/data/atlas/g/HFSWorkshop/data/foundation_h5/mc21mu200/JZ<n>/` | 2 files per slice, about 4000 events and 54k-66k jets per file |
| mc23a (Run 3), Pythia8 dijets JZ2 | `/sdf/data/atlas/g/HFSWorkshop/data/foundation_h5/mc23a/JZ2/` | 1 file (30k events, about 180k jets), used by the topo-cluster warm-up notebook |
| full production (all slices, mc20/mc21/mc23) | `/sdf/data/atlas/g/super/foundation/` | one directory per campaign and slice (mc21: 179 files per slice; mc20/mc23: fewer, larger files); see `/sdf/data/atlas/g/super/README.txt` |

```python
from common import foundation_files, load_h5
files = foundation_files("mc21mu200", jz=[2, 3])
jets, consts = load_h5(files, jet_fields=["pt", "eta", "phi", "truthWZ_pt", "isJvtHS", "eventNumber"],
                       groups={"vertices": ["rank", "jetSumPt", "jetSumPtFrac"]}, n_jets=200_000)
```

## Format rules
* **Units: MeV**, mm, **times in ns** (vertex `time`, cluster `time`, flow `TIMING`, jet `Timing`).
  `load_h5(..., gev=True)` divides only the energy/momentum fields in `common.MEV_FIELDS` by 1000.
  Vertex `sumPt2` is already in GeV^2.
* Many constituent fields (e.g. deta, dphi, d0, many cluster moments) are **float16**; the `jets` table is float32 and
  integers. `load_h5` casts float16 to float32 (do the same if you use h5py directly).
* Constituent groups have shape (n_jets, n_max). Real entries come first and **padding is 0**, so always use the
  `valid` field.
* Row i of every group belongs to row i of `jets`.
* **Events are contiguous**: all jets of an event (constituent-scale pT > 10 GeV) are consecutive rows, sorted by
  calibrated pT. `load_h5` adds an `event_id`; `common.event_slices(event_id)` gives the row ranges.
* `load_h5(files, n_jets=N)` reads the files in order and stops after N jets in total. To sample every JZ slice use
  `load_h5(files, n_jets_per_file=M)` (both round down to complete events). `event_id` is unique within one call.
* There is no normalisation metadata. `mcEventWeight` varies by orders of magnitude between events, and combining JZ
  slices requires cross section x filter efficiency / (sum of weights of the processed events). Recommendation for the
  starter projects: **do not combine slices with weights**; train unweighted and quote medians in bins of pT.
* Split train / validation / test by `eventNumber % 10` (<= 6 / 7 / >= 8): `common.split_by_event_number`.

## Groups

### `jets` (one row per AntiKt4EMPFlow jet; selection: constituent-scale pT > 10 GeV, no eta cut)
| Field(s) | Meaning |
|---|---|
| pt, eta, phi, m, energy | final calibrated scale (MC-scale JES + GSC). At mu = 200 many jets have a tiny calibrated pT after pile-up subtraction: **cut on pt** (e.g. > 20 GeV) |
| JetConstitScaleMomentum_*, JetEMScaleMomentum_*, JetPileupScaleMomentum_*, JetGSCScaleMomentum_*, energy_* | the jet at each calibration stage |
| pt_btagJes, eta_btagJes, phi_btagJes | EtaJES scale; the axis used for all constituent deta/dphi |
| truth_*, truthWZ_* | nearest AntiKt4Truth / AntiKt4TruthDressedWZ jet (pT > 10 GeV) at *any* dR; `*_matched` = dR < 0.3 |
| truthInTime_pt/dR, truthOutOfTime_pt/dR | nearest in-time / out-of-time pile-up truth jet at any dR (always filled): **apply your own dR cut** |
| isJvtHS | a truth-WZ jet with pT > 10 GeV within dR < 0.3 |
| isJvtPU | no truth-WZ jet of *any* pT within dR < 0.6 (jets can be neither HS nor PU). `truthWZ_dR` only considers truth jets above 10 GeV, so isJvtPU cannot be rebuilt from it |
| PV0_isTruthHS, PV0_dzTruthHS | PV0 within 5 mm of the truth HS vertex (loose), and the z difference [mm] |
| truthHS_closestVtxRank, truthHS_closestVtxAbsDz | sum-pT^2 rank and abs(dz) of the reco vertex closest to the truth HS vertex. `truthHS_closestVtxRank == 0` (PV0 is the HS vertex) is the recommended condition for trusting HS/PU labels |
| Jvt, NNJvt, DFCommonJets_fJvt | standard pile-up taggers w.r.t. PV0 (Jvt = -0.1 without tracks; NNJvt = -1 means "not applicable, passes"; fJvt = 0 for central jets and can exceed 1) |
| JVFCorr, SumPtTrkPt500_PV0, NumTrkPt500_PV0, TrackWidthPt500_PV0, ... | track moments w.r.t. PV0 |
| Timing, OotFracClusters5/10, EMFrac, HECFrac, Width, N90Constituents, EnergyPerSampling_k, ... | calorimeter moments |
| HadronConeExclTruthLabelID, HadronGhost*, PartonTruthLabelID, Ghost*Count, GhostTruth* | flavour / truth labels (-99 for very soft jets) |
| mu, actualMu, NPV, rho, rhoNeut, eventNumber, mcChannelNumber, mcEventWeight, bcid, runNumber | event-level values, repeated on every jet of the event |
| jetRank, minDROtherJet, nRecoVertices, n_ghostTrack, n_pfoc, n_pfon | bookkeeping |

### Constituent / context groups
| Group (n_max) | Content, ordering | Key fields |
|---|---|---|
| `tracks_ghost` (50) | ghost-associated tracks passing loose quality cuts (pT > 0.5 GeV, abs(d0) < 5 mm, abs(z0 sin(theta)) w.r.t. PV0 < 5 mm, hit requirements), sorted by signed d0 significance | pt, deta, dphi, d0, z0SinTheta, z0RelPV, vtxRank (-1 = none), amvfWeight, fromPV, hit counts, truthOrigin/truthType (truth labels) |
| `tracks_pu` (32) | the *remaining* ghost tracks (those failing the cuts above), sorted by pT. **Not a pile-up label.** | pt, deta, dphi, d0, z0RelPV, vtxRank |
| `vertices` (10) | PV0 plus every vertex the jet's ghost tracks are attached to by the track-to-vertex association (TTVA, which attaches almost every track to some vertex, unlike the SuperNtuple `Track_recoVtx_idx`), sorted by `jetSumPt`. Up to 10 are stored and the list is often full, so PV0 can be missing from it | rank (event-wide sum-pT^2 rank), isPV0, jetNTracks, jetSumPt (pT sum of the jet's tracks at this vertex), jetSumPtFrac, dzPV0, z, sumPt2 [GeV^2], nTracks, time/timeResolution [ns, mostly not valid], dzTruthHS (truth label) |
| `clusters` (30) | distinct topo-clusters behind the jet's constituents, sorted by EM-scale energy | rawE (EM scale), calE (LCW), clusterE_ML / clusterE_ML_unc (not an energy), time [ns], cluster moments (CENTER_LAMBDA, EM_PROBABILITY, SECOND_LAMBDA, ...); see pitfall 6 |
| `flows` (50) | PFlow constituents (charged and neutral), sorted by pT | pt, energy, deta, dphi, isCharged, charge, TIMING [ns], layerFrac_* |
| `electrons` (10), `muons` (4) | leptons associated to the jet | |

## Known features and pitfalls
1. HS/PU labels assume PV0 is the hard-scatter vertex. Select `truthHS_closestVtxRank == 0` before using them, and
   study the other events separately (they are exactly what the multi-vertex project is about).
2. Low JZ slices have many pile-up dominated events. JZ0 is not included in the workshop subset.
3. In mc21 (mu = 200) the standard calibration does not close perfectly (median response below 1). Compare
   *resolutions* rather than closure when benchmarking.
4. A handful of tracks have unphysical pT (TeV scale, mis-measured). Clip or cap track-based features.
5. For hard jets the `flows`/`clusters` arrays can hit their caps.
6. Clusters: in mc21 the stored `clusterE_ML` is outside the domain it was trained for, so use mc23a for cluster-level
   studies. Where the ML calibration was not applied (very soft clusters, abs(eta) > 2.5, ...) `clusterE_ML` equals `rawE`
   and `clusterE_ML_unc` is 0: mask these. `clusterE_ML_unc` is not an energy (it does not scale with the cluster
   energy) and its definition is not documented; `load_h5(gev=True)` leaves it as stored. LCW leaves some, mostly very soft,
   clusters uncalibrated (`calE == rawE`), a handful have `calE <= 0`, and the cluster `time` is exactly 0 for some
   clusters (treat it as missing).
7. Truth-derived fields (everything with `truth`, `isJvt*`, `Ghost*Truth*`, flavour labels, `dzTruthHS`,
   `closestVtx`) are labels, never inputs (`common.assert_no_truth`).
