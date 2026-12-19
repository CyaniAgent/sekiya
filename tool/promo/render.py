"""Render Sekiya's short film using only local UI fixtures and a synthesized score.

Requires Python 3.10+, Pillow, numpy, FFmpeg and the fonts below.
Run python tool/promo/render.py --preview for the storyboard, or omit the flag to export.
"""
from functools import lru_cache
from math import sin, cos, exp, pi
from pathlib import Path
import os
import subprocess
import sys
import wave

from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
OUT = ROOT / "docs"
TMP = ROOT / "build" / "promo"
TMP.mkdir(exist_ok=True, parents=True)
FPS = 30
DURATION = 24
S = 1.5  # layout units to 1080p
W, H = 1920, 1080
INK, VIOLET, PAPER = "#281842", "#6341b8", "#fff9f2"
LIME, PEACH, ICE = "#e6f897", "#ffac89", "#e5dcff"
DARK = "#21133b"
FONT = os.getenv("SEKIYA_FONT", "C:/Windows/Fonts/NotoSansSC-VF.ttf")
LATIN = os.getenv("SEKIYA_LATIN", "C:/Windows/Fonts/segoeuib.ttf")
TIMES = [0, 2.5, 6, 10, 13.5, 17, 21, 24]
BG = ["#e6dafe", "#fff1df", DARK, "#c3f4df", "#ffceb9", "#dfd6ff", "#fff5e3"]


def sc(v):
    return round(v * S)


def unit(x):
    return min(1., max(0., x))


def smooth(x):
    x = unit(x)
    return x * x * (3 - 2 * x)


def spring(x):
    x = max(0., x)
    return 1 - exp(-7.2 * x) * (cos(10 * x) + .55 * sin(10 * x))


def beat(t):
    return .5 + .5 * cos(4 * pi * t)


def mix(a, b, k):
    return a * (1 - k) + b * k


def box(cx, cy, w, h):
    return (sc(cx - w / 2), sc(cy - h / 2), sc(cx + w / 2), sc(cy + h / 2))


def disk(im, x, y, r, color):
    if r > .25:
        ImageDraw.Draw(im).ellipse(box(x, y, 2 * r, 2 * r), fill=color)


def pill(im, x, y, w, h, color, radius=None, outline=None, thick=1):
    ImageDraw.Draw(im).rounded_rectangle(box(x, y, w, h),
        sc(radius if radius is not None else min(w, h) * .5),
        fill=color, outline=outline, width=sc(thick))


def curve(im, x, y, a, b, start, end, color, width=2):
    ImageDraw.Draw(im).arc(box(x, y, 2 * a, 2 * b), start, end, color, sc(width))


def star(im, x, y, r, color, angle=0, points=4, sharpness=2.65):
    pts = []
    for u in range(161):
        a = pi * u / 80
        length = r / (1 + (.5 - .5 * cos(points * a)) ** .58 * sharpness)
        pts.append((sc(x + cos(a + angle) * length), sc(y + sin(a + angle) * length)))
    ImageDraw.Draw(im).polygon(pts, fill=color)


def flower(im, x, y, r, color, rot=0, petals=11, amp=.075):
    pts = []
    for i in range(421):
        a = i * pi / 210
        radial = r * (1 - amp + amp * cos(petals * a + rot))
        pts.append((sc(x + radial * cos(a)), sc(y + radial * sin(a))))
    ImageDraw.Draw(im).polygon(pts, fill=color)


def mark(im, x, y, r, t, color=VIOLET, fg=PAPER):
    if r < 1:
        return
    flower(im, x, y, r, color, t * 3, 11, .068)
    d = ImageDraw.Draw(im)
    points = [(sc(x + r * a), sc(y + r * b)) for a, b in [(-.23,-.37),(.405,0),(-.23,.37)]]
    d.polygon(points, fill=fg)
    d.line(points + [points[0]], fill=fg, width=max(1, sc(.11 * r)), joint="curve")
    for u,v in points:
        rad = max(1,sc(.047*r))
        d.ellipse((u-rad, v-rad, u+rad, v+rad), fill=fg)


@lru_cache(96)
def font(size, weight, latin):
    f = ImageFont.truetype(LATIN if latin else FONT, sc(size))
    if not latin:
        f.set_variation_by_axes([weight])
    return f


@lru_cache(160)
def words(s, size, color, weight, latin):
    f = font(size, weight, latin)
    b = f.getbbox(s)
    canvas = Image.new("RGBA", (b[2]-b[0]+10, b[3]-b[1]+10))
    ImageDraw.Draw(canvas).text((5-b[0],5-b[1]),s,fill=color,font=f)
    return canvas


