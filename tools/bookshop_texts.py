"""Prepare historical text editions from pinned, locally archived source files.
Usage: python tools/bookshop_texts.py PATH_TO_ARCHIVE
Numbered .txt files are UTF-8 plain text from the Gutenberg mirror catalog,
named by ebook number. Three .zip files are Standard Ebooks git archives. Three extraNNN.txt
files contain extracted plain text with sidecar .json provenance.
See the edition ledger for titles, exact URLs, versions, hashes and limits.
"""
from pathlib import Path
import hashlib, json, re, sys, zipfile
from xml.etree import ElementTree as ET

archive=Path(sys.argv[1])
out=Path("assets/bookshop/library")
out.mkdir(exist_ok=True,parents=True)
ledger=Path("design/bookshop/rights_manifest.json")
entries=json.loads(ledger.read_text("utf-8"))
def digest(data):
    return hashlib.sha256(data).hexdigest()
def raw(k):
    s=(archive/(str(k)+".txt")).read_text(encoding="utf-8-sig")
    return re.split(r"(?im)^\*\*\* END OF.*",re.split(r"(?im)^\*\*\* START OF.*",s,1)[-1],1)[0].strip()

def anthology(id,k):
    s=raw(k)
    if id=="097":
        # The transcriber's aside is between the preface and Series I.
        a=s.index("TRANSCRIBER'S NOTE")
        b=s.index("This is my letter to the world,",a)
        assert s[a:b].rstrip().endswith("---JT")
        return s[:a]+s[b:]
    if id=="003":return s[34247:].replace("Chapter I.]","Chapter I.").split("CHISWICK PRESS:")[0].rstrip()+"\n\nTHE END"
    if id=="007":
        # The scan doubles a hard wrap and triples paragraph breaks.
        starts=[51,4014,5435,12444,14771,20712,27707,31688,37657,68223,71430,78810,84583,88646,93219]
        parts=[]
        for a,z in zip(starts,starts[1:]+[len(s)]):
            part=re.split(r"(?m)^ +□?注釋",s[a:z])[0].strip()
            title,body=part.split("\n",1)
            body=re.sub(r"[ヾゝゞ々ぁ-ゖ]","",body)
            body="\n".join("".join(p.split()) for p in re.split(r"\n{3,}",body.strip()))
            parts.append(title.strip()+"\n"+body)
        return "\n".join(parts[j] for j in [0,2,6,7,13,1,12,11,5,8,4,14,9,3,10]).replace("﹝弓京﹞","弶").replace("﹝口皇﹞","喤").replace("己逝","已逝")
    if id=="019":return s[s.index("TABLE OF CONTENTS"):]
    if id=="074":return s[s.index("_Max und Moritz_"):]
    if id=="011":return s[s.index("PERSONS OF THE DIALOGUE",300):]
    if id=="058":return s.split("[Transcriber")[0]
    if id=="100":return s.split("Typographical errors corrected by")[0]
    if id=="012":return s[:583557].replace("and\n\nON THE DUTY OF CIVIL DISOBEDIENCE","").replace(" ON THE DUTY OF CIVIL DISOBEDIENCE","")
    if id=="017":return re.sub(r"\[\d+\]","",s[17574:s.index("Footnotes",58500)])
    if id=="022":return s[1507:134636]
    if id=="024":return s[s.index("Mrs. Dalloway said she would buy"):]
    if id=="028":return s[155784:]
    if id=="031":return s[555311:s.index("{320}",610000)]
    if id=="032":return s[238340:251142]
    if id=="033":return s[302356:389848]
    if id=="035":return s[418320:448487]
    if id=="039":return s[470:280671]
    if id=="041":return s[168:]
    if id=="049":return s[s.index("[Illustration]"):396524]
    if id=="054":return s[835889:s.index("XXXIII.",888000)]
    if id=="062":return s[188769:s.index("FOUR BEASTS IN ONE",200000)]+s[290555:504107]+raw(2148)[764:45390]
    if id=="066":return s[:s.index("The Antique Library",245500)]
    if id=="093":
        body=s[s.index("\n一\n"):s.index("End of Project")].strip()
        # Keep the author's 64 sections, omit editorial commentary.
        spans=re.split(r"(?m)^([一二三四五六七八九十]{1,2})\n",body)
        assert len(spans)==129
        return "\n".join(t+"\n"+re.sub(r"（[０-９]+）","",v.split("\n\n（１）")[0].strip().replace("\n","")) for t,v in zip(spans[1::2],spans[2::2]))
    if id=="099":return s[3475:s.index("[End of original text.]")]
    return s

