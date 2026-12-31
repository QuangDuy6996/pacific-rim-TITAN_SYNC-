# World 092-R1 • Claude bàn giao cho Codex

Nhánh `feature/gemini-world090`, worktree `TITAN_WORLD090`. Chưa gộp, chưa đẩy, chưa tải lên.

| | Bản cũ | Bản mới |
|---|---|---|
| Nguồn | `016bc0f` (HEAD `a90a75c`) | `d777466` |
| `build/TitanSync_World092_AutoQA.rbxlx` | SHA256 `07EBE704…B5852` | SHA256 `1aeed4fcfa9a16b3dd9cbe6c24a5d5c17e7e722c79fb4df573ee88860b8a939e` |

## Trạng thái
| Mã | Nguyên nhân | Cách sửa | Kết quả |
|---|---|---|---|
| F01 | Đo sai loại thời gian | Bản sửa của Gemini, giữ nguyên | Đạt CLI và Play |
| F02 | Bỏ qua vật chắn giữa đường | Bản sửa của Gemini, giữ nguyên | Đạt CLI và Play |
| F03 | Đếm district thay cho MeshPart | Bản sửa của Gemini, giữ nguyên | Đạt CLI và Play |
| F04 | Bài thử gọi Thượng Hải là "đường trống" dù còn SH_BundLamp_03/04 | Tách ba ca, xem dưới | 5/5 |
| F05 | Bảng QA hiện nguyên dòng log dài | `Probe.hudSummary` một dòng mỗi tuyến, log vẫn đủ | 0 nhãn bị cắt trong Play |
| **F06 mới, chưa sửa** | `WorldHongKong080.luau:384` dùng `Enum.Material.CorrugatedMetal`, không có trong Roblox | Ngoài phạm vi R1 | **Hồng Kông không dựng được trong Studio** |

**F04:** (C1) giữ nguyên đèn, xóa vạch: bề rộng 67,7u trước và sau, độ phủ 100→0%. (C2) đường thật sự trống: 72,0u, vẫn giữ điều kiện >=68. (C3) ngưỡng vật lý: 64,0u đạt, 63,5u không đạt. Ca D đã chạy.

**F05 làm thêm:** chữ tự co khi quá dài, bảng thu nhỏ khi khung nhìn dưới 984px, tắt gợi ý chat đè lên tiêu đề.

**F06:** khi lỗi, gốc `World_HongKong_VictoriaHarbour` còn sót trong Workspace. CLI không bắt được vì Enum giả nhận mọi tên. Đề xuất thay bằng `Enum.Material.CorrodedMetal`, và cho Enum giả từ chối tên lạ.

## Kiểm thử
**[SIMULATION / CLI]** `../kit/lune.exe run tests/<tên>.luau`: world091_pipeline_tdd 10/10, world091_cloud_129glb_suite 3/3, world091_corridor_qa_suite 5/5, world090_living_earth_suite 7/7, world092_display_manifest_budget_suite 7/7 (32 nền), world092_r1_fixes_suite 5/5. Hai suite 092 chạy lại sau khi xuất bản cuối. Bốn suite 090/091 chạy ở `483a714`; sau đó chỉ công cụ xuất thay đổi.

**[ROBLOX STUDIO PLAY]** bản sao cùng SHA256, cửa sổ riêng, Night/BALANCED, khung nhìn 687×396:
```text
WORLD092_AUTOQA_REPORT_START | build=d777466 | probe=0.9.2-R1
[STUDIO_PLAY_AUTOQA] NewYork (NY_TimesSquare_HeroCorridor) | FootGap=[-0.60..0.00u] Float=0 | RoadClear=70.9u(min@Z[-54..-42] src=PLAY_COLLIDERS_AND_CORRIDOR_PROPS pass=YES) Markings=4/4(100%) | ShoulderOcc=0% | FrameDt(N=187 dur=3.62s drop=2 p50=16.62ms p95=34.82ms max=114.52ms) Cb(p50=0.09ms p95=2.35ms) | Mem=2398.9->2408.1MB(d=+9.3) | Districts(7: CloudPBR=0 CloudNoPBR=0 Prev=7 FB=0 CLI=0 Err=0) Chunks(mnt=2/2 slots=2/2) MeshParts(scene=2 held=2 vis=2 hid=0 sync=OK | CloudPBR=0/0 CloudNoPBR=0/0 Prev=2/2) Vis=LOCAL_PREVIEW_VISIBLE
[STUDIO_PLAY_AUTOQA] Shanghai (SH_BundWaterfront_HeroCorridor) | FootGap=[-0.60..0.00u] Float=0 | RoadClear=67.7u(min@Z[-54..-42] src=PLAY_COLLIDERS_AND_CORRIDOR_PROPS pass=YES) Markings=3/3(100%) | ShoulderOcc=0% | FrameDt(N=200 dur=3.35s drop=2 p50=16.64ms p95=18.36ms max=56.17ms) Cb(p50=0.08ms p95=1.70ms) | Mem=2294.2->2294.9MB(d=+0.7) | Districts(6: CloudPBR=0 CloudNoPBR=0 Prev=6 FB=0 CLI=0 Err=0) Chunks(mnt=1/1 slots=1/2) MeshParts(scene=1 held=1 vis=1 hid=0 sync=OK | CloudPBR=0/0 CloudNoPBR=0/0 Prev=1/1) Vis=LOCAL_PREVIEW_VISIBLE
WORLD092_AUTOQA_REPORT_END | corridors=2(NewYork,Shanghai) | build=d777466
```
| Thao tác | MeshPart đếm trực tiếp trong `World_*` | HUD |
|---|---|---|
| Thượng Hải, tự động | hiện 1, ẩn 0 | khớp |
| PREVIEW_HIDDEN | hiện 0, ẩn 1 | khớp |
| FALLBACK_ONLY | 0 | khớp |
| Trở lại PREVIEW_VISIBLE, AUTO_BEST | hiện 1 | khớp |
| Sang New York | hiện 2 | khớp |
| Đổi NY↔SH 30 lần, 3 lượt | hiện 1, 1845 instance cả ba lượt | khớp |

- Ảnh: `AI_SHARED/checkpoints/CLAUDE_R1_SH_d777466.jpg`, `CLAUDE_R1_NY_d777466.jpg`. Ảnh New York chụp sau báo cáo, hồ sơ LITE.
- 17 MeshPart Codex từng đếm: 1 của bản đồ và 16 của nhân vật người chơi, lúc nhân vật đã xuất hiện.
- p50 ổn định 16,6–16,7 ms. p95 New York dao động 21–44 ms giữa các lượt, cửa sổ đo chỉ 2–4 giây.

## Chưa xác minh
- Khung nhìn 1066×634 như Codex đã dùng.
- Rò rỉ dài hạn, thiết bị yếu, mesh cloud. Vẫn **0 cloud, không FullPBR, 15 ZIP HOLD**.

## Hoàn tác
`git revert` từ `d777466` lùi về `5f60038`. Năm tệp dở nguyên gốc của Gemini: `AI_SHARED/checkpoints/CLAUDE_WORLD092_R1_BACKUP`, kèm SHA256.
