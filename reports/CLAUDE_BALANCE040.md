# Claude • Alpha 0.4.0 • Cân bằng và tiến trình
Bot mô phỏng, không phải dữ liệu người chơi. Chạy lại: `luau tests/claude_balance040.luau -a <kinds|tiers|frames|modes|seats|squads|routes> [seeds]`.
Trước là 14bfdd3, sau là bản hiện tại, cùng bot và seed. Chênh vài phần trăm nằm trong nhiễu.

## Tám kiểu người chơi (Cảng Đêm, Thường, 12 trận mỗi dòng)
| Bot | Thắng | Giây trước → sau | HP mất trước → sau |
|---|---|---|---|
| Mới | 12 → 12 | 960 → 986 | 2302 → 2367 |
| Thường | 12 → 12 | 717 → 693 | 967 → 916 |
| Giỏi | 12 → 12 | 533 → 513 | 334 → 307 |
| Tối ưu | 12 → 12 | 522 → 495 | 292 → 281 |
| Trễ 200 ms | 12 → 12 | 738 → 733 | 1071 → 1118 |
| Hay hụt 40% | 12 → 12 | 957 → 961 | 1276 → 1289 |
| Thiên thủ | 11 → 11 | 1088 → 1074 | 641 → 589 |
| Thiên công | 12 → 12 | 570 → 566 | 1659 → 1609 |

## Độ khó (thắng trên 12)
| Mức | Mới | Thường | Giỏi | Tối ưu |
|---|---|---|---|---|
| Khó | 9 → 10 | 12 → 12 | 12 → 12 | 12 → 12 |
| Ác mộng | 0 → 0 | 12 → 12 | 12 → 12 | 12 → 12 |

## Khung máy (hiện tại, giây trung vị và thắng khi khó)
| Khung | Thường | Giỏi | Mới ở mức Khó | Thiên công ở Ác mộng |
|---|---|---|---|---|
| Vanguard | 685 | 482 | 9/12 | 0/12 |
| Striker | 503 | 387 | 4/12 | 0/12 |
| Bastion | 698 | 493 | 12/12 | 5/12 |
| Meridian | 758 | 534 | 8/12 | 0/12 |
| Halo | 784 | 541 | 5/12 | 2/12 |
| Anchor | 739 | 515 | 10/12 | 0/12 |

Striker mạnh nhưng dễ vỡ, nên không chỉnh. Bastion an toàn nhất.

## Sát thương mỗi giây lên quái đứng yên
| Cách đánh | Vanguard | Striker | Bastion |
|---|---|---|---|
| Một nút | 40 | 51 | 36 |
| Chuỗi ba đòn (trước) | 40 | 52 | 37 |
| Chuỗi ba đòn (sau) | 43 | 57 | 40 |
| Ghìm rồi kết liễu | 45 | 56 | 42 |
| Chỉ pháo | 19 | 26 | 19 |

Đòn kết đã quét 1,35 / 1,5 / 1,65 / 1,8. Chọn 1,65 vì chuỗi có giá trị mà bot giỏi chỉ nhanh hơn khoảng 5%.
Ghì chân khi lấy đà đã quét 0 / 0,2 / 0,35 / 0,5 / 1, mỗi mức 216 trận. Mức 1 dồn quái về lõi cảng, làm trượt ba bộ thử cũ. Chọn 0,35.

## Ghế, đội, nhánh
- Dual so với Solo: mới 1033 / 986, thường 755 / 693, giỏi 521 / 513 giây.
- Đội 1 / 2 / 3 / 4 máy, bot thường: 693 / 576 / 510 / 487 giây, đều thắng.
- Rail nhanh hơn Pump 7–12%, tỷ lệ thắng và thưởng như nhau. Bot không đi hồi máu ở trạm bơm nên giá trị của Pump bị đánh giá thấp.

## Elimination
540 giây: người mới 10/18, hay hụt 10/18, thiên thủ 3/18, đều thua vì hết giờ. Bỏ giới hạn: 18/18, p90 lần lượt 575 / 592 / 656 giây. Chọn 660. Ở mức Khó, p90 của người mới là 668 giây nên vẫn có người hết giờ.

## Lương mỗi giờ (mức Thường, gồm 20 giây giữa trận)
| Nhiệm vụ | Mới CR • lượt rút | Thường | Giỏi |
|---|---|---|---|
| Cảng Đêm | 541 • 3,6 | 743 • 5,0 | 1049 • 7,0 |
| Elimination | 1049 • 6,6 | 1414 • 9,0 | 1971 • 12,3 |
| **Survival** | **1645 • 10,3** | **1645 • 10,3** | **1645 • 10,3** |
| Năm nhiệm vụ còn lại | 549–596 • 3,5–3,8 | 725–822 • 4,3–5,1 | 1053–1139 • 6,8–7,1 |

- Survival trả gấp ba Cảng Đêm cho người mới. tools/economy.py chưa tính số trận mỗi giờ khác nhau theo nhiệm vụ.
- Ác mộng gần như không trả hơn mức Thường theo giờ, nên khó thu hút.
- Đứng yên giữ khiên ở Survival vẫn thua (giây 314, lõi cảng), nên treo máy hoàn toàn không ăn.
- Gợi ý cho Codex, chưa làm: trả Survival theo số đợt đã qua, hoặc nâng mốc tiếp viện từ 330 lên 600 giây.
- Tôi không đổi CR, phế liệu, tỷ lệ rút hay trần thưởng. Biên nhận trùng, kho đầy và giá trị sai đã có tests/ledger, record, trade và claude_dual040.