def put(im, obj, x, y, factor=1, angle=0, align=.5, alpha=1):
    if factor <= .005 or alpha <= .005:
        return
    if abs(factor-1) > .001:
        obj = obj.resize((max(1,round(obj.width*factor)), max(1,round(obj.height*factor))),
                         Image.Resampling.BICUBIC)
    if abs(angle) > .04:
        obj = obj.rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    if alpha < 1:
        obj = obj.copy()
        obj.putalpha(obj.getchannel("A").point(lambda v: round(v*alpha)))
    im.paste(obj, (round(sc(x) - obj.width * align), round(sc(y) - obj.height / 2)), obj)


def text(im, s, x, y, size, color=INK, weight=800, *, align=0, latin=False, k=1, alpha=1):
    put(im, words(s, size, color, weight, latin), x, y, factor=k, align=align, alpha=alpha)


def rise(im, s, x, y, time, size, color=INK, weight=800, latin=False):
    pop = spring(time / .88)
    text(im, s, x, y + 65 * (1-pop), size, color, weight,
         latin=latin, alpha=smooth(time / .32))


def chip(im, s, x, y, time, bg, fg, size=23, pad=24):
    m = words(s, size, fg, 700, False)
    k = spring(time/.82)
    if k <= .01:
        return
    pill(im, x, y, (m.width/S+2*pad)*k, (size+32)*k, bg)
    put(im, m, x, y, k)


@lru_cache(40)
def screen(name, width, tv=False, crop=None, shadow=25):
    raw = Image.open(HERE/(name+".png")).convert("RGB")
    if crop:
        raw = raw.crop(crop)
    h = round(width*raw.height/raw.width)
    edge = 10 if tv else 9
    radius = 24 if tv else min(44, width*.132, h*.135)
    if crop:
        edge = 0
        radius = 23
    w, h = sc(width), sc(h)
    outer, rad, pad = sc(edge), sc(radius), sc(shadow*2)
    pic = raw.resize((w, h), Image.Resampling.LANCZOS)
    mask = Image.new("L",pic.size)
    ImageDraw.Draw(mask).rounded_rectangle((0,0,w-1,h-1), max(1,rad-outer), 255)
    frame = Image.new("RGBA", (w+outer*2+pad*2,h+outer*2+pad*2))
    bounds = (pad,pad,frame.width-pad-1,frame.height-pad-1)
    ImageDraw.Draw(frame).rounded_rectangle(
        (pad,pad+sc(14),bounds[2],bounds[3]+sc(14)),rad,(31,10,61,91))
    frame = frame.filter(ImageFilter.GaussianBlur(sc(shadow*.68)))
    if outer:
        ImageDraw.Draw(frame).rounded_rectangle(bounds,rad, "#1e1727","#50455f",sc(2))
    frame.paste(pic, (pad+outer,pad+outer), mask)
    return frame


def brand(im, t, color=INK, x=90, y=70):
    mark(im,x,y,24,t, color if color!=INK else VIOLET, DARK if color!=INK else PAPER)
    text(im,"Sekiya",x+35,y-1,28,color,latin=True)


def sparkles(im,t,spots):
    for i,(x,y,r,col) in enumerate(spots):
        star(im,x,y+8*sin(t*2+i),r*(.85+.2*cos(t*4+i)),col,t*.41+i)


def television(im, t, x, y, w, transition=0):
    for sign in [-1,1]:
        a=x+sign*w*.346
        b=y+w*9/32
        ImageDraw.Draw(im).line((sc(a),sc(b),sc(a+sign*28),sc(b+36)),INK,sc(13))
    put(im, screen("tv",w,True), x,y)
    if transition > 0:
        put(im, screen("tvplay",w,True), x,y, alpha=transition)