def tidy(id,s):
    s=re.sub(r"(?is)^Produced by .*?\n\s*\n","",s)
    s=re.sub(r"(?is)^\[Transcriber.*?\]","",s)
    s=re.split(r"(?im)^[ \t]*(?:End of (?:the )?Project Gutenberg|Transcriber[’']?s? (?:Note|correction)|Nota del Trascrittore)",s)[0]
    s=re.sub(r"(?is)\[(?:picture:|illustration|cover illustration|image:).*?\]","",s)
    s=re.sub(r"(?im)^Note: See also .*ebook.*|^cover$|^[-=_]{8,}$","",s)
    s=s.replace("_","").replace("\ufeff","").replace("\u00ad","").replace("\u00a0"," ").replace("\u200b","")
    s=re.sub(r"[ \t]+"," ",s).strip()
    if id in ["007","093"]:return s
    body=[]
    for p in re.split(r"\n *\n(?:\s*\n)*",s):
        lines=[v.strip() for v in p.splitlines() if v.strip()]
        if not lines:continue
        if id in ["008","014","093"]:
            para=""
            for v in lines:
                if para and (len(para.split("\n")[-1])<12 or para.endswith(("。","？","！」","。」","！"))):para+="\n"
                para+=v
            body.append(para)
        elif id in ["028","029","074","083","097","098","099"] or max(map(len,lines))<51:
            body.extend(lines)
        else:body.append(" ".join(lines))
    return "\n".join(body).strip()

def standard(path):
    z=zipfile.ZipFile(path)
    prefix=next(p for p in z.namelist() if p.endswith("/src/epub/content.opf"))[:-11]
    opf=ET.fromstring(z.read(prefix+"content.opf"))
    items={n.get("id"):n.get("href") for n in opf.findall(".//{*}item")}
    paragraphs=[]
    for node in opf.findall(".//{*}itemref"):
        href=items[node.get("idref")]
        name=Path(href).stem
        if not href.startswith("text/") or name in ["imprint","titlepage","colophon","uncopyright","loi","frontispiece","toc"]:continue
        document=ET.fromstring(z.read(prefix+href))
        for el in document.iter():
            tag=el.tag.split("}")[-1]
            if tag in ["p","h1","h2","h3","h4","h5","h6","dt","dd","cite","figcaption","blockquote","td","li","footer","address","header","pre"] and not any(n.tag.split("}")[-1] in ["p","h1","h2","h3","h4","h5","h6","td","li"] for n in list(el.iter())[1:]):
                if tag=="cite":continue
                para=" ".join("".join(el.itertext()).split()).replace("\u2060","").replace("↩","").strip()
                if para:paragraphs.append(para)
    return "\n".join(paragraphs)

