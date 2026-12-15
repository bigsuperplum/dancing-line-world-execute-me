"""Generate a compact subset of MiSans-Normal.ttf covering every character used in the project.

Keeps #Template/[Resources]/MiSans-Normal.ttf intact and outputs
Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf for runtime use (~250 KB vs 7.8 MB).
"""

from __future__ import annotations

import pathlib
import sys
from fontTools.subset import Options, Subsetter, load_font, save_font


ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC_FONT = ROOT / "#Template" / "[Resources]" / "MiSans-Normal.ttf"
OUT_FONT = ROOT / "Levels" / "WorldExecuteMe" / "fonts" / "MiSans-Subset.ttf"

SCAN_DIRS = [
    ROOT / "Levels" / "WorldExecuteMe",
    ROOT / "#Template",
    ROOT / "web",
]
SCAN_EXTS = {".gd", ".tscn", ".tres", ".html", ".cfg"}
SCAN_JSONS = {
    "song_story.json",
    "art_direction.json",
    "mv_direction.json",
    "lyric_cues.json",
    "song_cues.json",
}

# Common fallback UI/status characters so dynamic messages or numbers never tofu
EXTRA_COMMON_TEXT = (
    "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
    "的一是不了人我在有他这为之大来以个中上们到说国和地也子时道出而要于就下得可你年生"
    "自会那后能对着事其里所去行过家十用发天如然作方成者多日都三小军二无同么经法当起"
    "与好看学进种将还分此心前面又定见只主没公从"
    "开关高低中极流畅均衡高清原画阴影后处理抗锯齿音量延迟校准暂停继续重试退出返回开始"
    "自动通关横竖屏演示模式谱面编辑章节加载资源初始化着色器错误警告提示完成复活检查点"
    "收集钻石皇冠进度百分比速度时间秒毫秒点击屏幕空格转向切换显示隐藏开启关闭已未成功失败"
    "·•—–…「」『』【】（）《》〈〉、。，；：？！“”‘’％＋－×÷＝≠≤≥±∞√πθ°′″◆◇●○■□▲△▶◀★☆✓✕→←↑↓"
    "āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜĀÁǍÀĒÉĚÈĪÍǏÌŌÓǑÒŪÚǓÙ"
)


def collect_codepoints() -> set[int]:
    cps: set[int] = set()

    # Guaranteed symbol & Latin ranges
    for lo, hi in (
        (0x0020, 0x007E),  # Printable ASCII
        (0x00A0, 0x00FF),  # Latin-1 Supplement
        (0x0100, 0x017F),  # Latin Extended-A
        (0x0370, 0x03FF),  # Greek (theta, pi, etc.)
        (0x2000, 0x206F),  # General Punctuation
        (0x2070, 0x209F),  # Superscripts & Subscripts
        (0x2100, 0x23FF),  # Letterlike, Arrows, Math Operators, Misc Technical
        (0x2500, 0x26FF),  # Box Drawing, Geometric Shapes, Misc Symbols
        (0x3000, 0x303F),  # CJK Symbols and Punctuation
        (0xFF00, 0xFFEF),  # Halfwidth and Fullwidth Forms
    ):
        cps.update(range(lo, hi + 1))

    for ch in EXTRA_COMMON_TEXT:
        cps.add(ord(ch))

    # Extract EVERY codepoint present in project source scripts, scenes, and runtime JSONs
    for base in SCAN_DIRS:
        if not base.exists():
            continue
        for p in base.rglob("*"):
            if not p.is_file():
                continue
            if p.suffix == ".json":
                if p.name not in SCAN_JSONS:
                    continue
            elif p.suffix not in SCAN_EXTS:
                continue
            try:
                text = p.read_text(encoding="utf-8", errors="ignore")
            except OSError:
                continue
            for ch in text:
                cp = ord(ch)
                if cp >= 0x20:
                    cps.add(cp)

    return cps


def build_subset() -> None:
    if not SRC_FONT.exists():
        raise FileNotFoundError(f"Source font not found: {SRC_FONT}")

    cps = collect_codepoints()
    font = load_font(str(SRC_FONT), Options())
    src_cmap = set(font.getBestCmap().keys())
    wanted = cps & src_cmap

    options = Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.name_legacy = True
    options.name_languages = ["*"]
    options.hinting = True
    options.desubroutinize = False
    options.drop_tables += ["DSIG"]

    subsetter = Subsetter(options=options)
    subsetter.populate(unicodes=sorted(wanted))
    subsetter.subset(font)

    OUT_FONT.parent.mkdir(parents=True, exist_ok=True)
    save_font(font, str(OUT_FONT), options)
    font.close()

    # Verify every single wanted codepoint is present in the output font
    verify = load_font(str(OUT_FONT), Options())
    out_cmap = set(verify.getBestCmap().keys())
    verify.close()
    missing = wanted - out_cmap
    if missing:
        raise RuntimeError(f"Subset font missing {len(missing)} expected codepoints!")

    src_kb = SRC_FONT.stat().st_size / 1024.0
    out_kb = OUT_FONT.stat().st_size / 1024.0
    print(
        f"FONT_SUBSET_OK src={src_kb:.1f}KB out={out_kb:.1f}KB "
        f"glyphs={len(out_cmap)} (reduction={(1.0 - out_kb / src_kb) * 100.0:.1f}%) path={OUT_FONT}"
    )


if __name__ == "__main__":
    try:
        build_subset()
    except Exception as exc:
        print(f"FONT_SUBSET_ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