def scene(index, t):
    im = Image.new("RGB", (W,H), BG[index])
    if index == 0:
        disk(im, 62+32*sin(t), 688, 267+12*beat(t), PEACH)
        flower(im,1150,39,290,"#c0abff",t*2,9,.12)
        curve(im,630,349,531,232,-40,144,PAPER,3)
        curve(im,630,349,531,232,143,310,PAPER,3)
        k = smooth((t-.36)/.69)
        mark(im,640-279*k,334,mix(172,104,k)*(.33+.67*spring((t+.06)/.68))*(1+.027*beat(t)),t)
        if k > 0:
            text(im,"Sekiya",757+60*(1-k),321,171,INK,latin=True,align=.5,alpha=k,k=.83+k*.17)
        chip(im, "小屏随身，大屏尽兴", 640, 503, t-.77, PAPER, INK, 29, 29)
        sparkles(im,t,[(181,160,46,VIOLET),(1075,493,48,VIOLET),(1157,413,23,PAPER),(286,565,21,INK)])
    elif index == 1:
        flower(im,957,353,430,"#ffcbab",t*1.7,9,.078)
        disk(im,1184,77,213,LIME)
        brand(im,t)
        rise(im,"第一次见面，",77,244,t,75)
        rise(im,"先选你喜欢的。",77,346,t-.105,75,VIOLET)
        rise(im,"语言、外观和自动播放，随时能改。",79,451,t-.27,29,INK,550)
        chip(im,"梗体中文",174,562,t-.46,VIOLET,PAPER,24)
        chip(im,"简体中文",350,562,t-.54,ICE,INK,24)
        chip(im,"English",505,562,t-.62,PAPER,INK,24)
        k = spring((t+.035)/1.12)
        slide = smooth((t-1.35)/.52)
        put(im,screen('welcome',278),956+210*(1-k)-83*slide,358+6*sin(t*2),.86+.14*k,-5*(1-k)+6*slide)
        if slide > 0:
            put(im,screen('play',266),1290-218*slide,372+12*sin(t*2+.2),.84+.16*slide,-5*slide,alpha=slide)
        sparkles(im,t,[(711,87,32,VIOLET),(1193,635,23,VIOLET),(714,592,34,PAPER)])
    elif index == 2:
        disk(im,140,640,338,"#392561")
        flower(im,1182,32,295,"#4f3584",t*2,9,.07)
        brand(im,t,PAPER)
        rise(im,"横着看，竖着看。",74,169,t,68,PAPER)
        rise(im,"全屏跟着画面转",81,249,t-.15,33,LIME,650)
        k = spring((t+.03)/1.13)
        put(im,screen("wide",681),432-340*(1-k),483+6*sin(t*1.75),.92+.08*k,5*(1-k))
        k2 = spring((t-.35)/.91)
        if k2 > 0:
            put(im,screen("tall",263),1003,363+545*(1-k2)+9*sin(t*1.78-.4),.88+.12*k2,-4+4*(1-k2))
        sparkles(im,t,[(805,282,36,PEACH),(1190,133,42,LIME),(1212,589,18,PAPER)])
        for j in range(17):
            disk(im,101+40*j,675,3.3 if j!=round(t*4) else 7,"#8f78c2" if j>t*4.4 else LIME)
    elif index == 3:
        disk(im,256,370,360,"#7ed6b2")
        flower(im,8,73,196,"#f2fa9f",t*1.8,10,.065)
        brand(im,t,x=645,y=91)
        k=spring(t/1.05)
        put(im,screen('following',286),327+5*sin(t*2)-235*(1-k),360-5*sin(t*1.5),.87+.13*k,3)
        rise(im,"今天想看谁？",619,254,t,76)
        rise(im,"点个头像就好。",619,352,t-.12,71,"#006b53")
        rise(im,"在关注页，只看这位 UP 主的动态。",622,447,t-.22,28,INK,550)
        k2=spring((t-.42)/.86)
        if k2>.01:
            put(im,screen("following",491,crop=(0,88,780,245)),854,563,k2)
            pulse=smooth((t-1.36)/.27)
            r=28+12*(1-pulse)+2*beat(t)
            if pulse>0:
                curve(im, 738,560,r,r,0,360,VIOLET,3)
        sparkles(im,t,[(100,553,43,PAPER),(533,114,35,VIOLET),(1147,594,29,"#138869")])
    elif index == 4:
        flower(im,1008,424,511,"#ff9876",t*1.5,11,.086)
        disk(im,1152,101,265,"#ffe58e")
        brand(im,t)
        rise(im,"换个账号，",78,233,t,79,INK)
        rise(im,"各看各的。",78,340,t-.09,81,"#862c2b")
        rise(im,"观看记录、待看和缓存分开存。",81,443,t-.25,30,INK,550)
        k=spring(t/1.1)
        k2=spring((t-.28)/1.1)
        put(im,screen("mine",252),790,362+608*(1-k)+6*sin(2*t),.92+.08*k,7)
        if k2>0:
            put(im,screen("users",266),1033,353+574*(1-k2)+5*sin(2*t-1.6),.9+.1*k2,-5)
        chip(im,"多账号切换",192,559,t-.62,INK,PAPER)
        sparkles(im,t,[(610,152,38,VIOLET),(1227,621,28,PAPER),(505,578,34,PAPER)])
    elif index == 5:
        flower(im,1139,71,298,"#bea8fc",t*1.49,9,.088)
        disk(im,146,676,318,"#e9f99f")
        brand(im,t,x=86,y=68)
        rise(im,"换到大屏，",68,251,t,60)
        rise(im,"遥控器就够了。",68,340,t-.12,56,VIOLET)
        rise(im,"方向键选片，按确认开播。",71,420,t-.28,26,INK,550)
        chip(im,"Sekiya TV",170,531,t-.52,INK,PAPER,24)
        k=spring(t/1.18)
        x,y=861+420*(1-k),351+4*sin(t*2)
        television(im,t,x,y,697,smooth((t-1.77)/.34))
        # Remote silhouette, lit centre button and a small OK pulse.
        k2=spring((t-.6)/.85)
        if k2 > 0:
            remote=Image.new("RGBA",(sc(108),sc(248)))
            pill(remote,54,124,94,231,INK)
            disk(remote,54,80,35,"#675386")
            disk(remote,54,80,17+4*exp(-((t-1.79)*14)**2),PAPER if t<1.77 else LIME)
            for j in [-1,1]:
                disk(remote,54+j*24,80,2.8,PAPER)
                disk(remote,54,80+j*24,2.8,PAPER)
                disk(remote,54+j*16,142,10,PAPER)
            pill(remote,54,194,50,27,VIOLET)
            put(im,remote,455,548+372*(1-k2),.9,16+2*sin(3*t))
        sparkles(im,t,[(1144,96,28,PAPER),(1041,639,39,VIOLET),(465,92,21,VIOLET)])
    else:
        disk(im,1142+22*sin(t),620,456,"#c9b4fe")
        flower(im,75,747,229,PEACH,t*1.55,8,.091)
        curve(im,788,336,439,300,-80,225,PAPER,3)
        k=spring((t+.08)/1.19)
        television(im,t,916+267*(1-k),340,563)
        put(im,screen("following",206),638,404+405*(1-spring(t/1.05)),1,3)
        mark(im,137,155,61*(1+.03*beat(t)),t)
        rise(im,"Sekiya",66,287,t,128,INK,latin=True)
        rise(im,"小屏随身，大屏尽兴。",73,420,t-.11,44,VIOLET)
        rise(im,"OTTOhub 第三方客户端",76,507,t-.21,25,INK,550)
        sparkles(im,t,[(1101,94,51,VIOLET),(460,141,34,VIOLET),(1169,615,30,PAPER)])
    # A petalled wipe covers the cut on the beat.
    if index < len(TIMES)-2:
        v = smooth(1-(TIMES[index+1]-TIMES[index]-t)/.33)
        if v>0:
            x = 810 if index%2==0 else 436
            flower(im,x,353,1185*v,BG[index+1],t*3,11,.073)
    return im


