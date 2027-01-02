# Alat ukur bot (dari sesi PR 34 dan 35)

Tempatkan di `tools/dev/measure/` dan ganti jalur `/tmp/...` di skrip.

- `match.sh` + `sumup.py`: kesulitan, memakai `tools/dev/shots/match.gd` yang sudah ada di repo. Hasil: kill/mati pemain buatan.
- `eyes_measure.gd` (`eyes.sh` + `eyesum.py`): putaran 360 derajat, waktu scoping, jalan buntu, granat yang mengenai rekan, duel lawan 1, 2, dan 3.
- `why_measure.gd` (`why2.sh` + `why2.py`): keadaan bot saat pemain buatan mulai membidiknya (melihat, tahu, arah mata) dan saat ia mati.

Variabel: LEVEL, SEED, MUCH (menit). Skrip menyalin berkas .gd ke `game/` lalu menghapusnya lagi, jadi pakai salinan repo atau pastikan tidak ikut commit.
