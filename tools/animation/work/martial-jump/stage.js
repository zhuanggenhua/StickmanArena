// The court and the jumping rig use the same perspective, with +Z toward the audience.
async function createJumpStage(container, study) {
  const T = TournamentThree;
  const court = await makeTournament();
  const {camera, renderer} = court;
  const canvas = renderer.domElement;
  const width = 1600, height = 900;
  renderer.setSize(width, height, false);
  Object.assign(canvas.style, {display: 'block', width: '100%', height: '100%'});
  canvas.setAttribute('aria-label', study.label || '武道会擂台 · 龙珠舞装原地跳跃');

  // Capture the actual ring geometry once per camera setup. The close view
  // moves a crop of this same projection, so tracking never re-renders the hall.
  const backdrop = new T.WebGLRenderTarget(width, height, {
    samples: 4, colorSpace: renderer.outputColorSpace
  });
  const scene = new T.Scene();
  // Leave the floor at full resolution. Use a slightly softer mip on the
  // distant stands and lettering so they don't cut across the silhouette.
  backdrop.texture.generateMipmaps = true;
  const background = new T.Mesh(new T.PlaneGeometry(2, 2), new T.ShaderMaterial({
    uniforms: {
      hall: {value: backdrop.texture},
      offset: {value: backdrop.texture.offset},
      repeatUV: {value: backdrop.texture.repeat},
      floorLine: {value: .4}
    },
    depthTest: false, depthWrite: false, toneMapped: false,
    vertexShader: `
      varying vec2 v;
      uniform vec2 offset, repeatUV;
      void main(){
        v=offset+uv*repeatUV;
        gl_Position=vec4(position.xy,0.,1.);
      }`,
    fragmentShader: `
      varying vec2 v;
      uniform sampler2D hall;
      uniform float floorLine;
      void main(){
        float farField=smoothstep(floorLine-.04,floorLine+.18,v.y);
        vec3 c=texture2D(hall,v,farField*1.95).rgb;
        gl_FragColor=vec4(mix(c,vec3(.62,.73,.92),farField*.09),1.);
        #include <colorspace_fragment>
      }`
  }));
  background.frustumCulled = false;
  scene.add(background);
  const units = .019;
  const [actor, ring] = await Promise.all([
    createRigActor(T, scene, study, units / (study.modelPerHeight ?? 1.90)),
    createJumpLanding(T, scene, study, units, camera)
  ]);

  const shade = document.createElement('canvas');
  shade.width = shade.height = 128;
  const ink = shade.getContext('2d');
  const soft = ink.createRadialGradient(64, 64, 0, 64, 64, 64);
  soft.addColorStop(0, '#1a152c');
  soft.addColorStop(.56, '#1a152cd0');
  soft.addColorStop(1, '#1a152c00');
  ink.fillStyle = soft;
  ink.fillRect(0, 0, 128, 128);
  const map = new T.CanvasTexture(shade);
  // CanvasTexture provides the mipmap filter of this shared Three build.
  backdrop.texture.minFilter = map.minFilter;
  map.colorSpace = T.SRGBColorSpace;
  const shadow = new T.Mesh(new T.PlaneGeometry(2.18, 1.06),
    new T.MeshBasicMaterial({map, transparent: true, depthWrite: false}));
  shadow.rotation.x = -Math.PI / 2;
  shadow.position.y = .002;
  shadow.renderOrder = 0;
  scene.add(shadow);

  let cachedAngle, last;
  function frameCamera(view, lift) {
    const angle = view === 'angle';
    camera.clearViewOffset();
    if (cachedAngle !== angle) {
      const yaw = (angle ? 30 : 0) * Math.PI / 180;
      const pitch = (angle ? 12 : 5) * Math.PI / 180;
      const extra = Math.max(0, Math.max(...study.height)*units - 2.35);
      const distance = (angle ? 9.1 : 9.9) + extra * 2.08;
      const radius = distance * Math.cos(pitch);
      const focus = 2.27 + extra * .5;
      camera.position.set(radius * Math.sin(yaw), focus + distance * Math.sin(pitch),
                          radius * Math.cos(yaw));
      camera.lookAt(0, focus, 0);
      camera.aspect = width / height;
      camera.fov = angle ? 37 : 33.2;
      camera.near = .2;
      camera.updateProjectionMatrix();
      camera.updateMatrixWorld();
      background.material.uniforms.floorLine.value = angle ? .52 : .38;
      renderer.setRenderTarget(backdrop);
      renderer.render(court.scene, camera);
      renderer.setRenderTarget(null);
      cachedAngle = angle;
    }
    const crop = view === 'close' ? (study.closeCrop || .655) : 1;
    const left = (1 - crop) * .5;
    let top = 0;
    if (view === 'close') {
      const centre = new T.Vector3(0, lift + 1.32, 0).project(camera);
      top = Math.min(1 - crop, Math.max(0, (1 - centre.y - crop) * .5));
      camera.setViewOffset(width, height, width * left, height * top, width * crop, height * crop);
    }
    // Texture coordinates run up from the bottom; view offsets run down from the top.
    backdrop.texture.repeat.set(crop, crop);
    backdrop.texture.offset.set(left, 1 - top - crop);
  }

  function show(t, {view = 'front', facing = 1, fx = true, bones = false} = {}) {
    const heightPx = study.height[t];
    if (!Number.isInteger(t) || !Number.isFinite(heightPx)) throw new RangeError('跳跃帧超出曝光表');
    const lift = heightPx * units;
    frameCamera(view, lift);
    shadow.material.opacity = .48 / (1 + lift * .61);
    shadow.scale.setScalar(1 + lift * .15);
    actor.show(t, {facing, bones, height: lift, camera});
    ring.show(t, fx, facing);
    renderer.render(scene, camera);
    last = {t, view, facing, fx, bones};
  }
  canvas.addEventListener('webglcontextrestored', () => {
    cachedAngle = undefined;
    if (last) show(last.t, last);
  });
  container.appendChild(canvas);
  return {show, camera, scene, court, renderer, canvas, actor, ring, shadow};
}
