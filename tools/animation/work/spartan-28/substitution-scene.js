    const release=.52,muzzle=target-dir*42,contactX=x+dir*18;
    const contact=release+Math.abs(muzzle-contactX)/900;
    const vanish=contact-.04,age=t-vanish;
    const front=window.substitutionSmoke(c,x,y-60,age+.035);
    enemy(target,y,t>=release-.1&&age<.67?'attack':'idle');
    // Both fighters keep their original side, position and facing.
    if(age<0)actor(x,y,'idle',{alpha:1-ease(phase(age,-.035,0))});
    if(age>=0&&age<.55){
      const im=strips['sub-log'],w=110,h=w*im.height/im.width;
      const angle=-dir*(1-ease(phase(age,.165,.535)));
      const extent=Math.abs(Math.sin(angle))*w/2+Math.abs(Math.cos(angle))*h/2;
      const cy=Math.min(y+1-extent,y-73+96*phase(age,.14,.60)**2);
      c.save();c.globalAlpha=1-ease(phase(age,.39,.55));
      c.translate(x+dir*8*ease(phase(age,.14,.42)),cy);c.rotate(angle);
      c.drawImage(im,-w/2,-h/2,w,h);c.restore();
    }
    if(age>=.5)actor(x,y,'idle',{alpha:ease(phase(age,.5,.68))});
    if(t>=release&&t<contact)orb(muzzle-dir*900*(t-release),hand,.6,30);
    front();
    if(t>=contact)burst(contactX,hand,phase(t,contact,contact+.22),1.25);
    c.restore();
  };
