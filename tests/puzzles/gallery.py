"""Local review sheet. Keeps original images and actual game frames unmodified."""
from html import escape
from pathlib import Path
import argparse
import base64
import mimetypes

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "assets/authoring"
CASES = {
    "A2":("修补红单",["campaign_mail_20261204/cutouts/zhou_ad.png"],"finish"),
    "S1":("袋里的漫画",["music_card_20261208/raccoon.webp","grandma_journal_20261205/gull_for_comic.jpg"],"boss"),
    "W":("封口查旧址",["campaign_mail_20261204/cutouts/war_closed.png"],"mid"),
    "H1":("查转递簿",["campaign_mail_20261204/ordinary_closed.png"],"mid"),
    "R1":("书店旧装订",["coastal_shop_interiors_20261206/bookstore.webp"],"mid"),
    "G1":("相册夹页",["grandma_photos_20261206/maya_photo.png"],"start"),
}

def picture(path, inline=False):
    title = escape(path.name)
    source = path.resolve().as_uri()
    if inline:
        data = base64.b64encode(path.read_bytes()).decode("ascii")
        source = f"data:{mimetypes.guess_type(path)[0]};base64,{data}"
    return f'<figure><a href="{path.resolve().as_uri()}"><img loading="lazy" src="{source}" alt="{title}"></a><figcaption>{title}</figcaption></figure>'

def build(zh, en, out):
    parts=['''<!doctype html><html lang="zh"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Dear Somewhere · 纸面与实物复核</title><style>
body{max-width:1360px;margin:auto;padding:3vw;background:#f7eedc;color:#372a21;font:17px/1.65 "Microsoft YaHei",sans-serif}
h1,h2{font-family:Georgia,"KaiTi",serif}h1{margin-bottom:0}h2{margin:3rem 0 .8rem;border-top:1px solid #aa8a65;padding-top:1rem}
nav a,summary{color:#205b50;font-weight:bold;margin-right:1.2em}summary{padding:1em 0;cursor:pointer}
section{display:grid;grid-template-columns:32% 66%;gap:2%;align-items:center}figure{margin:4px 0}img{width:100%;max-height:580px;object-fit:contain}aside img{max-height:310px}
figcaption{font:14px monospace;color:#65503f;overflow-wrap:anywhere}article{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,380px),1fr));gap:15px}summary:focus,a:focus{outline:3px solid #9a5424}
@media(max-width:700px){section{display:block}}</style>
<h1>Dear Somewhere</h1><p>左边是原始素材，右边是游戏实机截图。点图可查原尺寸，展开操作过程可逐步对照。画面来自隔离存档与模拟输入。</p><nav>''']
    for code,(title,_,_) in CASES.items():
        parts.append(f'<a href="#{code}">{title}</a>')
    parts.append("</nav>")
    for code,(title,files,key) in CASES.items():
        main = zh/f"zh-{code}-{key}.png"
        assert main.exists(),main
        parts.append(f'<h2 id="{code}">{title}</h2><section><aside>')
        parts.extend(picture(ART/name,True) for name in files)
        parts.append("</aside>"+picture(main,True)+"</section>")
        for folder,language in [(zh,'zh'),(en,'en')]:
            images=list(folder.glob(f"{language}-{code}-*.png"))
            assert any(p.name.endswith("-finish.png") for p in images),folder
            def order(path):
                return ({"entry":0,"start":1,"finish":3,"back":4}.get(path.stem.split("-")[2],2),path.stat().st_mtime)
            parts.append(f'<details><summary>{language.upper()} · {len(images)} 帧</summary><article>')
            parts.extend(picture(p) for p in sorted(images,key=order))
            parts.append("</article></details>")
    out.write_text("".join(parts)+"</html>",encoding="utf-8")
    print(out,out.stat().st_size)

if __name__ == "__main__":
    p=argparse.ArgumentParser()
    for arg in ["zh","en","output"]:p.add_argument(arg,type=Path)
    a=p.parse_args()
    build(a.zh,a.en,a.output)
