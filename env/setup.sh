# HFSF2026 shared software environment on S3DF.
#
# Usage (bash/zsh):   source /sdf/data/atlas/g/HFSWorkshop/setup.sh
#
# Activates the shared conda environment (python 3.12 + ROOT, uproot, awkward, mplhep,
# fastjet, torch, ...), points HFSF_DATA at the workshop data area (unless it is already set)
# and HFSF_REFERENCE_PLOTS at the reference plots. Set HFSF_QUIET=1 to silence the banner.
# The canonical copy of this script is env/setup.sh in https://github.com/hfsf2026/datasets
HFSF_ROOT=/sdf/data/atlas/g/HFSWorkshop
HFSF_CONDA_BASE=/sdf/sw/conda

if [ ! -d "${HFSF_ROOT}/envs/hfsf2026" ]; then
    echo "HFSF2026: shared environment ${HFSF_ROOT}/envs/hfsf2026 not found" >&2
    return 1 2>/dev/null || exit 1
fi

# shellcheck disable=SC1091
source "${HFSF_CONDA_BASE}/etc/profile.d/conda.sh"
conda activate "${HFSF_ROOT}/envs/hfsf2026"

export HFSF_DATA="${HFSF_DATA:-${HFSF_ROOT}/data}"
export HFSF_REFERENCE_PLOTS="${HFSF_ROOT}/plots"

if [ -z "${HFSF_QUIET:-}" ]; then
    echo "HFSF2026 environment active ($(python --version 2>&1)); data in ${HFSF_DATA}"
fi
