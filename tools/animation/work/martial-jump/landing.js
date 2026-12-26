// AIR 17100, emitted by the landing helper. The caller owns the event clock.
async function createJumpLanding(T, scene, study, unitsPerSourcePixel) {
  const {first,offset,cels,sequence} = study.landing;
  if (cels.length !== 7 || sequence.length !== 10 || !(unitsPerSourcePixel > 0)) {
    throw new Error('请复核 17100 的源帧、时序和地面比例');
  }

  async function makeFrame({src,x:pivotX,y:pivotY,w,h}) {
    const image = new Image();
    image.src = src;
    await image.decode();
    if (w !== image.naturalWidth || h !== image.naturalHeight) throw Error('薄环尺寸与原帧不符');
    const canvas = document.createElement('canvas');
    canvas.width = w;
    canvas.height = h;
    const ctx = canvas.getContext('2d');
    ctx.drawImage(image, 0, 0);
    const pixels = ctx.getImageData(0, 0, w, h).data;
    const map = new T.CanvasTexture(canvas);
    map.colorSpace = T.SRGBColorSpace;
    map.anisotropy = 8;

    // The centre of the brush is ~9 px ahead of its SFF axis. The last cel
    // is cropped at the bottom, so h/2 would shift the final fragments.
    const centre = pivotX + 9;

    // Inferred ground projection, fitted to the full rims, not to the camera
    // used for playback. Cel 3 spans -16..+24 vertically at a width of 164.
    // Preserve its perspective and irregular tears while undoing foreshortening.
    const sin = .238, cos = Math.sqrt(1 - sin * sin), k = .0025;
    const geometry = new T.PlaneGeometry(w, h, w, h);
    const positions = geometry.attributes.position;
    const covered = (x, y) => x >= 0 && y >= 0 && x < w && y < h
      ? pixels[4 * (y * w + x) + 3] / 255 : 0;
    for (let y = 0; y <= h; ++y) {
      for (let x = 0; x <= w; ++x) {
        const coverage = (covered(x-1,y-1) + covered(x,y-1) + covered(x-1,y) + covered(x,y)) / 4;
        // A subpixel ridge only at actual broken edges. Compensate depth so
        // its projection from the inferred source viewpoint stays registered.
        const lift = 3 * coverage * (1 - coverage);
        const v = y - pivotY;
        const z = (v * (1 - k * lift * sin / cos) + lift * cos) / (sin + k * v);
        const scale = 1 - k * (z + lift * sin / cos);
        positions.setXYZ(y * (w + 1) + x, centre - pivotX + (x - centre) * scale, lift, z);
      }
    }
    geometry.computeBoundingSphere();
    return {geometry, map};
  }

  const data = await Promise.all(cels.map(makeFrame));
  const material = new T.ShaderMaterial({
    uniforms: {cel: {value: data[0].map}},
    transparent: true, depthWrite: false, toneMapped: false,
    vertexShader: `
      varying vec2 tex;
      void main() {
        tex = uv;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.);
      }`,
    fragmentShader: `
      uniform sampler2D cel;
      varying vec2 tex;
      void main() {
        // The source is binary alpha on clear black. Recover the straight
        // colour after GPU filtering to avoid a dark seam on the pale floor.
        // Reconstruct the transparent edge in texel space. At the low camera
        // angle a single source pixel can span several screen pixels.
        vec2 d = .44 / vec2(textureSize(cel, 0));
        vec4 ink = .36 * texture2D(cel, tex)
          + .16 * (texture2D(cel, tex + d) + texture2D(cel, tex - d)
                 + texture2D(cel, tex + vec2(-d.x,d.y))
                 + texture2D(cel, tex + vec2(d.x,-d.y)));
        vec4 soft = texture2D(cel, tex, 1.65);
        float glow = .17 * smoothstep(.55, .93, soft.g / max(soft.a, .001))
                     * soft.a * (1. - ink.a);
        float alpha = ink.a + glow;
        if (alpha < .001) discard;
        gl_FragColor = vec4((ink.rgb + vec3(1., .91, .79) * glow) / alpha, alpha);
        #include <colorspace_fragment>
      }`
  });
  const mesh = new T.Mesh(data[0].geometry, material);
  mesh.name = '17100 · 落地薄环';
  mesh.renderOrder = 20; // over the shadow, under the actor
  mesh.visible = false;
  scene.add(mesh);

  function show(t, enabled, facing) {
    const frame = data[sequence[t-first]];
    mesh.visible = Boolean(enabled && frame);
    if (!mesh.visible) return;
    const unit = unitsPerSourcePixel;
    mesh.geometry = frame.geometry;
    material.uniforms.cel.value = frame.map;
    mesh.scale.set(facing * unit, unit, unit);
    mesh.position.set(offset * facing * unit, .004, 0);
  }

  function dispose() {
    scene.remove(mesh);
    for (const frame of data) {
      frame.geometry.dispose();
      frame.map.dispose();
    }
    material.dispose();
  }
  return {show, dispose};
}
