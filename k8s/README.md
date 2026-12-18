# SeaPedia Kubernetes Deployment, HPA, CI/CD & Monitoring Guide

Panduan lengkap menjalankan aplikasi **SeaPedia** di Kubernetes (Docker Desktop) beserta Autoscaling (HPA), CI/CD, dan Monitoring (Prometheus & Grafana).

---

## 1. Persiapan Awal (Pastikan Docker Compose Mati)
Agar port `3000` dan `8000` tidak bentrok dengan container Docker Compose lama:
```powershell
docker compose down
```

---

## 2. Deploy Aplikasi SeaPedia ke Kubernetes
Jalankan perintah berikut di terminal (dari root folder `d:\devops`):
```powershell
# 1. Pasang Metrics Server (Wajib untuk HPA)
.\k8s\setup-metrics-server.ps1

# 2. Deploy seluruh manifest SeaPedia (Namespace, Secrets, ConfigMap, Backend, Frontend, HPA)
kubectl apply -f k8s/
```

Cek status hingga semua pod berstatus `Running` dan `READY 1/1`:
```powershell
kubectl get all -n seapedia
```

### Akses Aplikasi:
- **Frontend Web:** http://localhost:3000
- **Backend API Docs:** http://localhost:8000/docs

---

## 3. Deploy Monitoring (Prometheus & Grafana)
Jalankan perintah berikut untuk memasang sistem monitoring:
```powershell
   kubectl apply -f k8s/monitoring/
```

Cek status pod monitoring hingga `Running`:
```powershell
kubectl get pods -n monitoring
```

### Akses Dashboard Monitoring:
- **Grafana Dashboard:** http://localhost:3001 (Login default: `admin` / `admin`)
  > Dashboard **"SeaPedia Kubernetes & HPA Monitoring"** sudah otomatis tersedia tanpa perlu import manual!
- **Prometheus UI:** http://localhost:9090

---

## 4. Demo High Availability (24 Jam Tanpa Gangguan)
Untuk membuktikan layanan tetap berjalan meskipun ada pod yang crash/mati:
1. Buka tab terminal lain dan jalankan pemantauan pod:
   ```powershell
   kubectl get pods -n seapedia -w
   ```
2. Hapus salah satu pod backend atau frontend:
   ```powershell
   kubectl delete pod -n seapedia <nama-pod-backend>
   ```
3. Akses http://localhost:3000 — web tetap berjalan normal, dan Kubernetes otomatis membuat pod pengganti dalam hitungan detik agar jumlah replika tetap 2.

---

## 5. Demo Horizontal Pod Autoscaler (HPA)
Untuk menguji penskalaan otomatis saat beban tinggi:
1. Pastikan Grafana (http://localhost:3001) terbuka di browser.
2. Jalankan skrip load test:
   ```powershell
   .\k8s\load-test.ps1
   ```
3. Amati output terminal: `TARGETS` CPU akan naik melewati `50%` dan kolom `REPLICAS` akan bertambah otomatis dari `2` menjadi `4` atau `6`.
4. Tekan `Ctrl+C` untuk menghentikan load test; setelah ~30 detik, jumlah pod akan otomatis turun kembali menjadi `2`.

---

## 6. Setup CI/CD Otomatis ke Kubernetes Lokal
Workflow [.github/workflows/ci-cd.yml](../.github/workflows/ci-cd.yml) sudah memiliki Stage 3 (`deploy-k8s`) yang menjalankan zero-downtime rolling update setiap kali ada `push` ke branch `main`.

Agar GitHub Actions dapat mengakses cluster Kubernetes di Docker Desktop laptop Anda:
1. Buka repositori GitHub Anda -> **Settings** -> **Actions** -> **Runners** -> **New self-hosted runner**.
2. Pilih **Windows**, lalu ikuti 3 langkah perintah download & konfigurasi yang diberikan GitHub di folder terpisah (misal `C:\actions-runner`).
3. Jalankan `.\run.cmd` di folder runner tersebut sebelum melakukan demo `git push`.
4. Saat ada perubahan kode yang di-push ke `main`, GitHub Actions akan:
   - Menjalankan unit test & TypeScript check (`verify`),
   - Build & push image Docker baru ke Docker Hub,
   - Menginstruksikan cluster Kubernetes melakukan **Rolling Update** tanpa downtime (`maxUnavailable: 0`).
