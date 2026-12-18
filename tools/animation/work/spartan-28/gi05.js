// Coordinates are in the top-left origin of 05_SPR. Keep all original vertex data.
function giMaterial(original) {
  const sheet=document.createElement('canvas');
  sheet.width=original.width; sheet.height=original.height;
  const ctx=sheet.getContext('2d');
  ctx.drawImage(original,0,0);
  const ink='#09070b',blue='#172d75',orange='#ff771b',shadow='#db520f';
  function shape(d,color,line=0){
    const path=new Path2D(d);
    if(color){ctx.fillStyle=color;ctx.fill(path)}
    if(line){ctx.lineWidth=line;ctx.strokeStyle=ink;ctx.stroke(path)}
  }
  ctx.lineJoin='round';ctx.lineCap='round';
  ctx.clearRect(51,386,204,368);
  // One continuous fabric panel from collar to hem. Waist follows the coat skin.
  const coat='M80 446 Q98 417 141 416 Q188 411 204 445 L211 491 Q198 518 204 571 L205 599 Q214 618 227 656 Q169 683 69 661 Q79 626 91 602 L93 568 Q104 526 80 487Z';
  shape(coat,orange);
  ctx.save();ctx.clip(new Path2D(coat));
  shape('M85 459 Q104 480 108 523 L118 558 Q154 570 194 545 L205 524 L209 583 L77 579Z M89 600 L120 611 Q91 633 91 673 L60 668Z M190 605 L221 655 L234 652 L211 604Z',shadow);
  // Soft overlap and the small white neckline visible under the unmodified head.
  shape('M106 423 Q148 409 190 420 L152 505Z',blue,4.5);
  shape('M106 417 L191 411 L179 443 Q145 465 119 443Z','#fff',4);
  shape('M185 430 Q157 500 108 572',null,4.3);
  shape('M128 565 L158 529 Q143 555 136 566Z M192 568 L205 546 L201 566Z M98 474 Q110 493 100 529Z', '#54210c');
  shape('M115 600 Q109 618 103 639 L109 608Z M132 604 L129 626 L126 605Z M173 601 Q177 621 190 635 L180 602Z', '#a6390a');
  ctx.restore();
  shape(coat,null,11);
  shape('M90 557 Q145 572 206 554 C213 554 213 564 210 571 Q214 580 211 587 Q215 598 209 604 Q157 619 88 605 Q82 600 86 590 Q82 581 87 574 Q83 564 90 557Z',blue,8);
  shape('M88 575 Q143 589 210 570 M87 591 Q147 605 211 587',null,2.6);
  shape('M91 568 Q122 572 153 572 Q120 576 91 571Z M108 589 Q153 590 204 577 Q165 592 108 589Z','#314b9c');
  ctx.beginPath();ctx.arc(176,521,23,0,2*Math.PI);
  ctx.fillStyle='#fff';ctx.fill();ctx.strokeStyle=ink;ctx.lineWidth=4;ctx.stroke();
  ctx.fillStyle=ink;ctx.font='bold 36px "Microsoft YaHei", sans-serif';
  ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText('悟',176,523);
  // Keep the existing sleeve alpha. The two cuffs end before the hands.
  ctx.save();
  ctx.globalCompositeOperation='source-atop';
  for(const y of [233,305]){
    ctx.fillStyle=blue;ctx.fillRect(298,y+4,48,30);
  }
  ctx.restore();
  const sleeves=ctx.getImageData(0,0,198,334), b=sleeves.data;
  for(let i=0;i<b.length;i+=4){
    const x=i/4%198,y=Math.floor(i/792);
    const v=b[i]/255, edge=y>185?y-.61*x-231+.003*(x-61)**2:y+.65*x-173+.003*(x-107)**2;
    const rgb=edge<0?[255,119,27]:edge<5?[8,7,15]:[23,45,117];
    for(let c=0;c<3;c++)b[i+c]=v*rgb[c];
  }
  ctx.putImageData(sleeves,0,0);
  // The stock lab coat hides this open seam. It becomes visible on arm lifts.
  ctx.save();
  ctx.globalCompositeOperation='source-atop';
  shape('M115 200 Q116 234 113 271',null,10);
  ctx.restore();
  return sheet;
}
function giRenderer(canvas,atlas){
  const body=rig.draw.find(o=>o.node===35);
  return new Renderer(canvas,{...atlas,gi:giMaterial(atlas[geometry[body.mesh].texture])});
}
function giPieces(pieces,dressed){
  const out=[];
  for(const part of pieces){
    const n=part.part.node;
    if(n===11||n===34)continue;
    if(!dressed && [14,20,35].includes(n))continue;
    out.push(dressed && [14,20,35,45,46].includes(n)
      ? {...part,mesh:{...part.mesh,texture:'gi'}} : part);
  }
  return out;
}
