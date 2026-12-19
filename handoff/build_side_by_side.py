"""Rebuild script_transcript.txt and Whos_on_First_side_by_side.png from the PDF.
Needs: pdftoppm (poppler), tesseract, fontconfig, Liberation fonts, Pillow.
Usage: python3 build_side_by_side.py Whos_on_First.pdf OUTPUT_DIR
"""
import os, sys, tempfile
PDF,OUT=os.path.abspath(sys.argv[1]),os.path.abspath(sys.argv[2])
os.makedirs(OUT,exist_ok=True)
import csv, glob, re, subprocess
from PIL import Image, ImageDraw, ImageFont
def fp(q): return subprocess.check_output(["fc-match","-f","%{file}",q],text=True)
SER,SB,SI,SAN=fp("Liberation Serif"),fp("Liberation Serif:bold"),fp("Liberation Serif:italic"),fp("Liberation Sans:bold")
os.chdir(tempfile.mkdtemp())
subprocess.run(["pdftoppm","-r","200","-png",PDF,"h"],check=True)
for i in (1,2,3):
    subprocess.run(["tesseract",f"h-{i}.png",f"t{i}","--psm","6","txt","tsv"],check=True,stderr=subprocess.DEVNULL)
TEXT=[]
U="http://www.psu.edu/dept/inart10_110/inart10/whos.html 12/17/2014"
# Corrections to OCR misreadings, checked by eye against the scan
FIX=[(r"^http.*",U),("Page \\| of","Page 1 of"),("seript","script"),(r"Yes, -$","Yes."),("’","'"),("wit ho uta","w i t h o u t a"),(r"Costello: \| DON","Costello: I DON"),("long bail","long ball"),(r"University 7$","University"),("Inleprative Ants","Integrative Arts"),(r"forbidden,$","forbidden.")]
# Divider rows OCR dropped: page -> y position
TILDE={2:[313,1378],3:[751]}
W,H,G,T=1700,2200,40,110
out=Image.new("RGB",(2*W+3*G,T+3*(H+G)),"#d9dce1"); d=ImageDraw.Draw(out)
f=ImageFont.truetype(SAN,50)
d.text((G+W/2,T/2),"Original scan (PDF)",font=f,fill="#222",anchor="mm")
d.text((2*G+W*1.5,T/2),"Extracted text",font=f,fill="#222",anchor="mm")
for p in (1,2,3):
    y0=T+(p-1)*(H+G); out.paste(Image.open(f"h-{p}.png").convert("RGB"),(G,y0))
    pg=Image.new("RGB",(W,H),"white"); q=ImageDraw.Draw(pg)
    L={}; lines=[]
    for r in csv.DictReader(open(f"t{p}.tsv"),delimiter="\t",quoting=csv.QUOTE_NONE):
        if r["level"]=="5" and r["text"].strip():
            L.setdefault((r["block_num"],r["par_num"],r["line_num"]),[]).append(r)
    for ws in L.values():
        t=" ".join(w["text"] for w in ws)
        for a,b in FIX: t=re.sub(a,b,t)
        x=min(int(w["left"]) for w in ws); x2=max(int(w["left"])+int(w["width"]) for w in ws)
        b=sorted(int(w["top"])+int(w["height"]) for w in ws)[len(ws)//2]
        if not re.search("[A-Za-z]{2}",t): print("skip",p,repr(t)); continue
        face,s=SER,33
        if t.startswith("Integrative Arts 10"): face,s=SB,64
        elif t=='"Who\'s on First"': face,s=SI,62
        elif t.startswith(("Visit","All content")): s=20
        m=re.match(r"(.*script|http\S+) (Page.*|12/.*)$",t)
        ft=ImageFont.truetype(face,s)
        if m:
            q.text((x,b),m[1],font=ft,fill="black",anchor="ls"); q.text((x2,b),m[2],font=ft,fill="black",anchor="rs")
        elif s!=33 or t.startswith("(Lou") or t.startswith("he's getting"): q.text((W/2,b),t,font=ft,fill="black",anchor="ms")
        else:
            while ft.getlength(t)>W-x-60: s-=1; ft=ImageFont.truetype(face,s)
            q.text((165,b),t,font=ft,fill="black",anchor="ls")
        lines.append((b,t))
    for y in TILDE.get(p,[]):
        lines.append((y,'~~~~~')); q.text((165,y+10),"~~~~~",font=ImageFont.truetype(SER,33),fill="black",anchor="ls")
    out.paste(pg,(2*G+W,y0))
    TEXT.append(f'[page {p}]\n'+'\n'.join(t for _,t in sorted(lines)))
out.save(os.path.join(OUT,"Whos_on_First_side_by_side.png"))
open(os.path.join(OUT,"script_transcript.txt"),"w").write("\n\n".join(TEXT)+"\n")
