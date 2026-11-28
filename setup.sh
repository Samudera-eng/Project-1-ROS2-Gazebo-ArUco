#!/usr/bin/env bash
# Menyiapkan repo setelah di-clone. Jalankan sekali:  bash ~/sim_track/setup.sh
set -e
cd "$(dirname "$0")"

# 1) Ekstrak mesh besar (disimpan terkompres agar repo ringan)
if [ ! -f meshes/body_black.obj ]; then
  echo "[1/3] Mengekstrak meshes/body_black.obj ..."
  python3 -m zipfile -e meshes/body_black.obj.zip meshes/
else
  echo "[1/3] meshes/body_black.obj sudah ada, dilewati."
fi

# 2) Perbaiki path absolut di URDF agar menunjuk ke ~/sim_track milik pengguna ini
echo "[2/3] Menyesuaikan path mesh di URDF ke $HOME/sim_track ..."
sed -i "s|/home/[^/]*/sim_track|$HOME/sim_track|g" urdf/*.urdf

# 3) Cek lokasi dan dependensi
mkdir -p screenshots
echo "[3/3] Memeriksa lingkungan ..."
if [ "$(pwd)" != "$HOME/sim_track" ]; then
  echo "PERINGATAN: repo ini ada di $(pwd)."
  echo "            Skrip mengasumsikan lokasi ~/sim_track. Pindahkan atau buat symlink:"
  echo "            ln -s $(pwd) ~/sim_track"
fi
python3 - <<'PY'
import sys
try:
    import cv2
    cv2.aruco
    print("   OpenCV", cv2.__version__, "dengan modul aruco: OK")
except Exception as e:
    print("   GAGAL: cv2.aruco tidak tersedia ->", e)
    print("   Perbaiki: pip install opencv-contrib-python --break-system-packages")
    sys.exit(1)
PY
echo "Selesai. Lanjut ke langkah 'Menjalankan Simulasi' di README."