def frame(t):
    i=max(i for i,x in enumerate(TIMES[:-1]) if x<=t)
    return scene(i,t-TIMES[i])


def preview():
    board=Image.new("RGB",(1440,4*270),'#121212')
    for i,t in enumerate([1.45,3.51,4.94,6.65,8,10.6,11.97,15.74,18.46,19.88,21.56,23.4]):
        im=frame(t)
        board.paste(im.resize((480,270),Image.Resampling.LANCZOS),((i%3)*480,(i//3)*270))
    board.save(TMP/"storyboard.jpg",quality=93)
    frame(23.35).save(OUT/"sekiya-film.jpg",quality=95,subsampling=0)

def music():
    """An original 120 BPM bell motif, electric piano, bass and soft drum loop."""
    sr = 48000
    audio = np.zeros((DURATION*sr,2), dtype=np.float64)
    rand = np.random.default_rng(17)
    def samples(duration):
        return np.arange(round(sr*duration))/sr
    def add(at, clip, pan=0):
        i = round(at*sr)
        clip = clip[:max(0,len(audio)-i)]
        audio[i:i+len(clip)] += clip[:,None] * np.sqrt([1-pan,1+pan])
    def tone(at, pitch, length, amp, voice, pan=0):
        t = samples(length)
        freq = 440*2**((pitch-69)/12)
        a = t*2*pi*freq
        if voice == "bell":
            y = np.sin(a+.68*np.exp(-13*t)*np.sin(a*2))+.12*np.sin(a*3.007)*np.exp(-9*t)
            env = (1-np.exp(-370*t))*np.exp(-4.4*t)
        elif voice == "bass":
            y = np.sin(a)+.25*np.sin(2*a)+.083*np.sin(3*a)
            env = (1-np.exp(-110*t))*np.exp(-2.75*t)
        else:
            y = .5*(np.sin(.998*a)+np.sin(1.002*a))+.15*np.sin(2*a)
            env = (1-np.exp(-52*t))*np.exp(-1.45*t)
        add(at,amp*y*env*np.minimum((length-t)*15,1),pan)
    # Chords and melody alternate in register. Leave space for the cut sounds.
    chords = [(41,[57,60,64,67]),(36,[55,59,62,64]),(38,[53,57,60,64]),
              (43,[55,59,62,69]),(41,[57,60,64,67]),(40,[55,59,62,67]),
              (38,[57,60,65,69]),(43,[55,59,62,69]),(41,[57,60,64,67]),
              (43,[55,59,62,69]),(36,[55,60,64,67]),(36,[60,64,67,74])]
    motif = [[72,76,79,81,79],[76,74,72,67,69],[69,72,76,79,81],[74,71,67,72,74],
             [76,79,84,83,81],[79,76,71,74,76],[77,76,72,69,72],[74,79,81,83,79],
             [81,79,76,72,69],[71,74,79,83,81],[79,76,72,76,79],[84,79,76,72]]
    for bar,(root,chord) in enumerate(chords):
        start=2*bar
        for i,p in enumerate(chord):
            tone(start+i*.012,p,1.95,.041,"keys",-.45+.3*i)
        for j,p in enumerate(motif[bar]):
            time=[0,.375,.74,1.24,1.5][j] if bar!=11 else [0,.25,.5,.75][j]
            tone(start+time,p,.95,.114 if j==0 else .082,"bell",.25*sin(bar+j))
            tone(start+time+.1875,p,.6,.019,"bell",-.42)
        for dt,offset,duration in [(0,0,.72),(.755,12,.21),(1,0,.39),(1.5,7,.31)]:
            if bar<11 or dt==0:
                tone(start+dt,root+offset,duration,.163,"bass")
        if bar>=11:
            continue
        for i in range(4):
            t=samples(.32)
            at=start+.5*i
            if i in (0,2) or (i==3 and bar%2==1):
                add(at,.34*np.sin(2*pi*(52*t+2.92*(1-np.exp(-37*t))))*np.exp(-16*t))
            if i in (1,3) and bar>0:
                n=rand.normal(0,1,len(t))
                add(at,.067*(n+.5*np.sin(2*pi*188*t))*np.exp(-26*t),.14)
            for j in range(2):
                n=rand.normal(0,1,len(t)+1)
                add(at+j*.254,(.014+.009*j)*np.diff(n)*np.exp(-45*t),-.21 if j==0 else .31)
    for i,cut in enumerate(TIMES[1:-1]):
        t=samples(.32)
        n=rand.normal(0,1,len(t))
        add(cut-.32,.063*np.convolve(n,np.ones(11)/11,'same')*np.sin(pi*t/.32)**1.6,.19)
        u=samples(.15)
        add(cut,.073*np.sin(2*pi*(460*u+720*u*u))*np.exp(-27*u),-.17)
    audio=np.tanh(1.28*audio)
    audio[:1440]*=np.linspace(0,1,1440)[:,None]
    audio[-36000:]*=np.linspace(1,0,36000)[:,None]
    samples16=(audio*(28000/np.abs(audio).max())).astype('<i2')
    with wave.open(str(TMP/"music.wav"),"wb") as wav:
        wav.setparams((2,2,sr,len(samples16),"NONE",""))
        wav.writeframes(samples16.tobytes())


def render():
    music()
    target=OUT/"sekiya-film.mp4"
    with subprocess.Popen([
        "ffmpeg","-hide_banner","-loglevel","error","-y","-f","rawvideo","-pix_fmt","rgb24",
        "-s:v",f"{W}x{H}","-r",str(FPS),"-i","-","-i",str(TMP/"music.wav"),
        "-map","0:v:0","-map","1:a:0","-c:v","libx264","-crf","17","-preset","fast",
        "-pix_fmt","yuv420p","-vf","scale=out_color_matrix=bt709",
        "-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709",
        "-c:a","aac","-b:a","192k","-movflags","+faststart",
        "-metadata","title=Sekiya · 小屏随身，大屏尽兴",str(target)
    ],stdin=subprocess.PIPE) as proc:
        for i in range(FPS*DURATION):
            proc.stdin.write(frame(i/FPS).tobytes())
            if i % (3*FPS) == 0:
                print(i//FPS, "s", flush=True)
        proc.stdin.close()
        if proc.wait():
            raise SystemExit("Encoding failed")
    print(target)


if __name__ == "__main__":
    preview()
    if "--preview" not in sys.argv:
        render()
