(() => {
  "use strict";

  const canvas = document.getElementById("stage");
  const hud = document.getElementById("hud");
  const gl = canvas.getContext("webgl2", { alpha: false, antialias: true, premultipliedAlpha: false });

  if (!gl) {
    hud.textContent = "当前浏览器不支持 WebGL2，请使用最新版 Chrome / Edge 打开。";
    return;
  }

  // --- Shaders ---
  const VS = `#version 300 es
  precision highp float;

  layout(location = 0) in vec2 a_uv;

  uniform vec4 u_rect;       // x_center, y_center, width, height (in world units, aspect 16:9 => x in [-1.778, 1.778], y in [-1, 1])
  uniform float u_z;         // depth plane (negative = farther, positive = closer)
  uniform vec2 u_cam;        // camYaw, camPitch
  uniform vec2 u_camVel;     // camera velocity for Live2D-like secondary physics lag
  uniform float u_depthScale;
  uniform float u_swayScale;
  uniform float u_time;
  uniform float u_explode;   // 0..1 exploded layer inspection
  uniform float u_explodeIdx;// layer index for exploded spacing
  uniform int u_deformMode;  // 0=static, 1=hoses, 2=veins, 3=skirt, 4=torso, 5=head, 6=arm, 7=halo/heart
  uniform float u_rot;       // rigid rotation (radians) around u_pivot
  uniform vec2 u_pivot;      // pivot in local uv [0..1]
  uniform float u_attack;    // 0..1 attack windup/strike
  uniform float u_hit;       // 0..1 hit recoil
  uniform float u_pulse;     // 0..1 heart pulse

  out vec2 v_uv;
  out float v_facing;
  out float v_depthTint;

  void main() {
    v_uv = a_uv;
    vec2 local = (a_uv - u_pivot) * u_rect.zw;

    // 1. Live2D-style vertex deformation in local plane
    vec2 disp = vec2(0.0);
    float localZ = 0.0;
    float s = u_swayScale;

    if (u_deformMode == 1) {
      // Rear maroon hoses: slow organic breathing
      float breath = sin(u_time * 1.9 + a_uv.y * 4.0) * 0.012 * s;
      disp.x += (a_uv.x - 0.5) * breath * 1.4;
      disp.y += cos(u_time * 1.6 + a_uv.x * 3.0) * 0.008 * s;
    } else if (u_deformMode == 2) {
      // Central dangling crimson veins: asynchronous tentacle writhe from waist downward
      float w = smoothstep(0.45, 0.96, a_uv.y);
      float wave1 = sin(u_time * 2.8 - a_uv.y * 11.0 + a_uv.x * 9.0);
      float wave2 = cos(u_time * 1.9 - a_uv.y * 7.0 - a_uv.x * 6.0);
      disp.x += (wave1 * 0.016 + wave2 * 0.008 - u_camVel.x * 0.045) * w * s;
      disp.y += sin(u_time * 2.2 + a_uv.x * 8.0) * 0.005 * w * s;
    } else if (u_deformMode == 3) {
      // Layered ivory skirt armor & blue drapery: flowing cloth wave + physics drag
      float w = smoothstep(0.40, 0.98, a_uv.y);
      float side = (a_uv.x - 0.5);
      float sway = sin(u_time * 2.0 - a_uv.y * 6.5 + side * 4.0) * 0.015;
      float flare = sin(u_time * 1.5 - a_uv.y * 4.0) * 0.014 * side;
      disp.x += (sway + flare - u_camVel.x * 0.06) * w * s;
      disp.y += (cos(u_time * 2.0 - a_uv.y * 5.0) * 0.006 - u_camVel.y * 0.025) * w * s;
      // Subtle 3D cylindrical curvature of skirt
      localZ += (0.20 - abs(side) * 0.45) * w * 0.06 * u_depthScale;
    } else if (u_deformMode == 4) {
      // Ribcage torso & right articulated arm: breathing + subtle hand float
      float chestMask = smoothstep(0.58, 0.25, a_uv.y) * smoothstep(0.10, 0.28, a_uv.y);
      float breath = sin(u_time * 2.3) * 0.010 * s + u_pulse * 0.016;
      disp.x += (a_uv.x - 0.48) * breath * chestMask;
      disp.y += -breath * 0.8 * chestMask;
      // Right arm gentle floating sway (viewer's right: u > 0.62)
      float armMask = smoothstep(0.58, 0.72, a_uv.x) * smoothstep(0.24, 0.60, a_uv.y);
      disp.y += sin(u_time * 2.1 - 0.8) * 0.012 * armMask * s;
      disp.x += cos(u_time * 1.7) * 0.006 * armMask * s;
      // Cylindrical ribcage bulge
      float cx = (a_uv.x - 0.49) * 2.2;
      localZ += max(0.0, 1.0 - cx * cx) * chestMask * 0.05 * u_depthScale;
    } else if (u_deformMode == 5) {
      // Head & tall gothic mitre crown: Live2D-style 3D head turn & subtle tilt
      float hMask = smoothstep(0.28, 0.02, a_uv.y);
      float yaw = u_cam.x * u_depthScale;
      float pitch = u_cam.y * u_depthScale;
      // Perspective turn: crown tips shift more than chin
      disp.x += yaw * 0.055 * hMask;
      disp.y += pitch * 0.028 * hMask + sin(u_time * 2.3 - 0.4) * 0.006 * s;
      // Subtle foreshortening squeeze when turning
      local.x *= (1.0 - abs(yaw) * 0.06);
      // Slight 3D tilt rotation around neck
      float tilt = -yaw * 0.065 + sin(u_time * 1.4) * 0.018 * s;
      float ct = cos(tilt), st = sin(tilt);
      local = mat2(ct, -st, st, ct) * local;
    }

    // 2. Rigid rotation around pivot (for weapon arm, halo, hit recoil)
    float rot = u_rot;
    if (rot != 0.0) {
      float cr = cos(rot), sr = sin(rot);
      local = mat2(cr, -sr, sr, cr) * local;
    }

    vec2 worldXY = u_rect.xy + local + disp;
    float z = u_z * u_depthScale + localZ;

    // Hit recoil & attack lunge on boss layers (z > -0.48)
    if (u_z > -0.48) {
      worldXY.x += u_hit * 0.045 - u_attack * 0.035;
      worldXY.y += sin(u_time * 2.3) * 0.014 * s;
    }

    // 3. Exploded 3D layer view
    float effYaw = mix(u_cam.x, -0.56 + u_cam.x * 0.45, u_explode);
    float effPitch = mix(u_cam.y, 0.08 + u_cam.y * 0.35, u_explode);
    if (u_explode > 0.001) {
      z = mix(z, (u_explodeIdx - 4.5) * 0.24, u_explode);
      worldXY.x = mix(worldXY.x, worldXY.x * 0.78 + (u_explodeIdx - 4.5) * 0.13, u_explode);
    }

    // 4. Perspective 3D camera transform
    vec3 p = vec3(worldXY.x, worldXY.y, z);
    // Rotate around Y (yaw) and X (pitch) around boss center (z = 0)
    float cy = cos(effYaw * 0.32), sy = sin(effYaw * 0.32);
    float cp = cos(effPitch * 0.22), sp = sin(effPitch * 0.22);

    vec3 p1 = vec3(p.x * cy + p.z * sy, p.y, -p.x * sy + p.z * cy);
    vec3 p2 = vec3(p1.x, p1.y * cp - p1.z * sp, p1.y * sp + p1.z * cp);

    float camDist = 3.2;
    float denom = max(0.6, camDist - p2.z);
    float persp = camDist / denom;

    // Aspect 16:9 => x divided by 1.77778
    vec2 ndc = vec2((p2.x * persp) / 1.7777778, p2.y * persp);

    // Map Z into [-1, 1] for depth ordering (we still draw back-to-front)
    gl_Position = vec4(ndc, clamp(-p2.z * 0.1, -0.95, 0.95), 1.0);
    v_facing = effYaw * 0.7 + effPitch * 0.4;
    v_depthTint = clamp((z + 1.2) / 1.8, 0.0, 1.0);
  }
  `;

  const FS = `#version 300 es
  precision highp float;

  in vec2 v_uv;
  in float v_facing;
  in float v_depthTint;

  uniform sampler2D u_tex;
  uniform float u_alpha;
  uniform float u_sheen;
  uniform float u_glow;
  uniform float u_wire;
  uniform float u_explode;
  uniform vec3 u_tint;

  out vec4 outColor;

  void main() {
    if (u_wire > 0.5) {
      outColor = vec4(0.49, 0.87, 0.84, 0.32);
      return;
    }
    vec4 c = texture(u_tex, v_uv);
    // Exploded view thin amber border frame to visualize layer bounds
    if (u_explode > 0.05) {
      float edge = min(min(v_uv.x, 1.0 - v_uv.x), min(v_uv.y, 1.0 - v_uv.y));
      if (edge < 0.0045) {
        outColor = vec4(1.0, 0.82, 0.54, u_explode * 0.55);
        return;
      }
    }
    if (c.a < 0.02) discard;

    vec3 col = c.rgb * u_tint;

    // 2.5D directional gilded specular sheen across bright gold & ivory highlights
    if (u_sheen > 0.001) {
      float lum = dot(col, vec3(0.299, 0.587, 0.114));
      float band = exp(-pow((v_uv.x - (0.5 + v_facing * 0.38)) * 3.8, 2.0));
      float goldBoost = smoothstep(0.42, 0.88, lum) * band * u_sheen;
      col += vec3(1.0, 0.88, 0.62) * goldBoost * 0.28;
    }

    // Heart / attack emissive glow
    col += vec3(1.0, 0.78, 0.40) * u_glow * 0.35;

    outColor = vec4(col, c.a * u_alpha);
  }
  `;

  // Particle shader (additive sacred gold motes)
  const P_VS = `#version 300 es
  precision highp float;
  layout(location = 0) in vec4 a_seed; // x, y, z, size
  uniform float u_time;
  uniform vec2 u_cam;
  uniform float u_depthScale;
  uniform float u_explode;
  out float v_alpha;
  void main() {
    float t = u_time * (0.04 + a_seed.w * 0.015);
    float y = fract(a_seed.y + t) * 2.1 - 1.05;
    float x = a_seed.x + sin(u_time * 0.9 + a_seed.z * 7.0) * 0.05;
    float z = a_seed.z * u_depthScale;
    float effYaw = mix(u_cam.x, -0.56 + u_cam.x * 0.45, u_explode);
    float effPitch = mix(u_cam.y, 0.08 + u_cam.y * 0.35, u_explode);
    float cy = cos(effYaw * 0.32), sy = sin(effYaw * 0.32);
    float cp = cos(effPitch * 0.22), sp = sin(effPitch * 0.22);
    vec3 p1 = vec3(x * cy + z * sy, y, -x * sy + z * cy);
    vec3 p2 = vec3(p1.x, p1.y * cp - p1.z * sp, p1.y * sp + p1.z * cp);
    float persp = 3.2 / max(0.6, 3.2 - p2.z);
    gl_Position = vec4((p2.x * persp) / 1.7777778, p2.y * persp, 0.0, 1.0);
    gl_PointSize = a_seed.w * persp * 2.4;
    v_alpha = smoothstep(-1.05, -0.55, y) * smoothstep(1.05, 0.55, y) * (0.35 + 0.35 * sin(u_time * 2.6 + a_seed.x * 9.0));
  }
  `;

  const P_FS = `#version 300 es
  precision highp float;
  in float v_alpha;
  out vec4 outColor;
  void main() {
    float d = length(gl_PointCoord - 0.5) * 2.0;
    if (d > 1.0) discard;
    float falloff = pow(1.0 - d, 2.2);
    outColor = vec4(1.0, 0.87, 0.58, falloff * v_alpha);
  }
  `;

  function compile(type, src) {
    const sh = gl.createShader(type);
    gl.shaderSource(sh, src);
    gl.compileShader(sh);
    if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) {
      throw new Error(gl.getShaderInfoLog(sh));
    }
    return sh;
  }

  function link(vsSrc, fsSrc) {
    const prog = gl.createProgram();
    gl.attachShader(prog, compile(gl.VERTEX_SHADER, vsSrc));
    gl.attachShader(prog, compile(gl.FRAGMENT_SHADER, fsSrc));
    gl.linkProgram(prog);
    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) {
      throw new Error(gl.getProgramInfoLog(prog));
    }
    return prog;
  }

  const prog = link(VS, FS);
  const pProg = link(P_VS, P_FS);

  // Build 20x28 subdivided mesh for Live2D-like vertex deformation
  const GX = 20, GY = 28;
  const verts = [];
  for (let iy = 0; iy <= GY; iy++) {
    for (let ix = 0; ix <= GX; ix++) {
      verts.push(ix / GX, iy / GY);
    }
  }
  const triIdx = [];
  const lineIdx = [];
  for (let iy = 0; iy < GY; iy++) {
    for (let ix = 0; ix < GX; ix++) {
      const a = iy * (GX + 1) + ix;
      const b = a + 1;
      const c = a + (GX + 1);
      const d = c + 1;
      triIdx.push(a, b, c, b, d, c);
      lineIdx.push(a, b, a, c);
    }
  }

  const vao = gl.createVertexArray();
  gl.bindVertexArray(vao);
  const vbo = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, vbo);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(verts), gl.STATIC_DRAW);
  gl.enableVertexAttribArray(0);
  gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);

  const eboTri = gl.createBuffer();
  gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, eboTri);
  gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(triIdx), gl.STATIC_DRAW);

  const eboLine = gl.createBuffer();
  gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, eboLine);
  gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(lineIdx), gl.STATIC_DRAW);

  // Particles
  const P_COUNT = 120;
  const pSeeds = new Float32Array(P_COUNT * 4);
  for (let i = 0; i < P_COUNT; i++) {
    pSeeds[i * 4 + 0] = (Math.random() - 0.5) * 3.4;
    pSeeds[i * 4 + 1] = Math.random();
    pSeeds[i * 4 + 2] = -1.05 + Math.random() * 1.65;
    pSeeds[i * 4 + 3] = 1.6 + Math.random() * 3.8;
  }
  const pVao = gl.createVertexArray();
  gl.bindVertexArray(pVao);
  const pVbo = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, pVbo);
  gl.bufferData(gl.ARRAY_BUFFER, pSeeds, gl.STATIC_DRAW);
  gl.enableVertexAttribArray(0);
  gl.vertexAttribPointer(0, 4, gl.FLOAT, false, 0, 0);

  // Uniform locations
  const U = {};
  for (const name of [
    "u_rect", "u_z", "u_cam", "u_camVel", "u_depthScale", "u_swayScale",
    "u_time", "u_explode", "u_explodeIdx", "u_deformMode", "u_rot", "u_pivot",
    "u_attack", "u_hit", "u_pulse", "u_tex", "u_alpha", "u_sheen", "u_glow", "u_wire", "u_tint"
  ]) {
    U[name] = gl.getUniformLocation(prog, name);
  }
  const PU = {
    u_time: gl.getUniformLocation(pProg, "u_time"),
    u_cam: gl.getUniformLocation(pProg, "u_cam"),
    u_depthScale: gl.getUniformLocation(pProg, "u_depthScale"),
    u_explode: gl.getUniformLocation(pProg, "u_explode"),
  };

  // Load textures from window.CREATOR_ASSETS
  const textures = {};
  const assetKeys = Object.keys(window.CREATOR_ASSETS || {});
  let loadedCount = 0;

  function loadTex(key, dataUrl) {
    return new Promise((resolve) => {
      const img = new Image();
      img.onload = () => {
        const tex = gl.createTexture();
        gl.bindTexture(gl.TEXTURE_2D, tex);
        gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false);
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, img);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
        gl.generateMipmap(gl.TEXTURE_2D);
        textures[key] = tex;
        loadedCount++;
        resolve();
      };
      img.src = dataUrl;
    });
  }

  // Populate bottom slice gallery
  const GALLERY_ITEMS = [
    { key: "bg_0_far", name: "背景 · 远景穹顶", meta: "Z = -1.20 · 自动补全盲区" },
    { key: "bg_1_mid_heart", name: "背景 · 悬浮巨心与血管", meta: "Z = -0.78 · 中景视差" },
    { key: "bg_2_front_pillars", name: "背景 · 前景立柱与高台", meta: "Z = -0.48 · 前景景深" },
    { key: "layer_0_back_hoses", name: "Boss L0 · 背后软管与里布", meta: "Z = -0.26 · 独立慢呼吸" },
    { key: "layer_1_veins", name: "Boss L1 · 垂落血管束", meta: "Z = -0.11 · 触须软体蠕动" },
    { key: "layer_2_skirt", name: "Boss L2 · 瓷金裙甲法袍", meta: "Z = +0.02 · 物理惯性飘动" },
    { key: "layer_3_torso_arm", name: "Boss L3 · 肋骨胸腔与右臂", meta: "Z = +0.16 · 呼吸与手部微动" },
    { key: "layer_4_head_crown", name: "Boss L4 · 冠冕与白瓷面具", meta: "Z = +0.30 · 伪 3D 转头变形" },
    { key: "part_heart", name: "游戏原件 · 熔金律心", meta: "Z = +0.23 · 胸腔脉动发光" },
    { key: "part_arm_mech", name: "游戏原件 · 机巧炮臂", meta: "Z = +0.42 · 可换装/破拆" },
    { key: "part_arm_bio", name: "游戏原件 · 虫群镰臂", meta: "Z = +0.42 · 可换装/破拆" },
    { key: "part_arm_sacred", name: "游戏原件 · 圣骸刃臂", meta: "Z = +0.42 · 可换装/破拆" },
  ];

  const galleryEl = document.getElementById("gallery");
  for (const item of GALLERY_ITEMS) {
    if (!window.CREATOR_ASSETS || !window.CREATOR_ASSETS[item.key]) continue;
    const div = document.createElement("div");
    div.className = "card";
    div.innerHTML = `<div class="thumb"><img src="${window.CREATOR_ASSETS[item.key]}" alt="${item.name}"></div><div class="name">${item.name}</div><div class="meta">${item.meta}</div>`;
    galleryEl.appendChild(div);
  }

  // --- Interactive State ---
  const state = {
    viewMode: "25d", // "25d" | "flat" | "explode"
    arm: "mech",     // "mech" | "bio" | "sacred" | "none"
    autoOrbit: true,
    wireframe: false,
    depthScale: 1.0,
    swayScale: 1.0,
    pointerInside: false,
    targetYaw: 0,
    targetPitch: 0,
    camYaw: 0,
    camPitch: 0,
    camVelX: 0,
    camVelY: 0,
    explodeBlend: 0,
    attackTimer: 0,
    hitTimer: 0,
    pulseTimer: 0,
  };

  // UI bindings
  const setPressed = (ids, activeId) => {
    for (const id of ids) document.getElementById(id).setAttribute("aria-pressed", String(id === activeId));
  };
  document.getElementById("mode-25d").onclick = () => { state.viewMode = "25d"; setPressed(["mode-25d", "mode-flat", "mode-explode"], "mode-25d"); };
  document.getElementById("mode-flat").onclick = () => { state.viewMode = "flat"; setPressed(["mode-25d", "mode-flat", "mode-explode"], "mode-flat"); };
  document.getElementById("mode-explode").onclick = () => { state.viewMode = "explode"; setPressed(["mode-25d", "mode-flat", "mode-explode"], "mode-explode"); };

  document.querySelectorAll("[data-arm]").forEach((btn) => {
    btn.onclick = () => {
      state.arm = btn.dataset.arm;
      document.querySelectorAll("[data-arm]").forEach((b) => b.setAttribute("aria-pressed", String(b === btn)));
    };
  });

  document.getElementById("act-attack").onclick = () => { state.attackTimer = 1.0; };
  document.getElementById("act-hit").onclick = () => { state.hitTimer = 1.0; };
  document.getElementById("act-pulse").onclick = () => { state.pulseTimer = 1.0; };

  const togOrbit = document.getElementById("tog-orbit");
  togOrbit.onclick = () => {
    state.autoOrbit = !state.autoOrbit;
    togOrbit.setAttribute("aria-pressed", String(state.autoOrbit));
  };
  const togWire = document.getElementById("tog-wire");
  togWire.onclick = () => {
    state.wireframe = !state.wireframe;
    togWire.setAttribute("aria-pressed", String(state.wireframe));
  };

  const slDepth = document.getElementById("sl-depth");
  const outDepth = document.getElementById("out-depth");
  slDepth.oninput = () => { state.depthScale = Number(slDepth.value) / 100; outDepth.textContent = slDepth.value + "%"; };

  const slSway = document.getElementById("sl-sway");
  const outSway = document.getElementById("out-sway");
  slSway.oninput = () => { state.swayScale = Number(slSway.value) / 100; outSway.textContent = slSway.value + "%"; };

  canvas.addEventListener("pointerenter", () => { state.pointerInside = true; });
  canvas.addEventListener("pointerleave", () => { state.pointerInside = false; });
  canvas.addEventListener("pointermove", (e) => {
    const r = canvas.getBoundingClientRect();
    const nx = ((e.clientX - r.left) / r.width) * 2 - 1;
    const ny = ((e.clientY - r.top) / r.height) * 2 - 1;
    state.targetYaw = nx * 1.15;
    state.targetPitch = ny * 0.85;
  });
  canvas.addEventListener("click", () => { state.attackTimer = 1.0; });
  canvas.addEventListener("wheel", (e) => {
    e.preventDefault();
    const next = Math.max(0, Math.min(180, Number(slDepth.value) - Math.sign(e.deltaY) * 12));
    slDepth.value = String(next);
    state.depthScale = next / 100;
    outDepth.textContent = next + "%";
  }, { passive: false });

  function drawLayer(opts) {
    const tex = textures[opts.key];
    if (!tex) return;
    gl.activeTexture(gl.TEXTURE0);
    gl.bindTexture(gl.TEXTURE_2D, tex);
    gl.uniform1i(U.u_tex, 0);
    gl.uniform4f(U.u_rect, opts.x, opts.y, opts.w, opts.h);
    gl.uniform1f(U.u_z, opts.z);
    gl.uniform1f(U.u_explodeIdx, opts.explodeIdx ?? 4.5);
    gl.uniform1i(U.u_deformMode, opts.deform ?? 0);
    gl.uniform1f(U.u_rot, opts.rot ?? 0);
    gl.uniform2f(U.u_pivot, opts.px ?? 0.5, opts.py ?? 0.5);
    gl.uniform1f(U.u_alpha, opts.alpha ?? 1.0);
    gl.uniform1f(U.u_sheen, opts.sheen ?? 0.0);
    gl.uniform1f(U.u_glow, opts.glow ?? 0.0);
    gl.uniform3f(U.u_tint, ...(opts.tint ?? [1, 1, 1]));
    gl.uniform1f(U.u_wire, 0.0);

    gl.bindVertexArray(vao);
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, eboTri);
    gl.drawElements(gl.TRIANGLES, triIdx.length, gl.UNSIGNED_SHORT, 0);

    if (state.wireframe && opts.wireable) {
      gl.uniform1f(U.u_wire, 1.0);
      gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, eboLine);
      gl.drawElements(gl.LINES, lineIdx.length, gl.UNSIGNED_SHORT, 0);
    }
  }

  // Note: WebGL NDC has +Y up, whereas image UV (v=0) is top edge!
  // Since UNPACK_FLIP_Y_WEBGL is false, a_uv.y = 0 is top of image, so we invert height (h negative)
  // so v=0 maps to top (+Y) and v=1 maps to bottom (-Y).
  function render(nowMs) {
    const t = nowMs * 0.001;
    const dt = Math.min(0.05, Math.max(0.001, t - (render._lastT || t)));
    render._lastT = t;

    // Update timers
    state.attackTimer = Math.max(0, state.attackTimer - dt * 1.15);
    state.hitTimer = Math.max(0, state.hitTimer - dt * 2.4);
    state.pulseTimer = Math.max(0, state.pulseTimer - dt * 1.3);

    const attackEnv = state.attackTimer > 0
      ? Math.sin(Math.pow(1 - state.attackTimer, 0.7) * Math.PI)
      : 0;
    const hitEnv = state.hitTimer > 0 ? Math.sin(state.hitTimer * Math.PI * 3.0) * state.hitTimer : 0;
    const pulseEnv = state.pulseTimer > 0 ? Math.sin(state.pulseTimer * Math.PI) : 0;

    // Camera target
    let tx = state.targetYaw;
    let ty = state.targetPitch;
    if (!state.pointerInside && state.autoOrbit) {
      tx = Math.sin(t * 0.72) * 0.92;
      ty = Math.sin(t * 1.15) * 0.36;
    } else if (!state.pointerInside && !state.autoOrbit) {
      tx = 0;
      ty = 0;
    }

    const prevX = state.camYaw, prevY = state.camPitch;
    const smooth = 1 - Math.exp(-dt * 6.5);
    state.camYaw += (tx - state.camYaw) * smooth;
    state.camPitch += (ty - state.camPitch) * smooth;
    state.camVelX = state.camVelX * 0.85 + ((state.camYaw - prevX) / dt) * 0.15;
    state.camVelY = state.camVelY * 0.85 + ((state.camPitch - prevY) / dt) * 0.15;

    const targetExplode = state.viewMode === "explode" ? 1.0 : 0.0;
    state.explodeBlend += (targetExplode - state.explodeBlend) * (1 - Math.exp(-dt * 7.0));

    const isFlat = state.viewMode === "flat";
    const effDepth = isFlat ? 0.0 : state.depthScale;
    const effSway = isFlat ? 0.0 : state.swayScale;

    gl.viewport(0, 0, canvas.width, canvas.height);
    gl.clearColor(0.02, 0.05, 0.075, 1.0);
    gl.clear(gl.COLOR_BUFFER_BIT);
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);

    gl.useProgram(prog);
    const shakeX = hitEnv * 0.035;
    const shakeY = Math.cos(t * 48) * state.hitTimer * 0.02;
    gl.uniform2f(U.u_cam, state.camYaw + shakeX, state.camPitch + shakeY);
    gl.uniform2f(U.u_camVel, state.camVelX, state.camVelY);
    gl.uniform1f(U.u_depthScale, effDepth);
    gl.uniform1f(U.u_swayScale, effSway);
    gl.uniform1f(U.u_time, t);
    gl.uniform1f(U.u_explode, state.explodeBlend);
    gl.uniform1f(U.u_attack, attackEnv);
    gl.uniform1f(U.u_hit, hitEnv);
    gl.uniform1f(U.u_pulse, pulseEnv);

    // Boss layout in world coords (16:9 viewport: x in [-1.778, 1.778], y in [-1, 1])
    // Boss aspect 1024x1536 => w/h = 2/3. Make Boss height = 1.68, width = 1.12.
    const bossX = 0.06;
    const bossY = 0.02;
    const bossW = 1.12;
    const bossH = -1.68; // negative height maps UV y=0 (top) to +Y

    // Helper: boss normalized UV (u, v) -> world (x, y)
    const bossPt = (u, v) => [
      bossX + (u - 0.5) * bossW,
      bossY + (0.5 - v) * (-bossH),
    ];

    if (isFlat) {
      // Original flat backdrop + original flat boss sprite (Before baseline)
      drawLayer({ key: "ventricle_flat", x: 0, y: 0, w: 3.56, h: -2.0, z: 0, deform: 0, tint: [0.85, 0.88, 0.92] });
      const [cx, cy] = bossPt(0.468, 0.169);
      drawLayer({ key: "part_halo", x: cx, y: cy, w: 0.62, h: -0.62, z: 0, rot: t * 0.18, alpha: 0.72 });
      drawLayer({ key: "creator_flat", x: bossX, y: bossY, w: bossW, h: bossH, z: 0, deform: 0 });
      const [hx, hy] = bossPt(0.536, 0.307);
      drawLayer({ key: "part_heart", x: hx, y: hy, w: 0.24, h: -0.24, z: 0 });
      if (state.arm !== "none") {
        const [sx, sy] = bossPt(0.248, 0.300);
        const armKey = "part_arm_" + state.arm;
        drawLayer({ key: armKey, x: sx, y: sy, w: 0.68, h: -0.68, z: 0, px: 0.88, py: 0.11, rot: 0.06 * Math.sin(t * 2.5) });
      }
    } else {
      // 1. 3-Layer 2.5D Cathedral Backdrop (scaled slightly larger so parallax never exposes edges)
      const bgTint = [0.76, 0.82, 0.88];
      drawLayer({ key: "bg_0_far", x: 0, y: 0, w: 5.2, h: -2.92, z: -1.20, explodeIdx: 0.0, tint: bgTint });
      drawLayer({ key: "bg_1_mid_heart", x: 0, y: Math.sin(t * 1.4) * 0.012 * effSway, w: 4.55, h: -2.56, z: -0.78, explodeIdx: 1.2, tint: [0.88, 0.90, 0.94], glow: pulseEnv * 0.5 });
      drawLayer({ key: "bg_2_front_pillars", x: 0, y: 0, w: 4.10, h: -2.31, z: -0.48, explodeIdx: 2.3, tint: [0.84, 0.86, 0.90] });

      // 2. Boss Sacred Halo behind crown
      const [cx, cy] = bossPt(0.468, 0.169);
      drawLayer({ key: "part_halo", x: cx, y: cy, w: 0.66, h: -0.66, z: -0.36, explodeIdx: 3.2, rot: t * 0.22, alpha: 0.82, glow: 0.25 + pulseEnv * 0.6 });

      // 3. Boss 5 Nano Banana 3 Layers (Back -> Front)
      const hitTint = state.hitTimer > 0 ? [1.25, 0.92, 0.85] : [1.0, 1.0, 1.0];
      drawLayer({ key: "layer_0_back_hoses", x: bossX, y: bossY, w: bossW, h: bossH, z: -0.26, explodeIdx: 4.1, deform: 1, sheen: 0.25, wireable: true, tint: hitTint });
      drawLayer({ key: "layer_1_veins", x: bossX, y: bossY, w: bossW, h: bossH, z: -0.11, explodeIdx: 5.0, deform: 2, sheen: 0.35, wireable: true, tint: hitTint });
      drawLayer({ key: "layer_2_skirt", x: bossX, y: bossY, w: bossW, h: bossH, z: 0.02, explodeIdx: 6.0, deform: 3, sheen: 0.85, wireable: true, tint: hitTint });
      drawLayer({ key: "layer_3_torso_arm", x: bossX, y: bossY, w: bossW, h: bossH, z: 0.16, explodeIdx: 7.0, deform: 4, sheen: 1.0, wireable: true, tint: hitTint, glow: pulseEnv * 0.22 });

      // 4. Molten Golden Heart mounted inside the hollow chest socket
      const [hx, hy] = bossPt(0.536, 0.307);
      const heartPulse = 1.0 + Math.sin(t * 3.8) * 0.045 * effSway + pulseEnv * 0.22;
      drawLayer({ key: "part_heart", x: hx, y: hy, w: 0.245 * heartPulse, h: -0.245 * heartPulse, z: 0.19, explodeIdx: 7.7, rot: Math.sin(t * 1.1) * 0.08, sheen: 1.0, glow: 0.45 + Math.sin(t * 3.8) * 0.2 + pulseEnv * 1.1 });

      // 5. Head & Tall Forked Crown (Live2D 3D head turn)
      drawLayer({ key: "layer_4_head_crown", x: bossX, y: bossY, w: bossW, h: bossH, z: 0.30, explodeIdx: 8.4, deform: 5, sheen: 1.05, wireable: true, tint: hitTint });

      // 6. Interchangeable Giant Weapon Arm (closest to camera!)
      if (state.arm !== "none") {
        const [sx, sy] = bossPt(0.248, 0.300);
        const armKey = "part_arm_" + state.arm;
        const armRot = -(0.075 * Math.sin(t * 2.5) * effSway + attackEnv * 0.65);
        drawLayer({
          key: armKey,
          x: sx, y: sy,
          w: 0.70, h: -0.70,
          z: 0.21,
          explodeIdx: 9.4,
          deform: 6,
          px: 0.88, py: 0.11,
          rot: armRot,
          sheen: 1.15,
          glow: attackEnv * 0.75,
          wireable: true,
          tint: hitTint,
        });
      }

      // 7. Additive Sacred Gold Motes across depth
      gl.blendFunc(gl.SRC_ALPHA, gl.ONE);
      gl.useProgram(pProg);
      gl.uniform1f(PU.u_time, t);
      gl.uniform2f(PU.u_cam, state.camYaw, state.camPitch);
      gl.uniform1f(PU.u_depthScale, effDepth);
      gl.uniform1f(PU.u_explode, state.explodeBlend);
      gl.bindVertexArray(pVao);
      gl.drawArrays(gl.POINTS, 0, P_COUNT);
    }

    const modeLabel = state.viewMode === "25d" ? "2.5D 立体分层" : state.viewMode === "flat" ? "原版平面对比" : "3D 分层爆炸透视";
    const armLabel = { mech: "机巧炮臂", bio: "虫群镰臂", sacred: "圣骸刃臂", none: "断臂" }[state.arm];
    hud.textContent = `模式：${modeLabel}　｜　武装：${armLabel}　｜　视角：(${(state.camYaw * 18).toFixed(1)}°, ${(state.camPitch * 12).toFixed(1)}°)`;

    requestAnimationFrame(render);
  }

  Promise.all(assetKeys.map((k) => loadTex(k, window.CREATOR_ASSETS[k]))).then(() => {
    hud.textContent = "载入完成 · 移动鼠标体验 2.5D 立体视差";
    requestAnimationFrame(render);
  });
})();
