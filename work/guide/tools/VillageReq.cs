// 점보 마을 의뢰 표를 ov3(마을 오버레이, RAM 0x6AF200에 올라옴) 원본에서 읽는다.
// 구조: 공개 디컴파일 mh2-decomp(CC0) src/lobby/village_offers.c, offer_menu.c
//   gOfferNpcs      0x7E9410  8바이트 × 14: [u8 유형][u8 의뢰틀×4][u8][u16 NPC 번호]  (의뢰틀 앞 2개는 처음부터, 뒤 2개는 조건 21 = 풍상룡 토벌 뒤)
//   gOfferMilestones 0x7E94A0  16바이트 × 5 × 2(공방, 항구): [u32 필요 pt][u32 고정 납품 번호][u32 도달 플래그][u32 완료 플래그]
//   gRequestDefs    0x7E9540  0x1BA바이트 × 17: 아이템 9칸 × [u16 아이템, u16 개수1, u16 pt1, u16 개수2, u16 pt2], 제목 3 × 29, 본문 3 × 88
//   gStoryDeliveries 0x7E7010 0x82바이트 × 18: [u16 아이템, u16 개수] × 3, s16 pt, 제목 29, 본문 87
using System;
using System.Collections.Generic;
using System.Text;

public static class VillageReq
{
    const int Load = 0x6AF200;
    public class Npc { public int Kind; public int[] Defs = new int[4]; public int Id; }
    public class Slot { public int Item, C1, P1, C2, P2; }
    public class Def { public string[] Titles = new string[3]; public List<Slot> Items = new List<Slot>(); }
    public class Want { public int Item, Count; }
    public class Story { public string Title; public int Points; public List<Want> Wants = new List<Want>(); }

    static int U16(byte[] b, int o) { return b[o] | (b[o + 1] << 8); }
    static string Str(byte[] b, int o, int max)
    {
        int n = 0; while (n < max && b[o + n] != 0) n++;
        return Encoding.GetEncoding(932).GetString(b, o, n);
    }

    public static List<Npc> Npcs(byte[] ov)
    {
        var r = new List<Npc>();
        for (int i = 0; i < 14; i++) {
            int e = 0x7E9410 - Load + i * 8;
            var n = new Npc { Kind = ov[e], Id = U16(ov, e + 6) };
            for (int k = 0; k < 4; k++) n.Defs[k] = ov[e + 1 + k];
            r.Add(n);
        }
        return r;
    }

    // [0] = 공방 관계자, [1] = 항구 관계자. 각 5단계의 필요 pt(누적)
    public static int[][] Milestones(byte[] ov)
    {
        var r = new int[2][];
        for (int g = 0; g < 2; g++) {
            r[g] = new int[5];
            for (int k = 0; k < 5; k++) r[g][k] = BitConverter.ToInt32(ov, 0x7E94A0 - Load + g * 0x50 + k * 16);
        }
        return r;
    }

    public static List<Def> Defs(byte[] ov)
    {
        var r = new List<Def>();
        for (int d = 0; d < 17; d++) {
            int e = 0x7E9540 - Load + d * 0x1BA; var x = new Def();
            for (int t = 0; t < 3; t++) x.Titles[t] = Str(ov, e + 0x5A + t * 29, 29);
            for (int k = 0; k < 9; k++) {
                int s = e + k * 10; int id = U16(ov, s); if (id == 0) continue;
                x.Items.Add(new Slot { Item = id, C1 = U16(ov, s + 2), P1 = U16(ov, s + 4), C2 = U16(ov, s + 6), P2 = U16(ov, s + 8) });
            }
            r.Add(x);
        }
        return r;
    }

    public static List<Story> Stories(byte[] ov)
    {
        var r = new List<Story>();
        for (int d = 0; d < 18; d++) {
            int e = 0x7E7010 - Load + d * 0x82;
            var x = new Story { Points = (short)U16(ov, e + 12), Title = Str(ov, e + 14, 29) };
            for (int k = 0; k < 3; k++) { int id = U16(ov, e + k * 4); if (id != 0) x.Wants.Add(new Want { Item = id, Count = U16(ov, e + k * 4 + 2) }); }
            r.Add(x);
        }
        return r;
    }
}
