# Project-1: Simulasi Robot Pengikut Rute Berbasis Marker ArUco (ROS 2 + Gazebo)

![ROS 2](https://img.shields.io/badge/ROS%202-Jazzy-22314E?logo=ros)
![Gazebo](https://img.shields.io/badge/Gazebo-Sim-F58113)
![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)
![OpenCV](https://img.shields.io/badge/OpenCV-5.0-5C3EE8?logo=opencv&logoColor=white)

Robot diferensial di simulasi **melintas dari titik start sampai docking di finish** melewati obstacle (bola) pada arena 3 × 3 m. Posisi robot dibaca oleh **kamera di atas arena** yang mengenali **marker ArUco** di punggung robot. Seluruh gerakan divisualisasikan di **RViz**.

| | |
|---|---|
| **Nama** | Rianda Galang Samudera |
| **NIM** | 4222411047 |
| **Kelas** | Robotika Malam B |
| **Mata kuliah** | RET502 |
| **Tugas** | Project-1 |
| **Program studi** | Teknik Robotika, Politeknik Negeri Batam |
| **GitHub** | [@samudera-eng](https://github.com/samudera-eng) |

---

## Video Demo

[![Klik untuk memutar video demo simulasi](docs/images/demo-thumbnail.png)](media/demo_simulasi.mp4)

Klik gambar di atas untuk memutar video (8 menit 22 detik): Gazebo dan RViz berdampingan, robot menelusuri rute dari start sampai dock, LED biru dan hijau menyala di zona masing-masing. Berkas videonya: [media/demo_simulasi.mp4](media/demo_simulasi.mp4).

---

## Daftar Isi

1. [Gambaran Singkat](#gambaran-singkat)
2. [Ketentuan Tugas](#ketentuan-tugas)
3. [Arsitektur Sistem](#arsitektur-sistem)
4. [Cara Kerja](#cara-kerja)
5. [Struktur Repo](#struktur-repo)
6. [Persyaratan dan Instalasi](#persyaratan-dan-instalasi)
7. [Menjalankan Simulasi](#menjalankan-simulasi)
8. [Hasil](#hasil)
9. [Parameter Penting](#parameter-penting)
10. [Troubleshooting](#troubleshooting)
11. [Keterbatasan dan Rencana Lanjutan](#keterbatasan-dan-rencana-lanjutan)
12. [Laporan](#laporan)

---

## Gambaran Singkat

Istilah yang dipakai di proyek ini:

| Istilah | Artinya |
|---|---|
| **ROS 2** | Kerangka kerja perangkat lunak robot; program-program kecil (node) saling bertukar pesan lewat topik. |
| **Gazebo** | Simulator fisika: arena, robot, dan kamera virtual berjalan di dalamnya. |
| **RViz** | Program untuk melihat posisi robot, jejak, dan status LED dari sisi ROS. |
| **ArUco** | Penanda persegi hitam-putih yang bisa dikenali kamera. Dari bentuknya terbaca posisi dan arah. |
| **Pure pursuit** | Metode kendali: robot selalu mengarah ke titik yang sedikit di depannya pada rute. |
| **Docking** | Robot berhenti di titik akhir di dekat balok biru besar (start/dock). |

Alur singkatnya: kamera atas memotret arena, program mencari marker di gambar, posisi marker diubah menjadi koordinat meter, lalu program menghitung kecepatan roda supaya robot mengikuti rute. Saat robot dekat balok biru atau hijau, LED yang sesuai menyala dan sebuah tangkapan gambar tersimpan otomatis.

## Ketentuan Tugas

Arena yang dipakai adalah **arena sisi kiri** pada gambar berikut.

![Ketentuan arena](docs/images/00-ketentuan-arena.png)

| No | Ketentuan | Status di repo ini |
|---|---|---|
| 1 | Simulasi arsitektur robot dengan Gazebo dan ROS 2 | Selesai |
| 2 | Robot melintas dari start sampai docking di finish melewati obstacle | Rute selesai satu putaran; ketepatan docking belum diukur |
| 3 | Visualisasi pergerakan robot di RViz | Selesai (pose, jejak, status LED) |
| 4 | Demo | Video di folder `media/` |
| 5 | Dokumentasi dan laporan | README ini dan folder `docs/` |
| 6 | Laporan dikumpulkan dalam bentuk PDF | `docs/Laporan_Project-1_RET502_Rianda_Galang_Samudera.pdf` |

## Arsitektur Sistem

```mermaid
flowchart LR
    subgraph GZ["Gazebo Sim"]
        A["World: arena, balok, bola"]
        B["Robot diferensial: IMU, LED, marker ArUco"]
        C["Kamera overhead 1000x1000 @ 15 Hz"]
    end
    BR["ros_gz_bridge"]
    F["aruco_route_follower (node ROS 2)"]
    V["RViz"]
    C -->|"/overhead/image_raw"| BR
    B -->|"/imu"| BR
    BR --> F
    F -->|"/cmd_vel"| BR
    BR -->|"/cmd_vel"| B
    F -->|"TF, jejak, status LED"| V
    F -.->|"gz service visual_config"| GZ
```

| Topik / antarmuka | Arah | Tipe | Fungsi |
|---|---|---|---|
| `/overhead/image_raw` | Gazebo ke ROS | `sensor_msgs/Image` | Gambar kamera overhead untuk deteksi marker |
| `/imu` | Gazebo ke ROS | `sensor_msgs/Imu` | Kecepatan sudut sumbu z untuk menjaga estimasi arah |
| `/cmd_vel` | ROS ke Gazebo | `geometry_msgs/Twist` | Perintah kecepatan linear dan sudut |
| `/clock` | Gazebo ke ROS | `rosgraph_msgs/Clock` | Waktu simulasi untuk RViz dan TF |
| TF `map` ke `base_link` | ROS | `tf2` | Posisi robot di RViz |
| Service `visual_config` | ROS ke Gazebo | `gz service` | Menyalakan atau mematikan LED robot |

**Isi world dan robot**

| Elemen | Spesifikasi |
|---|---|
| Arena | 3,0 × 3,0 m, 23 bola statis (jari-jari 0,03 m), balok start/dock, balok biru, balok hijau |
| Kamera overhead | Tinggi 3,5 m, menghadap ke bawah, 1000 × 1000 piksel, 15 Hz, FOV horizontal 0,92 rad |
| Robot | Penggerak diferensial: jarak roda 0,084 m, jari-jari roda 0,02 m; IMU, LED biru, LED hijau, marker ArUco ID 0 |
| Titik start | x = 1,068 m, y = −1,052 m, arah 90° |
| Rute | 271 titik, panjang 7,27 m, berlawanan arah jarum jam |

## Cara Kerja

Node `scripts/aruco_route_follower_v8.py` menjalankan langkah-langkah berikut berulang untuk setiap frame kamera:

1. **Deteksi marker.** Gambar diubah ke abu-abu lalu dicari marker ArUco ID 0 (kamus `DICT_4X4_50`) pada tiga perbesaran. Setelah ketemu, pencarian dipersempit di sekitar posisi terakhir agar cepat.
2. **Piksel ke meter.** Skala dihitung dari geometri kamera (tinggi 3,5 m, FOV 0,92 rad). Hasilnya sekitar 3,34 mm per piksel.
3. **Kalibrasi arah.** Di awal, robot maju pelan (0,04 m/s) selama 2 detik. Dari arah gerak terukur offset antara arah marker dan arah badan robot (sekitar 90,8°).
4. **Pure pursuit.** Robot mengarah ke titik 0,06 m di depannya pada rute. Kecepatan linear mengecil saat sudut ke target besar, dan melambat pada 10 cm terakhir rute.
5. **Pengaman.** Bila marker tidak terlihat lebih dari 1,0 detik, robot berhenti dan sebuah gambar bukti disimpan di `screenshots/`.
6. **LED dan tangkapan gambar.** Bila robot berada dalam radius 0,20 m dari pusat balok biru atau hijau, LED yang sesuai menyala (tetap menyala sampai akhir) dan tangkapan gambar diambil di titik terdekat.
7. **Publikasi ke RViz.** TF `map` ke `base_link`, jejak robot (garis ungu), dan status LED dikirim untuk ditampilkan.

## Struktur Repo

```
Project-1-ROS2-Gazebo-ArUco/
├── README.md
├── setup.sh                  # siapkan repo setelah clone (jalankan sekali)
├── docs/
│   ├── Laporan_Project-1_RET502_Rianda_Galang_Samudera.pdf
│   ├── Laporan_Project-1_RET502_Rianda_Galang_Samudera.docx
│   └── images/               # tangkapan layar untuk dokumentasi
├── media/                    # video demo (demo_simulasi.mp4)
├── meshes/                   # model 3D robot dan bola (body_black.obj.zip diekstrak oleh setup.sh)
├── rviz/                     # konfigurasi RViz (arena_light.rviz dipakai)
├── scripts/
│   ├── aruco_route_follower_v8.py   # node utama (pengendali robot)
│   ├── run_track.sh                 # menjalankan Gazebo dengan world arena
│   ├── viz.launch.py                # menjalankan RViz, robot_state_publisher, rviz_scene
│   ├── rviz_scene.py                # menggambar arena dan rute di RViz
│   ├── debug_overhead.py            # alat bantu melihat kamera overhead
│   ├── scale_urdf.py                # alat bantu membuat URDF berskala
│   └── legacy/                      # versi lama follower (v1-v7) dan uji LED
├── screenshots/              # tangkapan otomatis saat simulasi (tidak ikut di-commit)
├── urdf/                     # model robot (robot_scaled_led2.urdf yang dipakai)
└── worlds/
    ├── track.sdf             # world Gazebo (arena)
    ├── route.csv             # rute (271 titik)
    ├── zones.json            # zona balok biru dan hijau untuk LED
    ├── layout.json           # tata letak untuk RViz
    └── make_track_world.py   # pembuat track.sdf
```

## Persyaratan dan Instalasi

Diuji pada **Ubuntu 24.04**, **ROS 2 Jazzy**, **Gazebo Sim** (paket `ros-jazzy-ros-gz`), Python 3.12, OpenCV 5.0.0.

**1. Paket ROS 2 dan Python**

```bash
sudo apt update
sudo apt install ros-jazzy-ros-gz ros-jazzy-rviz2 \
                 ros-jazzy-robot-state-publisher ros-jazzy-joint-state-publisher \
                 python3-numpy python3-opencv
```

Jika `python3 -c "import cv2; cv2.aruco"` menghasilkan error:

```bash
pip install opencv-contrib-python --break-system-packages
```

**2. Clone ke `~/sim_track`** (skrip mengasumsikan lokasi ini)

```bash
git clone https://github.com/samudera-eng/Project-1-ROS2-Gazebo-ArUco.git ~/sim_track
bash ~/sim_track/setup.sh
```

`setup.sh` mengekstrak mesh besar, menyesuaikan path mesh di URDF ke folder home kamu, dan memeriksa OpenCV.

## Menjalankan Simulasi

Jalankan setiap langkah di **terminal terpisah**, berurutan. Di tiap terminal baru jalankan dulu:

```bash
source /opt/ros/jazzy/setup.bash
```

**T1 - Simulator.** Tunggu sampai jendela Gazebo muncul dan terminal mencetak `Kamera dipindah ke atas arena`.

```bash
bash ~/sim_track/scripts/run_track.sh
```

**T2 - Bridge Gazebo dan ROS** (cukup satu instance)

```bash
ros2 run ros_gz_bridge parameter_bridge \
  /clock@rosgraph_msgs/msg/Clock[gz.msgs.Clock \
  /cmd_vel@geometry_msgs/msg/Twist]gz.msgs.Twist \
  /imu@sensor_msgs/msg/Imu[gz.msgs.IMU \
  /overhead/image_raw@sensor_msgs/msg/Image[gz.msgs.Image
```

**T3 - Munculkan robot di titik start.** Harus muncul `Entity creation successful`.

```bash
ros2 run ros_gz_sim create -world track_world \
  -file ~/sim_track/urdf/robot_scaled_led2.urdf -name swarm_robot \
  -x 1.068 -y -1.052 -z 0.05 -Y 1.5708
```

**T4 - RViz**

```bash
ros2 launch ~/sim_track/scripts/viz.launch.py
```

Panel *Robot* dan *Status LED* di RViz akan berstatus Error (merah) sampai follower berjalan. Ini normal.

**T5 - Follower** (jalankan terakhir, setelah robot terlihat di depan balok biru besar)

```bash
python3 ~/sim_track/scripts/aruco_route_follower_v8.py --ros-args \
  -p route_csv:=$HOME/sim_track/worlds/route.csv \
  -p zones_json:=$HOME/sim_track/worlds/zones.json
```

Robot akan maju pelan sekitar 2 detik untuk kalibrasi, lalu mengikuti rute. Satu putaran memakan waktu sekitar 5 menit.

**Memeriksa sebelum T5** (opsional)

```bash
ros2 topic hz /overhead/image_raw        # frame rate kamera
ros2 topic echo /imu --once              # data IMU masuk
```

**Menghentikan robot**

```bash
ros2 topic pub --once /cmd_vel geometry_msgs/msg/Twist "{}"
```

**Mematikan semua proses**

```bash
pkill -f aruco_route_follower; pkill -f rviz_scene.py; pkill -f rviz2
pkill -f robot_state_publisher; pkill -f joint_state_publisher
pkill -f parameter_bridge; pkill -f "gz sim"
```

## Hasil

Pengujian dilakukan pada 28 November 2026.

**Arena dan robot di titik start**

![Arena Gazebo](docs/images/01-arena-gazebo.png)

**Log follower v8: marker terlihat 100% frame, deteksi 4–8 ms per frame**

![Log follower](docs/images/04-log-follower-v8.png)

**Robot menelusuri rute (jejak ungu di RViz)**

![Robot menelusuri rute](docs/images/05-robot-menelusuri-rute.png)

**Jejak penuh setelah satu putaran, robot berhenti di dekat dock**

![Jejak penuh](docs/images/06-jejak-penuh-akhir.png)

**Tangkapan otomatis di zona balok**

| Balok biru, LED biru (13.48.01, jarak 15,1 cm) | Balok hijau, LED hijau (13.48.16, jarak 12,8 cm) |
|---|---|
| ![LED biru](docs/images/07-led-biru.png) | ![LED hijau](docs/images/09-led-hijau.png) |

**Robot di dekat balok hijau (tampilan Gazebo)**

![Robot dekat balok hijau](docs/images/08-robot-dekat-balok-hijau.png)

**Ringkasan**

| Kriteria | Status |
|---|---|
| Marker terdeteksi stabil | Tercapai (100% frame pada cuplikan log) |
| Tidak berhenti akibat marker hilang | Tercapai pada cuplikan log yang terekam |
| LED biru dan hijau menyala | Tercapai |
| Tangkapan gambar otomatis | Tercapai (2 gambar) |
| Rute selesai dan berhenti di dekat dock | Tercapai (jejak satu putaran penuh) |
| Ketepatan docking dan akurasi penjejakan (numerik) | Belum diukur |

### Masalah yang ditemukan dan solusinya

**Marker tidak terbaca (versi v7).** Robot berhenti berulang kali dengan pesan `Marker hilang > 1.0 s`, padahal marker terlihat jelas di gambar kamera. Marker di gambar hanya sekitar 30 piksel dan sedikit miring, sehingga parameter detektor bawaan OpenCV gagal membacanya.

![Bukti marker hilang](docs/images/10-bukti-marker-hilang-v7.png)

Perbaikan di v8 (fungsi `_tune` pada `make_detector`):

```python
errorCorrectionRate = 1.0
perspectiveRemovePixelPerCell = 8
perspectiveRemoveIgnoredMarginPerCell = 0.2
```

| Metrik | v7 (detektor bawaan) | v8 (detektor disesuaikan) |
|---|---|---|
| Marker terlihat di frame | turun 79%, 27%, 0% | 100% pada cuplikan log |
| Waktu deteksi per frame | 31–176 ms | 4–8 ms |
| Frame rate kamera | 0,3 lalu 4,0–5,0 fps | 8,0–10,0 lalu 4,7–5,7 fps |

Pada uji offline dengan lima gambar bukti, detektor bawaan tidak menemukan marker sama sekali, sedangkan v8 membaca ID 0 pada kelimanya tanpa ID asing.

**RViz berstatus Error sebelum follower jalan.** Penyebabnya TF `map` ke `base_link` baru dikirim follower setelah marker pertama terdeteksi. Ini bukan kerusakan.

![Status error RViz](docs/images/11-rviz-status-error.png)

## Parameter Penting

Parameter dapat diubah lewat `--ros-args -p nama:=nilai`.

| Parameter | Nilai bawaan | Keterangan |
|---|---|---|
| `vmax` | 0,05 m/s | Kecepatan linear maksimum |
| `wmax` | 1,5 rad/s | Kecepatan sudut maksimum |
| `kw` | 2,0 | Gain kecepatan sudut |
| `lookahead` | 0,06 m | Jarak titik target di depan robot |
| `finish_tol` | 0,02 m | Toleransi titik akhir |
| `lost_timeout` | 1,0 s | Batas waktu marker hilang sebelum robot berhenti |
| `led_radius` | 0,20 m | Jarak dari pusat balok agar LED menyala |
| `marker_offset_x` | 0,023 m | Marker berada 2,3 cm di depan `base_link` |

## Troubleshooting

| Gejala | Penyebab | Perbaikan |
|---|---|---|
| Robot tidak terlihat atau mesh hilang | Path mesh di URDF belum disesuaikan | Jalankan `bash ~/sim_track/setup.sh` |
| `Waiting for service /world/track_world/create` | Gazebo (T1) belum jalan | Jalankan T1 dulu, tunggu jendela Gazebo muncul |
| Tidak ada gambar kamera | Bridge (T2) belum jalan | Cek `ros2 topic list` dan jalankan T2 |
| Robot tidak bergerak saat kalibrasi | Bridge belum jalan atau robot belum muncul | Pastikan T2 dan T3 sudah berhasil |
| `Marker hilang > 1.0 s` | Marker tak terbaca atau frame rate rendah | Pakai follower v8; cek `ros2 topic hz /overhead/image_raw` |
| Panel Robot di RViz merah | Follower belum jalan | Jalankan T5 |
| `cv2.aruco` tidak ditemukan | OpenCV tanpa modul contrib | `pip install opencv-contrib-python --break-system-packages` |
| Dua bridge berjalan | Terminal T2 terbuka ganda | Matikan salah satu dengan `Ctrl+C` |

## Keterbatasan dan Rencana Lanjutan

- Ketepatan docking dan akurasi penjejakan rute (cross-track error) belum diukur secara numerik.
- Frame rate kamera simulasi (sekitar 5–10 fps) masih di bawah target 15 fps karena Gazebo, RViz, dan follower berbagi satu komputer.
- Sistem bergantung pada satu kamera: bila marker tertutup, robot berhenti.
- Follower hanya mengirim perintah berhenti saat marker hilang, rute selesai, atau dihentikan manual. Untuk robot fisik diperlukan batas waktu `cmd_vel` pada firmware, E-stop fisik, dan batas arena (geofence).

**Menuju robot nyata**

| Bagian | Di simulasi | Di robot nyata |
|---|---|---|
| Gambar kamera | `/overhead/image_raw` dari Gazebo | Kamera fisik di atas arena dengan topik yang sama |
| Piksel ke meter | Rumus dari FOV dan tinggi kamera | Hitung ulang, lebih baik dengan homografi dari titik acuan terukur |
| `/cmd_vel` | Plugin DiffDrive Gazebo | Driver motor robot |
| `/imu` | Sensor IMU Gazebo | IMU fisik (remap topik) |
| LED | `gz service visual_config` | GPIO atau mikrokontroler |

## Laporan

Laporan lengkap (pendahuluan, landasan teori, perancangan, implementasi, pengujian, analisis masalah, dan kesimpulan):

- [PDF](docs/Laporan_Project-1_RET502_Rianda_Galang_Samudera.pdf)
- [Word (dapat diedit)](docs/Laporan_Project-1_RET502_Rianda_Galang_Samudera.docx)