def contents(id,text):
    if id=="097":
        result=[]
        for m in re.finditer(r"(?m)^(POEMS|I\. LIFE\.|II\. LOVE\.|III\. NATURE\.|IV\. TIME AND ETERNITY\.)$",text):
            if m[0]!="POEMS":
                result.append([m[0],m.start()])
        assert len(result)==12 and text.endswith("Ashore at last!")
        return result
    if id=="096":
        return [[text[m.start():m.start()+22].split(chr(10))[0],m.start()] for m in re.finditer(r"(?m)^(\d+)\b",text) if int(m[1])%10==1]
    if id=="098":
        begin=text.index("SONGS OF INNOCENCE\nINTRODUCTION")
        return [[m[0],begin+m.start()] for m in re.finditer(r"(?m)^[A-Z][A-Z ’,\-]+$",text[begin:])]
    if id=="099":
        a=text.index("Contents:\nPreface\n")+len("Contents:\nPreface\n")
        b=text.index("Strange Meeting",a+1)
        return [[title,text.index("\n"+title+"\n",b-1)+1] for title in text[a:b].splitlines() if "\n"+title+"\n" in text[b-1:]]

    # Only headings verified in the selected edition. Repeated front-matter
    # entries point to the last occurrence, in the body.
    patterns={
        "001":r"PART [IVX]+|EPILOGUE",
        "002":r"VOLUME [IVX]+",
        "003":r"(?i:chapter) [IVXL]+\.?",
        "007":r"《吶喊》自序|狂人日記|孔乙己|藥|明天|一件小事|頭發的故事|風波|故鄉|阿Q正傳|端午節|白光|兔和貓|鴨的喜劇|社戲",
        "008":r"第.卷 .+",
        "011":r"BOOK [IVX]+\.",
        "012":"|".join(re.escape(x) for x in text.splitlines()[4:22]) if id=="012" else "",
        "014":r"第[一二三四五六七八九十]+章",
        "017":r"[IVXL]+",
        "023":r"The Window|Time Passes|The Lighthouse",
        "036":r"ONE|TWO|THREE|FOUR|FIVE|SIX",
        "039":r"[IVXL]+",
        "040":r"ACT [IVX]+\.?",
        "046":r"[IVX]+",
        "053":r"CHAPTER [IVX]+\.",
        "056":r"[IVX]+\. [A-Z][A-Z .’'–\-]+",
        "062":r"THE GOLD-BUG|THE MURDERS IN THE RUE MORGUE|THE MYSTERY OF MARIE ROGET.*|THE PURLOINED LETTER",
        "092":r"Volume [1234]",
        "093":r"[一二三四五六七八九十]{1,2}"
    }
    pattern=patterns.get(id,r"(?i:CHAPTER) [IVXLC\d]+\.?")
    numbers={}
    for m in re.finditer("(?m)^(?:"+pattern+")$",text):
        numbers[m[0].casefold().rstrip(".")]=[m[0],m.start()]
    index=sorted(numbers.values(),key=lambda v:v[1])
    if id in ("007","008","003","011","014","093","023","056"):
        assert len(index)=={"007":15,"008":4,"003":61,"011":10,"014":81,"093":64,"023":3,"056":12}[id],(id,len(index))
    if id in ["020","059"]:return []
    return index if len(index)>1 else []

