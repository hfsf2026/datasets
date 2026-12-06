# HFSF2026 datasets: data, software environment and data tours

This repository is the entry point to the starter projects of the ATLAS Hadronic Final State Forum 2026
(**HFSF2026**, <https://hfsf2026.github.io/>). It documents the simulated samples available on SLAC S3DF, provides the
shared helper module [`common.py`](common.py) that every project repository uses, describes the shared software
environment, and contains tour notebooks for the two data formats. It also hosts the warm-up notebook of the project
*Topo-cluster calibration with a transformer network*.

## Projects and starter code

| Project (website) | Starter code | Data used by the starter |
|---|---|---|
| [Jet hadronic energy reconstruction with cells and tracks](https://hfsf2026.github.io/projects/jetrec-celltracks/) | [hfsf2026/jetrec](https://github.com/hfsf2026/jetrec) | ttbar SuperNtuple |
| [Hybrid jet reclustering](https://hfsf2026.github.io/projects/hybridjets/) | [hfsf2026/hybridjets](https://github.com/hfsf2026/hybridjets) | ttbar SuperNtuple |
| [Calibration of overlapping jets at the HL-LHC](https://hfsf2026.github.io/projects/overlapping/) | [hfsf2026/overlapping](https://github.com/hfsf2026/overlapping) | ttbar SuperNtuple, mc21 foundation H5 |
| [Multi-vertex jet association](https://hfsf2026.github.io/projects/mvja/) | [hfsf2026/mvja](https://github.com/hfsf2026/mvja) | VBF and ttbar SuperNtuples, mc21 foundation H5 |
| [Transformer-based forward jet vertex tagging](https://hfsf2026.github.io/projects/fjvt/) | [hfsf2026/fjvt](https://github.com/hfsf2026/fjvt) | ttbar and VBF SuperNtuples, mc21 foundation H5 |
| [HGTD-track time association with transformers](https://hfsf2026.github.io/projects/hgtd-transformers/) | [hfsf2026/hgtd](https://github.com/hfsf2026/hgtd) | ttbar SuperNtuple |
| [Topo-cluster calibration with a transformer network](https://hfsf2026.github.io/projects/cluster-ml-transformers/) | this repository: [notebooks/03_topoclusters_h5.ipynb](notebooks/03_topoclusters_h5.ipynb) (warm-up; the project data and toolkit are provided by the project organisers) | mc23a foundation H5 |

## Quickstart on S3DF

You need an S3DF (SLAC) account, see the front page of the [website](https://hfsf2026.github.io/); contact the project
organisers if you do not have access.

```bash
source /sdf/data/atlas/g/HFSWorkshop/setup.sh          # shared conda env (python 3.12, ROOT, uproot, awkward, PyTorch, ...)
bash /sdf/data/atlas/g/HFSWorkshop/install_kernel.sh   # once: Jupyter kernel "HFSF2026 (shared env)"
git clone https://github.com/hfsf2026/datasets.git && cd datasets
nbstripout --install                                   # once per clone: keeps notebook outputs out of git
```

Then open the notebooks with the **"HFSF2026 (shared env)"** kernel, in one of these ways:

* **S3DF OnDemand** (<https://s3df.slac.stanford.edu/ondemand>): start a *Jupyter* session, choose the Jupyter
  Instance *Custom Conda Environment...* with the command `source /sdf/data/atlas/g/HFSWorkshop/setup.sh`, and a SLURM
  partition such as `milano` or `roma` (CPU) or `ampere` (GPU, request a GPU). The interactive pools have no GPUs.
* **VS Code** with Remote-SSH to an S3DF interactive node (e.g. the `iana` pool, reached through the bastion
  `s3dflogin.slac.stanford.edu`), then select the kernel "HFSF2026 (shared env)" (installed by `install_kernel.sh`).
* **Batch**, e.g. to execute a notebook end-to-end on 8 cores, from the repository root (`-A`: your SLURM account,
  e.g. `atlas:default`):

  ```bash
  srun -p milano -A <account> -c 8 --mem=32G -t 01:00:00 bash -c \
    'source /sdf/data/atlas/g/HFSWorkshop/setup.sh && cd notebooks && export HFSF_THREADS=8 && \
     jupyter nbconvert --to notebook --execute --output-dir $SCRATCH/executed 01_superntuple_tour.ipynb'
  ```

Useful environment variables: `HFSF_SAMPLE` (sample read by a notebook, e.g. `vbf`), `N_EVENTS` (events or jets to read),
`HFSF_THREADS` (CPU threads for PyTorch, default 4), `HFSF_PLOT_DIR` (where plots go, default `./plots`), `HFSF_DATA`
(data area). More on the environment, building your own copy and checking for a GPU: [env/README.md](env/README.md).

## Data catalogue

All workshop samples live under `/sdf/data/atlas/g/HFSWorkshop/data/` (`$HFSF_DATA`). Formats, units, index conventions
and known pitfalls: **[docs/superntuple.md](docs/superntuple.md)** and **[docs/foundation_h5.md](docs/foundation_h5.md)**.

| Sample | Format | S3DF path (under `$HFSF_DATA`) | Content | Size |
|---|---|---|---|---|
| $t\bar{t}$ (601229, Powheg+Pythia8, single lepton), HL-LHC mc21, $\langle\mu\rangle$ = 200 | SuperNtuple (ROOT, one entry per event) | `superntuple/ttbar/*.root` | small-R PFlow and EMTopo jets, truth jets (hard scatter, in-time and out-of-time pile-up), reco and truth vertices, tracks (with HGTD times), calorimeter cells, truth particles. Newer production than the VBF file: only tracks with $p_T$ > 0.5 GeV, and the jets carry an `isHS` flag, which is a truth label | 1 file of the grid sample: 13,900 events, 4.2 GB |
| VBF $H \to ZZ \to 4\nu$ (600026, Powheg+Herwig7), HL-LHC mc21, $\langle\mu\rangle$ = 200 | SuperNtuple | `superntuple/vbf/ntuple.VBF.test.root` | same collections (older production) | 100 events (test file), 28 MB |
| Pythia8 dijets JZ1-JZ6, HL-LHC mc21, $\langle\mu\rangle$ = 200 | foundation H5 (one row per jet) | `foundation_h5/mc21mu200/JZ<n>/*.h5` | PFlow jets with truth labels, plus ghost tracks, vertices, topo-clusters, flow constituents, leptons | 2 files per slice (about 4000 events and 54k-66k jets each), 2.4 GB in total |
| Pythia8 dijets JZ2, Run 3 mc23a | foundation H5 | `foundation_h5/mc23a/JZ2/*.h5` | same layout; used for the topo-cluster notebook | 1 file (30k events, about 180k jets), 0.5 GB |

**Full productions** (for scaling up after the workshop):

* Foundation H5, all slices and campaigns (mc20, mc21 $\langle\mu\rangle$ = 200, mc23; plus Powheg+Pythia8 and Powheg+Herwig7
  dijets): `/sdf/data/atlas/g/super/foundation*/`, described in `/sdf/data/atlas/g/super/README.txt`.
* Full $t\bar{t}$ SuperNtuple (about 13.6 TB in 2931 files like the one above): on the grid at
  `BNL-OSG2_LOCALGROUPDISK`, dataset
  `user.bbullard.mc21_14TeV.601229.PhPy8EG_A14_ttbar_hdamp258p75_SingleLep.ntuple.e8481_s4446_r16176.20260604_ntuple.root`
  (access with rucio and an ATLAS grid certificate; the commands are in `/sdf/data/atlas/g/HFSWorkshop/data/README.md`).

## Notebooks

| Notebook | Content |
|---|---|
| [01_superntuple_tour](notebooks/01_superntuple_tour.ipynb) | The event-level ROOT ntuples: file structure with uproot, `C.load_superntuple`, distributions of every collection, index branches with `C.gather` (jet to ghost tracks to vertices, jet to truth jet), which vertex is the hard scatter, why `TruthPart` must not be used to build truth jets, an event display. Default $t\bar{t}$, `HFSF_SAMPLE=vbf` for VBF. |
| [02_foundation_h5_tour](notebooks/02_foundation_h5_tour.ipynb) | The jet-level H5 files: layout and dtypes with h5py, units and padding, constituent multiplicities, hard-scatter / pile-up labels and when to trust them, regrouping jets into events, why the JZ slices are not combined with weights, jet response, the train/validation/test split. |
| [03_topoclusters_h5](notebooks/03_topoclusters_h5.ipynb) | Warm-up for the topo-cluster project: a flat table of topo-clusters (mc23a), their moments, the stored LCW and ML calibrations, and a toy heteroscedastic Gaussian-mixture (HGM) network that emulates LCW (target `log(calE/rawE)`, not the deposited-energy target of the project), compared with a mean-squared-error network. |

Each notebook runs in a few minutes on 8 CPU cores.

## Reference outputs (executed examples)

Executed copies of the notebooks, with all printed outputs and figures, are on S3DF in
`/sdf/data/atlas/g/HFSWorkshop/examples/datasets/`: open the `.ipynb` files (read-only) in Jupyter, or the `.html` files in a browser.
The individual figures are in `/sdf/data/atlas/g/HFSWorkshop/plots/datasets/`.
Both were produced with the default settings of the notebooks.
They are **ATLAS internal**: look at them on S3DF, do not post them publicly, and never commit plots, data or
notebook outputs to this public repository (`nbstripout --install` takes care of the outputs).

## `common.py` in a nutshell

Every project repository contains an identical copy of [`common.py`](common.py): make changes here first, then copy
the file to the project repositories. Import it with `sys.path.insert(0, ".."); import common as C` from a notebook in
`notebooks/`.

| Topic | Functions and constants |
|---|---|
| paths & config | `DATA_DIR`, `PLOT_DIR`, `n_events()`, `superntuple_files()`, `foundation_files()` |
| SuperNtuple (ROOT) | `common_branches()`, `iterate_superntuple()`, `load_superntuple()`, `collection()` |
| kinematics | `delta_phi()`, `delta_r()`, `energy()`, `pairwise_delta_r()`, `nearest_match()` |
| index branches | `gather(values, index)`: follow nested index branches such as `AntiKt4EMPFlowJets_ghostTrack_idx` |
| vertices & tracks | `hs_vertex_index()`, `pv0_is_hs()`, `pv_track_mask()` (option `max_rel_qoverp_err` drops mis-measured tracks) |
| calorimeter cells | `SAMPLING_NAMES`, `EM_SAMPLINGS`, `HAD_SAMPLINGS`, `sampling_is_em()`, `cell_time_valid()` |
| foundation H5 | `load_h5()` (`n_jets` in total or `n_jets_per_file` to sample every file / JZ slice), `MEV_FIELDS`, `event_ids()`, `event_slices()` |
| ML hygiene | `split_by_event_number()`, `assert_no_truth()` (`TRUTH_PATTERNS`), `set_seed()`, `torch_device()` (GPU if available, `$HFSF_THREADS` CPU threads, default 4) |
| plots & statistics | `COLORS`, `set_style()`, `atlas_label()`, `savefig()`, `binned_stats()`, `roc_rejection()`, `rejection_at()`, `plot_rocs()` (options `colors`, `linestyles`, `show_random`) |

## Most important pitfalls

* SuperNtuple: GeV, mm and times in **ps**; foundation H5: **MeV** and times in **ns** (`load_h5(gev=True)` converts
  the energies and momenta listed in `C.MEV_FIELDS`, nothing else).
* `RecoVtx_isHS` is just PV0, not truth matched, and PV0 is not always the hard-scatter vertex: use `C.hs_vertex_index`
  / `C.pv0_is_hs` (ntuples) or `truthHS_closestVtxRank == 0` (H5). Never use `RecoVtx_isPU`.
* Match reco to truth jets with `*_truthHSJet_idx` (ntuples) or `isJvtHS` / `truthWZ_*` (H5), not `matchedTruth_*`.
  Never build truth jets or energy fractions from `TruthPart` (it is incomplete).
* `Track_truthPart_idx = -1` is **not** a pile-up label (many hard-scatter tracks have no `TruthPart` link), the jet
  `isHS` flags of the $t\bar{t}$ file are truth labels (`truthHSJet_idx >= 0`) and `Track_isTruthHS` is always false.
* A few tracks are mis-measured with TeV-PeV $p_T$: remove them (`C.pv_track_mask(..., max_rel_qoverp_err=0.5)`, which
  also drops other poorly measured tracks) or clip track-based features.
* Truth is for labels and evaluation only: check model inputs with `C.assert_no_truth` and split by event
  (`C.split_by_event_number`).

## Policy: these samples are ATLAS internal

* Plots made from these samples are **ATLAS internal**: keep them on S3DF and do not post them publicly.
* The HFSF2026 repositories are **public**: never commit notebook outputs (run `nbstripout --install` in every clone),
  data, plots or trained models. The `.gitignore` blocks the usual file types; do not weaken it.

## Related frameworks

* [SuperHJD](https://gitlab.cern.ch/atlas-jetetmiss/hjdtaskforce/SuperHJD): ntuple production framework of the
  HL-LHC Jet Definitions (HJD) task force, used to produce the SuperNtuples.
* [R2H5](https://gitlab.cern.ch/bbullard/r2h5): conversion of ROOT ntuples into the HDF5 training files.
* [SALT](https://gitlab.cern.ch/aft/algorithms/salt): the ATLAS transformer training framework that reads such H5 files.
* [CaloGraphNet](https://github.com/MoGhaznavi/CaloGraphNet): graph networks for calorimeter cell clustering.
