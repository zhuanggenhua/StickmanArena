// Read-only execution adapter for uploaded WebGL emitters, including texture data.
const crypto=require('node:crypto'),assert=require('node:assert/strict');
module.exports=function recorder(options={}){
 const programs=[],blobs=[],blobMap=new Map(),buffers=new Map(),enabled=new Set(),textures=new Map();
 let active,vao=null,bindings={},draws=[],depthWrite=true,cull='BACK',front='CCW',blend=['ONE','ONE_MINUS_SRC_ALPHA'],unit=0;
 const textureBindings={};
 function save(data){const bytes=Buffer.from(data.buffer,data.byteOffset,data.byteLength),hash=crypto.createHash('sha256').update(bytes).digest('hex');if(!blobMap.has(hash)){blobMap.set(hash,blobs.length);blobs.push(Buffer.from(bytes));}return blobMap.get(hash);}
 function uniform(location,...values){location.program.uniforms[location.name]=values.length===1?values[0]:values;}
 const array=(u,a)=>uniform(u,Array.from(a));
 function draw(mode,first,count,instances=1,indexed=false,type=null,offset=0){
  if(!count||!instances)return;assert(mode==='TRIANGLES'||options.triangleStrip&&mode==='TRIANGLE_STRIP');
  const attributes={};for(const [slot,a] of Object.entries(vao?.attributes??{}))attributes[slot]={...a,buffer:save(buffers.get(a.buffer))};
  const element=indexed?{buffer:save(buffers.get(vao.element)),type,offset}:null;
  const samples={};for(const [slot,texture] of Object.entries(textureBindings))if(textures.has(texture))samples[slot]=textures.get(texture);
  draws.push({program:active.id,mode,first,count,instances,attributes,element,depthWrite,depthTest:enabled.has('DEPTH_TEST'),cull:enabled.has('CULL_FACE')?cull:null,front,blend:[...blend],textures:samples,uniforms:JSON.parse(JSON.stringify(active.uniforms))});
 }
 const gl=new Proxy({drawingBufferWidth:960,drawingBufferHeight:400,
  createShader:type=>({type}),shaderSource:(shader,source)=>{shader.source=source;},compileShader:()=>{},getShaderParameter:()=>true,
  createProgram:()=>({uniforms:{}}),attachShader:(program,shader)=>{program[shader.type==='VERTEX_SHADER'?'vertex':'fragment']=shader.source;},
  linkProgram:program=>{program.id=programs.length;programs.push(program);},getProgramParameter:()=>true,
  createVertexArray:()=>({attributes:{}}),bindVertexArray:v=>{vao=v;},createBuffer:()=>({}),
  bindBuffer:(kind,buffer)=>{bindings[kind]=buffer;if(kind==='ELEMENT_ARRAY_BUFFER'&&vao)vao.element=buffer;},
  bufferData:(kind,data)=>{assert(ArrayBuffer.isView(data));buffers.set(bindings[kind],data.slice());},
  enableVertexAttribArray:()=>{},vertexAttribPointer:(slot,size,type,normalized,stride,offset)=>{assert.equal(type,'FLOAT');assert(!normalized);vao.attributes[slot]={size,stride,offset,buffer:bindings.ARRAY_BUFFER,divisor:0};},
  vertexAttribDivisor:(slot,divisor)=>{vao.attributes[slot].divisor=divisor;},
  useProgram:p=>{active=p;},getUniformLocation:(program,name)=>({program,name}),
  uniform1f:uniform,uniform1i:uniform,uniform2f:uniform,uniform3f:uniform,uniform4f:uniform,
  uniform1fv:array,uniform2fv:array,uniform3fv:array,uniform4fv:array,uniformMatrix4fv:(u,_transpose,a)=>array(u,a),
  enable:k=>enabled.add(k),disable:k=>enabled.delete(k),depthMask:v=>{depthWrite=v;},cullFace:v=>{cull=v;},frontFace:v=>{front=v;},blendFunc:(a,b)=>{blend=[a,b];},blendFuncSeparate:(a,b)=>{blend=[a,b];},
  drawArrays:(mode,first,count)=>draw(mode,first,count),drawArraysInstanced:(mode,first,count,n)=>draw(mode,first,count,n),drawElements:(mode,count,type,offset)=>draw(mode,0,count,1,true,type,offset),
  createTexture:()=>({}),activeTexture:u=>{unit=Number(String(u).replace('TEXTURE',''));},bindTexture:(kind,texture)=>{bindings[kind]=texture;textureBindings[unit]=texture;},
  texImage2D:(kind,_level,_internal,...args)=>{
   const image=args.at(-1);
   if(options.byteTextures&&ArrayBuffer.isView(image))textures.set(bindings[kind],{kind:'2d',format:_internal,width:args[0],height:args[1],buffer:save(image)});
   else {assert(image?.source,'Use an existing uploaded image, with its source file identified');textures.set(bindings[kind],{kind:'2d',source:image.source});}
  },
  texImage3D:(kind,_level,format,width,height,depth,_border,_format,type,data)=>{
   assert.equal(type,'UNSIGNED_BYTE');textures.set(bindings[kind],{kind:'3d',format,width,height,depth,buffer:save(data)});
  },
 },{get:(o,k)=>k in o?o[k]:k===k.toUpperCase()?k:(()=>{})});
 const compile=(_gl,vertex,fragment)=>{const p={id:programs.length,vertex,fragment,uniforms:{}};programs.push(p);return p;};
 return {gl,compile,programs,blobs,reset(){draws=[];},draws(){return draws;},blocks(){let offset=0;return blobs.map(bytes=>{const block={offset,length:bytes.length};offset+=bytes.length;return block;});}};
};
