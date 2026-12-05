#!/bin/bash
# uso: face_install.sh <id> <dir_saida_do_face_paint>  — faz backup .orig (uma vez) e instala glb/atlas/rig
set -e
id=$1; d=$2; M=Assets/Characters/$id/Model
for f in $id.glb ${id}_albedo.png ${id}_albedo.jpg; do [ -e $M/$f.orig ] || cp $M/$f $M/$f.orig; done
cp $d/$id.glb $M/$id.glb; cp $d/${id}_albedo.png $M/${id}_albedo.png
python3 -c "import cv2,sys;cv2.imwrite('$M/${id}_albedo.jpg',cv2.imread('$M/${id}_albedo.png'),[cv2.IMWRITE_JPEG_QUALITY,95])"
mkdir -p Assets/Characters/$id/Face; cp $d/rig.json $d/chart.json Assets/Characters/$id/Face/
