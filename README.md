# AIOZ Stream Skill for OpenClaw/Clawbot

Tài liệu này hướng dẫn chi tiết cách để OpenClaw (hoặc Clawbot) chạy được skill này khi bạn đã host hệ thống thành công.

---

## 1) Mục tiêu và kiến trúc

Skill này là một thư mục chứa:

- `SKILL.md`: mô tả intent + cách agent nên route sang script nào
- `_meta.json`: metadata phát hành (owner, slug, version, publish time)
- `scripts/*.sh`: lệnh thực thi thực tế gọi AIOZ Stream API
- `references/*`: tài liệu tham khảo API

OpenClaw/Clawbot sẽ:

1. Quét thư mục skill
2. Đọc `SKILL.md` để hiểu khi nào dùng skill
3. Dùng script trong `scripts/` để thực thi tác vụ

---

## 2) Điều kiện tiên quyết

### Trên máy host

- Docker + Docker Compose
- Repo skill đã có sẵn mã nguồn

### Trong container OpenClaw

Theo `SKILL.md`, cần đủ binary:

- `bash`
- `curl`
- `jq`
- `md5sum`

Nếu thiếu, script sẽ lỗi khi chạy.

---

## 3) Cấu trúc thư mục chuẩn của skill

```text
Clawbot-skill-AIOZ-stream/
├─ _meta.json
├─ SKILL.md
├─ README.md
├─ references/
│  └─ api_reference.md
└─ scripts/
   ├─ upload_video_file.sh
   ├─ get_video_url_by_name.sh
   ├─ get_video_list.sh
   ├─ get_usage_data.sh
   ├─ get_total_media.sh
   ├─ get_media_list.sh
   ├─ get_breakdown_metric.sh
   ├─ get_balance.sh
   ├─ get_aggregate_metric.sh
   ├─ create_livestream_key.sh
   └─ analytic_data.sh
```

---

## 4) Tạo và hiểu `_meta.json`

## 4.1 Mẫu chuẩn

```json
{
  "ownerId": "kn7epmnjc00p00p37zy9et8pyn80kzy0",
  "slug": "audio-upload-aioz-stream",
  "version": "1.0.1",
  "publishedAt": 1770626756136
}
```

## 4.2 Ý nghĩa từng trường

- `ownerId`
  - Là ID chủ sở hữu skill trên OpenClaw.
  - Lấy từ dashboard/profile OpenClaw hoặc giữ nguyên từ skill đã publish thành công trước đó.

- `slug`
  - Định danh duy nhất của skill trong namespace owner.
  - Dùng `kebab-case`, ví dụ: `audio-upload-aioz-stream`.
  - Không nên đổi thường xuyên (đổi slug thường bị coi như skill mới).

- `version`
  - Phiên bản semantic: `major.minor.patch`.
  - Mỗi lần phát hành bản mới phải tăng version.

- `publishedAt`
  - Unix timestamp mili-giây tại lúc publish.
  - Có thể tạo bằng:
    - Linux/macOS: `date +%s000`
    - Node: `node -e "console.log(Date.now())"`

## 4.3 Quy tắc tăng version

- Sửa nhỏ/tài liệu: tăng patch (`1.0.1 -> 1.0.2`)
- Thêm tính năng: tăng minor (`1.0.1 -> 1.1.0`)
- Breaking change: tăng major (`1.0.1 -> 2.0.0`)

---

## 5) Cấu hình Docker để OpenClaw thấy skill

Với `docker-compose.yml` hiện tại của bạn, OpenClaw dùng 2 service:

- `openclaw-gateway` (điểm vào chính, có log health/load)
- `openclaw-cli` (nơi agent thao tác workspace)

Và cả 2 service đều mount workspace từ biến:

- `OPENCLAW_WORKSPACE_DIR` -> `/home/node/.openclaw/workspace`

Nghĩa là để OpenClaw đọc skill, chỉ cần đảm bảo skill nằm trong thư mục được gán cho `OPENCLAW_WORKSPACE_DIR`.

### 5.1 Thiết lập `.env` đúng cho compose hiện tại

Tạo/cập nhật file `.env` cùng cấp `docker-compose.yml`:

```env
OPENCLAW_CONFIG_DIR=D:/AIOZ/OpenClaw/.openclaw
OPENCLAW_WORKSPACE_DIR=D:/AIOZ/OpenClaw/Clawbot-skill-AIOZ-stream
OPENCLAW_GATEWAY_PORT=18789
OPENCLAW_BRIDGE_PORT=18790
OPENCLAW_TZ=UTC
```

Giải thích nhanh:

- `OPENCLAW_WORKSPACE_DIR`: thư mục trên host chứa `SKILL.md`, `_meta.json`, `scripts/`
- `OPENCLAW_CONFIG_DIR`: nơi OpenClaw lưu cấu hình/runtime

### 5.2 Kiểm tra file compose đã map đúng chưa

Trong compose của bạn đã có các dòng quan trọng (ở cả `openclaw-gateway` và `openclaw-cli`):

```yaml
volumes:
  - ${OPENCLAW_CONFIG_DIR}:/home/node/.openclaw
  - ${OPENCLAW_WORKSPACE_DIR}:/home/node/.openclaw/workspace
```

