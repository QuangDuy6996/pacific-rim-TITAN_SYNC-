# Đối Chiếu Video & Đo Kích Thước Đấu Trường Phố (`PILOT_LIFT_CITY`)

## 1. Đối chiếu trực tiếp video trong `C:\Users\QUANG DUY\Downloads\`
| Video nguồn | Mốc thời gian quan sát trực tiếp | Quyết định thiết kế đưa vào Thượng Hải & New York |
|---|---|---|
| `1798594567699_...mp4` | `00:00–00:06`: Mái hai cánh mở rộng, luồng đèn xanh rọi thẳng từ bầu trời; `00:10`: trực thăng treo robot vượt mép nước vào phố đèn đêm | Mọi điểm đáp (`SH_Drop_SouthCanyon`, `SH_Drop_MidCross`, `SH_Drop_BundWaterfront`, `NY_Drop_GrandAve`, `NY_Drop_StaggeredMid`, `NY_Drop_Waterfront`) đều có **trục thông trời `R ≥ 34u`** (không có cầu vượt/mái che phía trên), giữ cầu vượt Thượng Hải ở `Z=-14` cách điểm đáp `> 60u`. |
| `1798512195709_...mp4` | `00:12–00:16`: Robot và Kaiju vật lộn ngay sát cầu dây văng & đường cao tốc trên cao, đèn cam/xe cộ sát ngang đầu gối, đèn pha xanh quét mưa đêm | Bổ sung **cầu vượt cao tốc Thượng Hải (`SH_Overpass_MainSpan`, gầm thoáng `38u`)**, mặt tiền cửa hàng sáng ấm & ô tô/cột đèn ở `X=±28..±35u` sát ngay chân robot tại điểm đáp `(0, 0, 47)`. |
| `1798440432239_...mp4` | `00:00–00:06`: Hai robot đi cạnh nhau trong góc máy tầm thấp-sau vai, thấy rõ chiều ngang vai và độ vung tay | Bảo đảm đại lộ trung tâm rộng **`76–80 studs`** mặt tiền-đến-mặt tiền (`64u` lòng đường) để Robot + Boss lớn nhất vẫn vượt qua nhau hai chiều mà không cảm giác trống rỗng. |
| `1798512195764_...mp4` & `1798512700363_...mp4` | Khung hình cận chiến tốc độ cao, bụi/nước bắn theo hướng va đập | Thiết lập phản ứng lực có hướng trong `CitySimulation.applyForceImpulse` (xe trượt/lật, cột đèn cong/gãy, kính vỡ và dân chạy sơ tán theo đúng vector lực). |

## 2. Bảng đo bề ngang thực tế Robot, Vũ khí & Boss lớn nhất (`TITAN_MASTER060/assets_local`, `SCALE = 27 / 79.299`)
| Thực thể | Rộng thân | Rộng gồm vũ khí | Cao | Dài/Sâu | Bán kính xoay |
|---|---:|---:|---:|---:|---:|
| Gipsy Danger (+ Chain Sword) | `13.78u` | `22.30u` | `27.02u` | `8.19u` | `14.0u` |
| **Striker Eureka (+ Twin Blades)** | `16.44u` | **`25.40u`** | `25.96u` | `10.04u` | `14.0u` |
| Atlas Destroyer (+ Shield) | `14.19u` | `22.00u` | `26.78u` | `7.29u` | `14.0u` |
| Hunter Vertigo (+ Cannon) | `15.53u` | `18.50u` | `25.36u` | `7.77u` | `14.0u` |
| Rig dự phòng (`Bastion MK IV`) | `18.00u` | `24.00u` | `25.50u` | `10.00u` | `14.0u` |
| Leatherback | `22.32u` | `26.00u` | `26.29u` | `23.91u` | `15.0u` |
| Otachi (xếp cánh mặt đất) | `26.00u` | `30.00u` | `24.95u` | `57.61u` | `16.0u` |
| **Leviathan Boss (`1.38× Otachi`)** | **`32.00u`** | **`34.00u`** | **`34.43u`** | `79.50u` | **`18.0u`** |

- **Ngưỡng hai bên vượt nhau:** `Striker (25.4u) + Leviathan Boss (32.0u) = 57.4u` → Đại lộ chính rộng **`76–80u`** (dư `18.6–22.6u` cho né ngang & vung vũ khí, đồng thời mặt tiền sát hai bên `X=±40u`).
- **Ngưỡng hai đường vòng (`WestLoop` / `EastLoop`):** rộng **`38u`** (`> 34u` Boss & `> 28u` đường kính xoay Robot), đảm bảo đi vòng tránh đống sập an toàn.
- **Ngưỡng gầm cầu vượt Thượng Hải:** **`38.0u`** (`> 34.43u` chiều cao Boss).
