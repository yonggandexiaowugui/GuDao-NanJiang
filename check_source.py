"""Check names and their cited passages against the author's local reference.
This does not check who did what. Read the cited sections when changing story text.
"""
from pathlib import Path
import re
import sys

root = Path(__file__).resolve().parent
novel = Path(sys.argv[1]) if len(sys.argv) > 1 else root.parents[1] / "Assets" / "蛊真人_青茅山.txt"
raw = novel.read_text(encoding="utf-8-sig")
titles = list(re.finditer(r"(?m)^\s*第?[一二三四五六七八九十百零〇两0-9]+节[：:].*$", raw))
if len(titles) != 200:
    raise ValueError(f"Expected 199 sections and the opening of volume two, found {len(titles)}")
sections = {}
for i, header in enumerate(titles):
    part = raw[header.start():titles[i+1].start() if i+1<len(titles) else len(raw)]
    sections[i+1] = re.sub(r"\s+|─+ 第 \d+ 页 ─+", "", part)

cited = {
    1: ["五百年前", "明天", "开窍大典", "春秋蝉果真起作用了"], 2: ["光阴之河"], 13: ["一头酒虫", "花酒行者", "是酒虫！"],
    96: ["猪腹"], 161: ["遗藏", "锯齿金蜈"], 188: ["血湖墓地"],
    195: ["冰川", "缩小"], 196: ["春秋蝉", "又重生了"], 197: ["血颅蛊", "阴阳转身蛊"],
    4: ["月兰花", "地下河", "闲话不多说了，随我来吧"], 5: ["希望蛊", "压力"], 6: ["光膜", "二十七步", "四十三步"], 7: ["乙等资质"],
    8: ["月光蛊", "本命蛊", "白银盘子"], 10: ["两个尖端", "驱逐", "自然恢复", "元石"], 12: ["青竹酒", "两块元石", "小二，给我上坛青竹酒", "蛊师大人，您的酒"],
    14: ["白光", "酒虫", "方源", "花骨朵", "终于找到你了，花酒行者", "你动一下试试"],
    15: ["你是想要酒虫？我可以给你", "粉色长袍"], 16: ["留影存声蛊"],
    19: ["春秋蝉", "叶脉", "没有想到春秋蝉竟然跟随着我一起重生了"],
    22: ["草人傀儡", "十米", "青灰石", "野蔷薇"], 23: ["十片月兰花瓣", "每顿两片花瓣"], 24: ["拳脚", "木人傀儡"],
    39: ["知心草", "一斤只有两块元石"], 62: ["小光蛊", "铜皮蛊"],
    46: ["近百天", "影壁"], 47: ["打破影壁"], 60: ["第六天", "月光蛊"],
    71: ["巨石", "纹丝不动"], 79: ["玉皮蛊", "第二朵地藏花"], 100: ["白豕蛊", "白玉蛊"],
    114: ["月芒蛊", "四成四", "头槌"], 115: ["隐身", "偷袭"],
    116: ["隐石蛊", "上衣", "左侧", "月刃", "石猴新王"], 122: ["石柱"], 129: ["幼鹿", "锯齿金蜈", "重新关上了石门"],
    162: ["天蓬蛊", "春秋蝉", "锯齿金蜈", "四成二", "抓住这金蜈的头部", "死路", "左道", "天元宝莲"],
    63: ["令月刃攻击更强", "地藏花蛊", "白豕蛊"], 72: ["每一颗野猪牙能换取十块元石"], 81: ["擂台战"], 86: ["方源获得第一"],
    94: ["病蛇小组", "野猪王", "蛛网", "腐血草蛊", "华欣"], 95: ["红岩蟒", "电狼群", "玉皮蛊", "刀鳞网", "黄色的毒云", "五分钟之后"],
    106: ["一只月光蛊，两只小光蛊", "三倍", "月痕蛊", "痕石蛊", "二十米远"],
    121: ["两只酒虫", "黄金蜜酒", "白粮液", "杨梅酒", "苦贝酒", "四味酒虫"],
    127: ["一颗电狼眼珠兑换十点战功"], 149: ["豪电狼", "百狼王", "狼牙中电流激闪", "左闪右躲"],
    134: ["闪出一条通道", "直直地冲撞过来"], 135: ["狼群溃散奔逃"],
    128: ["地听肉耳草", "金蜈洞中杀身祸，可用地听避凶灾"],
    150: ["三大战团", "两只炸雷蛊", "雷翼蛊", "雷啸蛊", "东大门"],
    152: ["四只狂电狼已经被先后消灭"],
    163: ["雷冠头狼", "八片半"], 168: ["狡电狈", "误解", "雷盾蛊", "天蓬蛊", "地听肉耳草"],
    164: ["邀月蛊", "雷光护甲", "狂暴蛊", "风索蛊", "泥沼蛊", "铁链蛇"],
    165: ["血滴子", "拔腿飞奔"], 167: ["冰刃风暴", "第四头"],
    169: ["电眼蛊", "东南方有个缺口"], 170: ["铁血冷", "击退"],
    182: ["血湖墓地", "天元宝莲入手"],
    190: ["三族大比武"], 191: ["铁喙飞鹤"], 194: ["血幕天华蛊", "隔绝"],
    198: ["血罩彻底消失", "冰川升腾"], 199: ["阴阳转身蛊中的阴蛊", "天鹤上人", "中洲"],
    200: ["黄龙江上竹筏倾", "方源和白凝冰二人", "碧青竹筏"],
}
errors = []
for n, terms in cited.items():
    for term in terms:
        if term not in sections[n]:
            errors.append(f"{n}: {term}")
for path in (root / "data").glob("*.tres"):
    title = re.search(r'^title = "([^"]+)"',path.read_text(encoding="utf-8-sig"),re.M)
    if title and not any(title[1] in text for text in sections.values()):
        errors.append(f"Unknown item {path.name}: {title[1]}")
for folder, suffix in [("scripts","*.gd"),("scenes","*.tscn"),("data","*.tres")]:
    for path in (root / folder).glob(suffix):
        text = path.read_text(encoding="utf-8-sig")
        for term in ["虎力蛊","炽心蛊","凝露蛊","缚藤蛊","回春蛊","青玉印","赤玉印","山野酒坊","青竹岭"]:
            if term in text:
                errors.append(f"Retired term {path.name}: {term}")
if errors:
    raise SystemExit("\n".join(errors))
print(f"PASS {len(cited)} section references, Gu resource titles and retired content checks")