sources="""001 2554 1866
002 135 1887
003 1342 1894
004 3090 1903
005 1732 1921
006 2814 1914
007 27166 1923
008 25192 1877
010 78105 1930
011 1497 1892
012 205 1854
013 2680 1634
014 7337 0
015 59709 1889
016 34901 1859
017 45109 1865
018 1656 1871
019 4363 1909
020 3600 1877
021 6523 1914
022 79990 1915
024 71865 1925
025 1429 1922
026 46 1843
027 902 1888
028 31 1912
029 1532 1608
030 1658 1871
031 64576 1889
032 3707 1907
033 57850 1922
035 41119 1887
037 514 1869
038 1952 1892
039 160 1899
040 2542 1910
041 3420 1792
042 27083 1869
043 32 1915
044 67979 1926
045 16389 1922
047 73042 1928
048 10007 1872
049 62940 1912
050 10376 1921
051 23 1845
052 11030 1861
054 11870 1911
055 11012 1912
056 1661 1892
057 2852 1902
058 1685 1908
059 155 1868
060 583 1860
061 204 1911
062 2147 1841
063 4223 1886
064 11128 1907
065 4047 1878
066 28164 1892
067 2014 1913
068 558 1915
070 10373 1919
074 17161 1906
077 14838 1902
080 308 1889
081 1026 1892
083 982 1846
084 769 1906
085 59047 1891
086 20776 1886
087 33870 1921
089 45 1908
090 11 1865
091 289 1908
092 5668 1811
093 24112 1908
094 5321 1914
096 6524 1916
097 12242 1896
098 1934 1794
099 1034 1921
100 49294 1914"""
standard_editions={"023":("virginia-woolf_to-the-lighthouse",1927),"046":("virginia-woolf_orlando",1928),"069":("edgar-wallace_the-four-just-men",1905)}
held={"004","021","086","087","094"}
metadata={}
for row in entries:
    id=row["book_id"]
    if not id.isdigit():continue
    if id in held:continue
    sources_for_book={}
    if id in ["036","053","082"]:
        source=archive/("extra"+id+".txt")
        rec=json.loads(source.with_suffix(".json").read_text("utf-8"))
        year=rec["year"]
        text=source.read_text("utf-8").strip()
        row["author_died"]=rec["author_died"]
        sources_for_book[rec["text_source"]]=rec["source_sha256"]
    elif id in standard_editions:
        slug,year=standard_editions[id]
        source=archive/(slug+".zip")
        text=standard(source)
        sources_for_book["https://github.com/standardebooks/"+slug]=digest(source.read_bytes())
    else:
        info=next((r.split() for r in sources.splitlines() if r.startswith(id+" ")),None)
        if not info:continue
        _,k,year=info
        text=tidy(id,anthology(id,k))
        for key in ([k,"2148"] if id=="062" else [k]):
            sources_for_book["https://www.gutenberg.org/ebooks/"+key]=digest((archive/(key+".txt")).read_bytes())
    lang={"007":"zh","008":"zh","014":"zh","093":"zh","033":"de","074":"de","085":"it"}.get(id,"en")
    text=text.replace("❦","＊")
    if id=="003":text=re.sub(r"(?m)^\]\n","",text)
    data=text.encode("utf-8")
    assert len(text)>2000 and not re.search(r"(?i)https?://|project gutenberg|transcriber[’\x27]s note|proofreading",text),id
    (out/(id+".txt")).write_bytes(data)
    translators={"001":("Constance Garnett",1946),"002":("Isabel F. Hapgood",1928),"005":("Constance Garnett",1946),"010":("Glenn W. Shaw",1961),"011":("Benjamin Jowett",1893),"013":("Meric Casaubon",1671),"015":("Herbert A. Giles",1935),"017":("Thomas W. Higginson",1911),"018":("Benjamin Jowett",1893),"019":("Helen Zimmern",1934),"020":("Charles Cotton",1687),"022":("Constance Garnett",1946),"028":("Francis Storr",1919),"030":("Benjamin Jowett",1893),"031":("Aubrey Stewart",1918),"035":("Nathan Haskell Dole",1935),"040":("R. Farquharson Sharp",1945),"058":("Anonymous, Brentano's 1908",None),"092":("Jonathan Scott",1829),"100":("T. Holmes",1907)}
    if id in translators:row["translator"],row["translator_died"]=translators[id]
    metadata[id]={"sections":contents(id,text),"lang":lang,"year":int(year),"length":len(text),"sha256":digest(data)}
    row.update(edition=lang+" / text",text_source=list(sources_for_book)[0],proof=sources_for_book,display="complete literary text / offline reader",status="HISTORICAL_TEXT",sha256=digest(data),review_date="2026-12-16")
ledger.write_bytes(("[\n"+",\n".join(json.dumps(row,ensure_ascii=False,separators=(",",":")) for row in entries)+"\n]\n").encode())
(out/"editions.json").write_bytes((json.dumps(metadata,indent=2)+"\n").encode())
print(len(metadata),"historical texts",sum(v["length"] for v in metadata.values()),"characters")
