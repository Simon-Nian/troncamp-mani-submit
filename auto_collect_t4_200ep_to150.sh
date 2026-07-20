#!/usr/bin/env bash
set -u

TASK=stack_bowls_three
CONFIG=stack_bowls_three_200ep
DATA=external/robotwin_local/data/${TASK}/${CONFIG}
LOG=auto_collect_t4_200ep_to150.log

START=${TRONCAMP_START_SEED:-0}
FATAL_COUNT=0
MAX_FATAL=${MAX_FATAL:-200}

while true; do
  echo "=============================="
  echo "[auto] start collect with TRONCAMP_START_SEED=${START}"
  echo "[auto] current episodes:"
  ls "${DATA}/data"/episode*.hdf5 2>/dev/null | wc -l
  echo "=============================="

  rm -rf "${DATA}/.cache"

  TRONCAMP_START_SEED="${START}" bash collect_data.sh "${TASK}" "${CONFIG}" 0 2>&1 | tee -a "${LOG}"
  code=${PIPESTATUS[0]}

  if [ "${code}" -eq 0 ]; then
    echo "[auto] collection finished successfully"
    exit 0
  fi

  if [ "${code}" -eq 99 ]; then
    next=$(grep -o 'TRONCAMP_START_SEED=[0-9]\+' "${LOG}" | tail -1 | cut -d= -f2)
    if [ -z "${next}" ]; then
      next=$((START + 1))
    fi
    START="${next}"
    FATAL_COUNT=$((FATAL_COUNT + 1))
    echo "[auto] fatal CUDA happened, skip to seed ${START}"
    echo "[auto] fatal count ${FATAL_COUNT}/${MAX_FATAL}"

    if [ "${FATAL_COUNT}" -ge "${MAX_FATAL}" ]; then
      echo "[auto] too many CUDA fatals, stop"
      exit 99
    fi

    sleep 5
    continue
  fi

  echo "[auto] collect_data exited with unexpected code ${code}, stop"
  exit "${code}"
done
