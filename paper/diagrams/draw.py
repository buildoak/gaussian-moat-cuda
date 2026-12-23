"""Small vector primitives for the paper. No external packages required."""
from pathlib import Path
from xml.sax.saxutils import escape
from math import sqrt, isqrt
import math,csv,json
root=Path(__file__).resolve().parent
out=root.parent/'figures'
blue='#285777'
ink='#17191c'
gray='#595f64'
pale='#e6ebef'
white='#ffffff'
light='#bec8d0'
def tag(t,**a):return '<'+t+' '+' '.join(k.replace('_','-')+'="'+str(v)+'"' for k,v in a.items() if v!=None)
def n(s):return str(round(s,3))
class Canvas:
 def __init__(self,title,w,h,desc):
  self.width=w;self.height=h
  self.svg=[tag('svg',xmlns="http://www.w3.org/2000/svg",role="img",width=w,height=h,viewBox=f'0 0 {w} {h}')+'>',f'<title>{escape(title)}</title>',f'<desc>{escape(desc)}</desc>']
  self.box(0,0,w,h)
 def label(self,x,y,s,size=20,wt=400,align='start',color=ink,**kw):
  self.svg.append(tag('text',x=n(x),y=n(y),font_size=size,font_weight=wt,font_family='Arial, Helvetica, sans-serif',text_anchor=align,fill=color,**kw)+'>'+escape(str(s))+'</text>')
 def box(self,x,y,w,h,fill=white,stroke='none',weight=1,**kw):
  self.svg.append(tag('rect',x=n(x),y=n(y),width=n(w),height=n(h),fill=fill,stroke=stroke,stroke_width=weight,**kw)+'/>' )
 def path(self,points,color=ink,weight=2,fill="none",**kw):
  self.svg.append(tag('path',d='M'+' '.join(n(x)+','+n(y) for x,y in points),stroke=color,fill=fill,stroke_width=weight,stroke_linejoin="round",**kw)+'/>' )
 def line(self,x,y,a,b,*args,**kw):self.path([(x,y),(a,b)],*args,**kw)
 def dot(self,x,y,r=4,fill=ink,stroke='none',weight=1,**kwargs):
  self.svg.append(tag('circle',cx=n(x),cy=n(y),r=n(r),fill=fill,stroke=stroke,stroke_width=weight,**kwargs)+'/>' )
 def save(self,name):
  (out/(name+'.svg')).write_text('\n'.join(self.svg+['</svg>'])+'\n')
def norm(p):return p[0]**2+p[1]**2
def d2(p,q):return sum((u-v)**2 for u,v in zip(p,q))
def prime(n):return n>=2 and all(n%j for j in range(2,isqrt(n)+1))
def gaussian(p):
 x,y=p
 return prime(norm(p)) if x*y else prime(abs(x+y)) and abs(x+y)%4==3
def annulus(r,R):
 return {(a,b) for b in range(R+1) for a in range(b+1) if r**2<=a*a+b*b<=R**2}
def tiles(A,S=5):
 return {(x,y) for (a,b) in A for x in set((a//S*S,(a-1)//S*S)) for y in set((b//S*S,(b-1)//S*S)) if x>=0 and y>=0}
