/* Mariënbosch modifications, 2026. GPLv3 with upstream additional terms. */
const land = ['#85a26e','#89a671','#8ca874','#8ba772'];
const water = ['#2d6570','#316b74','#326b74','#306873'];
const themes = [
  ['#e3b786','#b67350','#864b3b','#ffe2b6'],
  ['#c0ded4','#6a9b98','#527b7d','#eefaff'],
  ['#d5c6ac','#aa927e','#74675f','#f7e4bd']
];
const clamp=(n,min,max)=>Math.max(min,Math.min(max,n));
const frac=(x,y)=>((x*73856093 ^ y*19349663)>>>0)%997/997;
const tileIsWater=v=>v>=2&&v<=20;
function poly(c, vs, color){
  c.beginPath();c.moveTo(vs[0][0],vs[0][1]);for(let i=1;i<vs.length;i++) c.lineTo(vs[i][0],vs[i][1]);
  c.closePath();c.fillStyle=color;c.fill();
}
function line(c,vs,color,width=1){
  c.beginPath();c.moveTo(vs[0][0],vs[0][1]);for(let i=1;i<vs.length;i++) c.lineTo(vs[i][0],vs[i][1]);
  c.strokeStyle=color;c.lineWidth=width;c.stroke();
}
const style=(value)=>value<423?0:value<612?1:2;
function lot(value){
  if(value<240||value>826)return false;
  if(value<=248||value>=423&&value<=431||value>=612&&value<=620)return false;
  return value<261 || (value<405 ? (value-265)%9===0 : value<423 ? value===409||value===418 : value<612 ? (value-436)%9===0 : value<693 ? (value-625)%9===0 : value%4===0);
}
export class RiverView{
  constructor(canvas,map,opts={}){
    this.canvas=canvas; this.map=map; this.overview=!!opts.overview;
    this.x=opts.x??39; this.y=opts.y??62; this.zoom=opts.zoom??1;
    this.dirty=true; this.last=0; this.ctx=canvas.getContext('2d',{alpha:false});
  }
  get w(){return this.canvas.width;}
  get h(){return this.canvas.height;}
  get s(){return this.overview?this.zoom:(this.w<560?10:14)*this.zoom;}
  get sy(){return this.s*.53;}
  get offset(){return this.overview ? .5 : .47;}
  point(x,y,z=0){return [this.w*.5+(x-this.x-y+this.y)*this.s,this.h*this.offset+(x-this.x+y-this.y)*this.sy-z];}
  grid(px,py){const a=(px-this.w*.5)/this.s,b=(py-this.h*this.offset)/this.sy;return [this.x+(a+b)*.5,this.y+(b-a)*.5];}
  tile(px,py){const [x,y]=this.grid(px,py);const i=Math.floor(x),j=Math.floor(y);return this.map.testBounds(i,j)?{x:i,y:j}:null;}
  pan(dx,dy){this.x=clamp(this.x+dx,0,this.map.width-1);this.y=clamp(this.y+dy,0,this.map.height-1);this.dirty=true;}
  panPixels(dx,dy){const a=dx/this.s,b=dy/this.sy;this.pan(-(a+b)/2,(a-b)/2);}
  magnify(f){this.zoom=clamp(this.zoom*f,.62,3.15);this.dirty=true;}
  face(x,y,w=1,d=1,z=0){return [this.point(x,y,z),this.point(x+w,y,z),this.point(x+w,y+d,z),this.point(x,y+d,z)];}
  prism(x,y,w,d,z,palette){
    const c=this.ctx, b=this.face(x,y,w,d), t=this.face(x,y,w,d,z);
    poly(c,[b[1],b[2],t[2],t[1]],palette[1]);poly(c,[b[2],b[3],t[3],t[2]],palette[2]);poly(c,t,palette[0]);
    if(z>7&&this.s>=9) {
      for(let h=3;h<z-3;h+=4){
        line(c,[this.point(x+w,y+d*.21,h),this.point(x+w,y+d*.8,h)],palette[3],1.1);
        line(c,[this.point(x+w*.22,y+d,h),this.point(x+w*.79,y+d,h)],'#5b7068',.8);
      }
    }
  }
  tree(x,y,f){
    const s=this.s,c=this.ctx,[px,py]=this.point(x+.52,y+.55);
    c.fillStyle='#456f4d';c.beginPath();c.ellipse(px+s*.19,py+s*.07,s*.34,s*.15,0,0,7);c.fill();
    c.fillStyle='#5d6043';c.fillRect(px-1,py-s*.44,2,s*.46);
    for(let k=0;k<3;k++){c.fillStyle=['#285744','#417653','#558957'][k];c.beginPath();c.ellipse(px+(k-1)*s*.15,py-s*(.39+k*.11+f*.17),s*(.24+k*.025),s*.24,0,0,7);c.fill();}
  }
  render(mouse=null, force=false){
    const now=performance.now();
    if(!force&&!this.dirty&&now-this.last<70)return;
    this.last=now;this.dirty=false;
    const c=this.ctx,w=this.w,h=this.h,s=this.s;
    if(!w||!h)return;
    const sky=c.createLinearGradient(0,0,0,h);sky.addColorStop(0,'#192f28');sky.addColorStop(1,'#11221e'); c.fillStyle=sky;c.fillRect(0,0,w,h);
    const bounds=[this.grid(-2*s,-2*s),this.grid(w+2*s,-2*s),this.grid(-2*s,h+2*s),this.grid(w+2*s,h+2*s)];
    const minX=Math.max(0,Math.floor(Math.min(...bounds.map(p=>p[0])))),maxX=Math.min(this.map.width-1,Math.ceil(Math.max(...bounds.map(p=>p[0]))));
    const minY=Math.max(0,Math.floor(Math.min(...bounds.map(p=>p[1])))),maxY=Math.min(this.map.height-1,Math.ceil(Math.max(...bounds.map(p=>p[1]))));
    const draw=(x,y)=>this.map.getTileValue(x,y);
    const valid=(x,y)=>this.map.testBounds(x,y);
    const decor=[];
    for(let j=minY;j<=maxY;j++)for(let i=minX;i<=maxX;i++){
      const v=draw(i,j), f=frac(i,j), ix=Math.floor(f*4), [px,py]=this.point(i,j);
      if(px<-2*s||px>w+2*s||py<-2*s||py>h+2*s)continue;
      const shade=tileIsWater(v)?(v===3?'#688c75':water[ix]):v>=240&&v<827?['#9bb481','#b1bca2','#bfb392'][style(v)]:land[ix];
      // Tiny overlap avoids subpixel cracks between projected tiles.
      poly(c,this.face(i,j,1.035,1.035),shade);
      if(v===2&&f>.88&&s>3){line(c,[this.point(i+.09,j+.43),this.point(i+.46,j+.43)],'#649197',.72);}
      if(v>=21&&v<=43 || v===0&&f>.959){
        decor.push([i,j,0,f]);continue;
      }
      if(v>=64&&v<=206){
        const mid=this.point(i+.5,j+.5);
        for(const [di,dj] of [[-1,0],[1,0],[0,-1],[0,1]]) if(valid(i+di,j+dj)){
          const n=draw(i+di,j+dj);
          if(n>=64&&n<=206)line(c,[mid,this.point(i+.5+di*.52,j+.5+dj*.52)],'#4b5550',s*.29);
        }
        c.fillStyle='#59655b';c.beginPath();c.ellipse(mid[0],mid[1],s*.17,s*.13,0,0,7);c.fill();
      }else if(v>=208&&v<=238){
        const mid=this.point(i+.5,j+.5);
        for(const [di,dj] of [[-1,0],[1,0],[0,-1],[0,1]])if(valid(i+di,j+dj)&&draw(i+di,j+dj)>=208&&draw(i+di,j+dj)<=238)line(c,[mid,this.point(i+.5+di*.54,j+.5+dj*.54)],'#795c48',Math.max(1,s*.10));
        if(v<=222)line(c,[mid,[mid[0],mid[1]-s*.51]],'#4e493a',1.2);
      } else if(lot(v)){
        decor.push([i,j,v,f]);
      } else if(v>=240&&v<=248||v>=423&&v<=431||v>=612&&v<=620){
        line(c,[...this.face(i+.11,j+.11,.78,.78),this.point(i+.11,j+.11)],['#729360','#829f9a','#b39979'][style(v)],.65);
      }
    }
    decor.sort((a,b)=>(a[0]+a[1])-(b[0]+b[1]));
    for(const [i,j,v,f] of decor){
      if(v===0){this.tree(i,j,f);continue;}
      const t=style(v),q=t===2 ? .78 : .64;
      poly(c,this.face(i+.25,j+.19,.71,.74),'#6d8162');
      this.prism(i+.1,j+.13,q,q,s*(v<261 ? .46+f*.16 : t===1 ? .65+f*.86 : t===2 ? .39+f*.41 : .57+f*.78),themes[t]);
    }
    if(mouse&&mouse.width){
      const x=mouse.x-(mouse.width>2?1:0),y=mouse.y-(mouse.height>2?1:0);
      const corners=this.face(x,y,mouse.width,mouse.height);
      c.globalAlpha=.24;poly(c,corners,'#e0faac');c.globalAlpha=1;line(c,[...corners,corners[0]],'#e0faac',2);
    }
    if(this.overview){
      const g=c.createLinearGradient(0,0,w,0);g.addColorStop(0,'#10271dc0');g.addColorStop(.65,'#10271d00');c.fillStyle=g;c.fillRect(0,0,w,h);
      c.fillStyle='#edf7dd'; c.font='700 13px system-ui'; c.fillText('COMMEWIJNE RIVER',18,h-24);
      c.fillStyle='#a6cbb9'; c.font='11px system-ui'; c.fillText('05°52′ N  /  55°00′ W',18,h-10);
    }
  }
}
