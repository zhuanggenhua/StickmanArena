# Gentle film response: keep periphery dark and halate bright stone
S.use_nodes=True
cn=S.node_tree.nodes;cn.clear()
def comp(kind,x,y):
    n=cn.new('CompositorNode'+kind);n.location=(x,y);return n
def cbind(n,i,o,index=0):
    S.node_tree.links.new(o.outputs[index],n.inputs[i])
rr=comp('RLayers',-750,350)
blur=comp('Blur',-495,40);blur.filter_type='FAST_GAUSS';blur.use_relative=True;blur.factor_x=6.5;blur.factor_y=6.5;cbind(blur,0,rr)
hl=comp('MixRGB',-194,280);hl.blend_type='ADD';hl.inputs[0].default_value=.037;cbind(hl,1,rr);cbind(hl,2,blur)
v=comp('EllipseMask',-720,-230);v.x=.50;v.y=.52;
v.mask_width=.99;v.mask_height=.54
fade=comp('Blur',-416,-240);fade.filter_type='FAST_GAUSS';fade.use_relative=True;fade.factor_x=19;fade.factor_y=26;cbind(fade,0,v)
lc=comp('MixRGB',-86,-160);cbind(lc,0,fade);lc.inputs[1].default_value=(.34,.43,.54,1);lc.inputs[2].default_value=(1.1,1.05,1.01,1)
vign=comp('MixRGB',193,272);vign.blend_type='MULTIPLY';vign.inputs[0].default_value=.94;cbind(vign,1,hl);cbind(vign,2,lc)
out=comp('Composite',550,265);cbind(out,0,vign)

