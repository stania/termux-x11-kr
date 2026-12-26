#!/bin/sh
# gpu-detect.sh — 런타임 GPU 감지 (source 해서 씀)
#
# Snapdragon(Adreno)인지, 그 외(Mali 등 non-Snapdragon)인지를
# /dev/kgsl-3d0 노드(Adreno 커널 드라이버 전용) 존재 여부로 판단한다.
# 값: DEVICE_GPU = "adreno" | "other"
#
# 사용 예:
#   . "$(dirname "$0")/gpu-detect.sh"
#   if [ "$DEVICE_GPU" = "adreno" ]; then ... else ... fi

if [ -e /dev/kgsl-3d0 ]; then
  DEVICE_GPU=adreno
else
  DEVICE_GPU=other
fi
export DEVICE_GPU
