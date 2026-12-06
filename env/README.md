# HFSF2026 software environment

All starter notebooks run in one shared conda environment on S3DF, installed in
`/sdf/data/atlas/g/HFSWorkshop/envs/hfsf2026` (about 11 GB). This directory holds its recipe and copies of its
helper files:

| File | Purpose |
|---|---|
| [`environment.yml`](environment.yml) | the conda recipe (conda-forge, plus PyTorch and a few HEP packages from pip) |
| [`setup.sh`](setup.sh) | copy of `/sdf/data/atlas/g/HFSWorkshop/setup.sh`: activates the shared environment |
| [`install_kernel.sh`](install_kernel.sh) | copy of `/sdf/data/atlas/g/HFSWorkshop/install_kernel.sh`: installs the Jupyter kernel |
| [`sitecustomize.py`](sitecustomize.py) | copy of the file installed in the environment's `site-packages` (see the known issue at the end) |

On S3DF always use the scripts in `/sdf/data/atlas/g/HFSWorkshop/`; the copies here document what they do.

## What is in it

Python 3.12 with numpy, scipy, pandas, matplotlib, numba, iminuit; ROOT, uproot, awkward, vector, hist /
boost-histogram, mplhep, particle, h5py, hdf5plugin, pytables; scikit-learn, xgboost, PyTorch 2.11 (CUDA 12.8
build), torch_geometric; fastjet (Python bindings), puma-hep, atlas-ftag-tools; jupyterlab, ipykernel, ipywidgets,
nbconvert, nbclient, nbstripout. The exact list is [`environment.yml`](environment.yml).

## Activation

```bash
source /sdf/data/atlas/g/HFSWorkshop/setup.sh
```

This activates the environment with the S3DF conda installation (`/sdf/sw/conda`), sets `HFSF_DATA` to the workshop
data area (unless you set it before) and `HFSF_REFERENCE_PLOTS` to the reference-plot area. Export `HFSF_QUIET=1` to
silence the banner.

## Jupyter kernel

```bash
bash /sdf/data/atlas/g/HFSWorkshop/install_kernel.sh    # once
```

installs the kernel **"HFSF2026 (shared env)"** in `~/.local/share/jupyter/kernels/hfsf2026`. The kernel sources
`setup.sh` before starting Python, so it works from any Jupyter server on S3DF (OnDemand, a JupyterLab you started
yourself, VS Code Remote-SSH).

**S3DF OnDemand** (<https://s3df.slac.stanford.edu/ondemand>): start a *Jupyter* session with the Jupyter Instance
*Custom Conda Environment...* and the command `source /sdf/data/atlas/g/HFSWorkshop/setup.sh`. Pick a SLURM partition
such as `milano` or `roma` (CPU) or `ampere` (GPU; request a GPU in the form). The interactive pools have no GPUs.

## Is there a GPU?

GPUs are only available in batch or OnDemand sessions on GPU partitions such as `ampere`:

```bash
srun -p ampere -A <account> --gpus=1 -c 2 --mem=8G -t 00:10:00 bash -c \
  'source /sdf/data/atlas/g/HFSWorkshop/setup.sh && python -c "import torch; print(torch.cuda.is_available())"'
```

`<account>` is your SLURM account (e.g. `atlas:default`); `sacctmgr -nP show assoc user=$USER format=account,partition`
lists yours. In the notebooks, `C.torch_device()` returns the GPU when there is one (and always limits PyTorch to
`$HFSF_THREADS` CPU threads, default 4).

## Building your own copy

For extra packages, create your own environment from the recipe in a directory with enough space (not your home
directory). Keep the conda package cache on the node-local disk, which is fast and avoids filling your quota:

```bash
source /sdf/sw/conda/etc/profile.d/conda.sh
export CONDA_PKGS_DIRS=/lscratch/$USER/conda_pkgs
conda env create -p <prefix> -f env/environment.yml
conda activate <prefix>
```

To use it in Jupyter, copy `install_kernel.sh`, replace `source ${HFSF_ROOT}/setup.sh` by the two lines above
(`source .../conda.sh` and `conda activate <prefix>`), change the kernel directory and display name, and run it.

## Known issue: import order in plain Python scripts

The pip wheels of `torch` and the NVIDIA CUDA libraries resolve `libstdc++.so.6` to the older system copy in
`/lib64`. If `torch` is the first compiled package imported in a stand-alone script, later imports (matplotlib,
awkward/uproot, scikit-learn, fastjet, pyzmq, ROOT) then fail with `GLIBCXX_... not found` or `CXXABI_... not found`.

The shared environment fixes this with [`sitecustomize.py`](sitecustomize.py) (installed in its `site-packages`),
which pre-loads the environment's own `libstdc++` at Python start-up. If you build your own copy, install it with
`cp env/sitecustomize.py $CONDA_PREFIX/lib/python3.12/site-packages/` (or import numpy before torch).