Nếu 2 dòng này còn giữ nguyên thì thường không cần sửa thêm `docker-compose.yml`.

### 5.3 Recreate container để nạp bản skill mới

```bash
docker compose up -d --force-recreate
```

### 5.4 Xác nhận skill đã xuất hiện trong container

```bash
docker compose exec openclaw-cli ls -la /home/node/.openclaw/workspace
docker compose exec openclaw-cli ls -la /home/node/.openclaw/workspace/scripts
```

Kỳ vọng:

- Thấy `SKILL.md`
- Thấy `_meta.json`
- Thấy đầy đủ scripts

### 5.5 Xem log để xác nhận OpenClaw hoạt động bình thường

```bash
docker compose logs -f openclaw-gateway
```

Và khi cần debug agent/runtime:

```bash
docker compose logs -f openclaw-cli
```

Tìm các dấu hiệu:

- Không có lỗi parse `SKILL.md` / `_meta.json`
- Không có lỗi mount workspace
- Không có lỗi thiếu binary

---

## 6) Đảm bảo script chạy được trong container

Nếu vào container kiểm tra nhanh:

```bash
docker compose exec openclaw-cli sh
which bash
which curl
which jq
which md5sum
```

Nếu thiếu `jq`/`curl`/`md5sum`, bạn cần build image riêng có cài các package cần thiết.

---

## 7) Quy trình publish/update skill từng bước

1. Sửa `SKILL.md`, `scripts/*`, `references/*` theo nhu cầu.
2. Tăng `version` trong `_meta.json`.
3. Cập nhật `publishedAt` mới.
4. Commit + push code.
5. Recreate/restart OpenClaw container.
6. Mở log để xác nhận skill đã reload bản mới.
7. Test prompt thực tế trên OpenClaw/Clawbot.

Ví dụ lệnh release cơ bản:

```bash
git add .
git commit -m "chore(skill): bump version and update docs"
git push origin master
```

---

## 8) Test skill sau khi nạp

Dùng các prompt kiểm thử theo từng nhóm chức năng:

- Upload video:
  - "upload video lên AIOZ Stream"
- Analytics:
  - "lấy usage data từ ... đến ..."
  - "lấy aggregate metric video từ dd/mm/yyyy đến dd/mm/yyyy"
- Media/Livestream:
  - "tạo livestream key tên ..."
  - "lấy balance"

Kỳ vọng:

- Agent chọn đúng script theo `SKILL.md`
- Script nhận đủ tham số bắt buộc
- Trả về JSON/summary hợp lệ

---

## 9) Mapping nhanh: intent -> script

- Upload file/URL video -> `scripts/upload_video_file.sh`
- Tìm media theo tên -> `scripts/get_video_url_by_name.sh`
- Danh sách media -> `scripts/get_video_list.sh` / `scripts/get_media_list.sh`
- Tổng media + filter -> `scripts/get_total_media.sh`
- Usage data -> `scripts/get_usage_data.sh`
- Aggregate analytics -> `scripts/get_aggregate_metric.sh`
- Breakdown analytics -> `scripts/get_breakdown_metric.sh`
- Full analytics report -> `scripts/analytic_data.sh`
- Tạo livestream key -> `scripts/create_livestream_key.sh`
- Lấy balance -> `scripts/get_balance.sh`

---

## 10) Các lỗi thường gặp và cách xử lý

### Lỗi 1: OpenClaw không thấy skill

- Sai mount path
- Sai biến môi trường thư mục skill
- `SKILL.md` hoặc `_meta.json` lỗi format

Cách xử lý:

- Kiểm tra `docker compose config`
- Kiểm tra log container
- Validate JSON/YAML/Markdown

### Lỗi 2: Đã sửa skill nhưng OpenClaw vẫn chạy bản cũ

- Chưa tăng `version`
- Chưa cập nhật `publishedAt`
- Chưa restart/recreate container

### Lỗi 3: Script chạy lỗi command not found

- Thiếu `curl`/`jq`/`md5sum`

### Lỗi 4: AIOZ API trả 401

- Sai `stream-public-key` hoặc `stream-secret-key`

### Lỗi 5: Upload xong chưa có URL phát

- Video còn trạng thái `transcoding`
- Đợi thêm rồi gọi lại lấy detail

---

## 11) Checklist trước khi release

- [ ] `SKILL.md` mô tả đúng tham số script hiện tại
- [ ] `_meta.json` đã tăng `version`
- [ ] `_meta.json` đã cập nhật `publishedAt`
- [ ] `scripts/*.sh` có Usage đúng
- [ ] Container có đủ binary yêu cầu
- [ ] Đã test ít nhất 1 prompt cho mỗi nhóm chức năng

---

## 12) Ghi chú cho skill hiện tại

- Skill name: `aioz-stream-toolkit`
- Slug hiện tại: `audio-upload-aioz-stream`
- Owner hiện tại: `kn7epmnjc00p00p37zy9et8pyn80kzy0`

Khi bạn chỉ cập nhật behavior/documentation, khuyến nghị tăng patch version mỗi lần publish.
