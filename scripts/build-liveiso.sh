#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

releasever="${RELEASEVER:-43}"
arch="${ARCH:-$(uname -m)}"
clash_party_version="${CLASH_PARTY_VERSION:-1.9.4}"
zed_version="${ZED_VERSION:-latest}"
bun_version="${BUN_VERSION:-bun-v1.3.12}"
deno_version="${DENO_VERSION:-v2.7.12}"
jj_version="${JJ_VERSION:-0.40.0}"
host_arch="$(uname -m)"
project="${PROJECT:-FedoraFused}"
volid="${VOLID:-FEDORAFUSED-${releasever}}"
iso_name="${ISO_NAME:-fedorafused-${releasever}-${arch}.iso}"
workdir="${WORKDIR:-${repo_root}/build}"
resultdir="${RESULTDIR:-${workdir}/result}"
tmpdir="${TMPDIR:-${workdir}/tmp}"
description_src="${DESCRIPTION_SRC:-${repo_root}/kiwi/fedorafused}"
description_dir="${workdir}/description"
logfile="${resultdir}/kiwi-build.log"

require_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'Missing required command: %s\n' "$1" >&2
    exit 1
  fi
}

require_file() {
  if [[ ! -f "$1" ]]; then
    printf 'Missing required file: %s\n' "$1" >&2
    exit 1
  fi
}

if [[ "${arch}" != "${host_arch}" ]]; then
  printf 'Cross-architecture builds are not supported by this script. Host=%s Requested=%s\n' "${host_arch}" "${arch}" >&2
  exit 1
fi

require_command kiwi-ng
require_file "${description_src}/config.xml"
require_file "${description_src}/config.sh"

rm -rf "${description_dir}" "${resultdir}" "${tmpdir}"
mkdir -p "${description_dir}" "${resultdir}" "${tmpdir}"

cp -a "${description_src}/." "${description_dir}/"
sed -i \
  -e "s/@RELEASEVER@/${releasever}/g" \
  -e "s/@BASEARCH@/${arch}/g" \
  -e "s/@CLASH_PARTY_VERSION@/${clash_party_version}/g" \
  -e "s/@ZED_VERSION@/${zed_version}/g" \
  -e "s/@BUN_VERSION@/${bun_version}/g" \
  -e "s/@DENO_VERSION@/${deno_version}/g" \
  -e "s/@JJ_VERSION@/${jj_version}/g" \
  "${description_dir}/config.xml" "${description_dir}/config.sh"

kiwi-ng image info \
  --description "${description_dir}" \
  --print-xml > "${resultdir}/description.resolved.xml"

if [[ "${EUID}" -ne 0 ]]; then
  exec sudo -n \
    --preserve-env=RELEASEVER,ARCH,PROJECT,VOLID,ISO_NAME,WORKDIR,RESULTDIR,TMPDIR,DESCRIPTION_SRC,CLASH_PARTY_VERSION,ZED_VERSION,BUN_VERSION,DENO_VERSION,JJ_VERSION \
    "$0" "$@" || {
      printf 'This build requires root. Re-run with sudo or as root.\n' >&2
      exit 1
    }
fi

kiwi-ng --logfile "${logfile}" system build \
  --description "${description_dir}" \
  --target-dir "${resultdir}" \
  --set-type-attr "volid=${volid}" \
  --set-release-version "${releasever}"

built_iso="$(find "${resultdir}" -maxdepth 1 -type f -name '*.iso' | head -n 1)"
if [[ -z "${built_iso}" ]]; then
  printf 'KIWI finished but no ISO was found in %s\n' "${resultdir}" >&2
  exit 1
fi

if [[ "$(basename "${built_iso}")" != "${iso_name}" ]]; then
  mv -f "${built_iso}" "${resultdir}/${iso_name}"
fi

printf 'ISO available at %s/%s\n' "${resultdir}" "${iso_name}"
