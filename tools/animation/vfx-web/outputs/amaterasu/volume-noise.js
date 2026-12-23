/* Periodic 3D density noise, generated once and uploaded as a 3D texture. */
(() => {
  'use strict';let data;
  function generate(){
    const size=64,out=new Uint8Array(size**3),fade=t=>t*t*(3-2*t),mix=(a,b,t)=>a+(b-a)*t;
    const grids=[4,8,16].map((n,oct)=>{
      const values=new Float32Array(n**3);let seed=0x51f15e+oct*923;
      for(let i=0;i<values.length;i++){seed^=seed<<13;seed^=seed>>>17;seed^=seed<<5;values[i]=(seed>>>0)/4294967296;}
      return {n,values};
    });
    for(let z=0;z<size;z++)for(let y=0;y<size;y++)for(let x=0;x<size;x++){
      let value=0;
      for(let oct=0;oct<grids.length;oct++){
        const {n,values}=grids[oct],px=x*n/size,py=y*n/size,pz=z*n/size;
        const ix=Math.floor(px),iy=Math.floor(py),iz=Math.floor(pz),fx=fade(px-ix),fy=fade(py-iy),fz=fade(pz-iz);
        const at=(a,b,c)=>values[(a%n)+n*((b%n)+n*(c%n))];
        const front=mix(mix(at(ix,iy,iz),at(ix+1,iy,iz),fx),mix(at(ix,iy+1,iz),at(ix+1,iy+1,iz),fx),fy);
        const back=mix(mix(at(ix,iy,iz+1),at(ix+1,iy,iz+1),fx),mix(at(ix,iy+1,iz+1),at(ix+1,iy+1,iz+1),fx),fy);
        value+=mix(front,back,fz)*[.60,.28,.12][oct];
      }
      out[x+size*(y+size*z)]=Math.round(value*255);
    }
    return out;
  }
  window.createAmaterasuVolumeNoise=gl=>{
    data??=generate();const texture=gl.createTexture();gl.activeTexture(gl.TEXTURE3);gl.bindTexture(gl.TEXTURE_3D,texture);
    gl.pixelStorei(gl.UNPACK_ALIGNMENT,1);gl.texImage3D(gl.TEXTURE_3D,0,gl.R8,64,64,64,0,gl.RED,gl.UNSIGNED_BYTE,data);
    for(const axis of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T,gl.TEXTURE_WRAP_R])gl.texParameteri(gl.TEXTURE_3D,axis,gl.REPEAT);
    for(const filter of [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER])gl.texParameteri(gl.TEXTURE_3D,filter,gl.LINEAR);
    return texture;
  };
})();
