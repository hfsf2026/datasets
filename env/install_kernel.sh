#!/bin/bash
# Install a Jupyter kernel "HFSF2026 (shared env)" for your user.
# The kernel sources setup.sh first (needed e.g. for ROOT), so it works from S3DF OnDemand
# Jupyter, from JupyterLab started anywhere on S3DF, and from VS Code (Remote-SSH).
#
# Usage:  bash /sdf/data/atlas/g/HFSWorkshop/install_kernel.sh
set -e
HFSF_ROOT=/sdf/data/atlas/g/HFSWorkshop
KDIR="${HOME}/.local/share/jupyter/kernels/hfsf2026"
mkdir -p "${KDIR}"
cat > "${KDIR}/kernel.json" <<EOF
{
  "argv": ["bash", "-c", "export HFSF_QUIET=1; source ${HFSF_ROOT}/setup.sh && exec python -m ipykernel_launcher -f {connection_file}"],
  "display_name": "HFSF2026 (shared env)",
  "language": "python",
  "metadata": {"debugger": true}
}
EOF
echo "Installed Jupyter kernel 'HFSF2026 (shared env)' in ${KDIR}"
