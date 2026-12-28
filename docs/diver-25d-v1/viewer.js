(() => {
  "use strict";

  const canvas = document.getElementById("stage");
  const hud = document.getElementById("hud");
  const gl = canvas.getContext("webgl2", { alpha: false, antialias: true, premultipliedAlpha: false });

  if (!gl) {
    hud.textContent = "当前浏览器不支持 WebGL2，请使用最新版 Chrome / Edge 打开。";
    return;
  }

  const VS = `#version 300 es
  precision highp float;

  layout(location = 0) in vec2 a_uv;

  uniform vec2 u_pos;        // world center/anchor (x in [-1.778, 1.778], y in [-1, 1])
  uniform vec2 u_size;       // world width, height
  uniform vec2 u_pivot;      // pivot in [0..1] top-left image UV
  uniform float u_z;         // depth plane (negative = farther, positive = closer)
  uniform float u_rot;       // clockwise radians (Godot convention)
  uniform vec2 u_cam;        // camYaw, camPitch
  uniform vec2 u_camVel;     // velocity for cloth drag
  uniform float u_depthScale;
  uniform float u_swayScale;
  uniform float u_time;
  uniform float u_explode;
  uniform float u_explodeIdx;
  uniform int u_deformMode;  // 0=rigid, 1=scarf cloth, 2=torso bulge/breathe, 3=head turn, 4=bg front anchored
  uniform float u_move;      // walk/thrust energy for scarf wave
  uniform float u_isBg;

  out vec2 v_uv;
  out float v_facing;
  out float v_shade;

  void main() {
    v_uv = a_uv;
    v_shade = 1.0;

    // Local coordinates in WebGL Y-up space around pivot
    vec2 local = vec2((a_uv.x - u_pivot.x) * u_size.x, (u_pivot.y - a_uv.y) * u_size.y);
    float localZ = 0.0;
    float s = u_swayScale;

    if (u_deformMode == 1) {
      // Red scarf flexible cloth mesh: knot pinned near u=0.92, twin tails stream left to u=0
      float tail = clamp(1.0 - a_uv.x, 0.0, 1.0);
      float amp = pow(tail, 1.35) * (1.0 + u_move * 0.85) * s;
      float phase = u_time * (4.4 + u_move * 3.4) - tail * 6.5 + a_uv.y * 2.2;
      local.y += amp * (0.095 * sin(phase) + 0.028 * sin(phase * 1.85 + a_uv.y * 3.0));
      local.x += amp * (0.032 * cos(phase) - 0.065 * u_move - u_camVel.x * 0.09);
      localZ += amp * 0.045 * sin(phase - 0.6) * u_depthScale;
      v_shade = 1.0 + amp * 0.14 * cos(phase);
    } else if (u_deformMode == 2) {
      // Diving suit torso: subtle breathing + cylindrical 3D bulge
      float breath = sin(u_time * 2.3) * 0.012 * s;
      local.x *= (1.0 + breath * 0.8) * (1.0 - abs(u_cam.x) * 0.05 * u_depthScale);
      local.y *= (1.0 + breath);
      float cx = (a_uv.x - 0.5) * 2.0;
      localZ += max(0.0, 1.0 - cx * cx) * 0.055 * u_depthScale;
    } else if (u_deformMode == 3) {
      // Helmet dome: subtle foreshortening & spherical Z bulge
      local.x *= (1.0 - abs(u_cam.x) * 0.055 * u_depthScale);
      float dx = (a_uv.x - 0.5) * 2.0;
      float dy = (a_uv.y - 0.55) * 2.0;
      localZ += max(0.0, 1.0 - (dx * dx + dy * dy)) * 0.065 * u_depthScale;
    }

    // Apply Godot clockwise rotation in Y-up space (-u_rot)
    if (u_rot != 0.0) {
      float cr = cos(-u_rot), sr = sin(-u_rot);
      local = mat2(cr, -sr, sr, cr) * local;
    }

    vec2 worldXY = u_pos + local;
    float z = u_z * u_depthScale + localZ;

    // Background foreground floor anchor (keep bottom combat platform grounded!)
    float effDepth = 1.0;
    if (u_deformMode == 4) {
      effDepth = 1.0 - smoothstep(0.62, 0.75, a_uv.y);
      z *= effDepth;
    }

    // Exploded 3D inspection view (character parts only)
    float effYaw = mix(u_cam.x, -0.58 + u_cam.x * 0.45, u_explode);
    float effPitch = mix(u_cam.y, 0.06 + u_cam.y * 0.35, u_explode);
    if (u_explode > 0.001 && u_isBg < 0.5) {
      z = mix(z, (u_explodeIdx - 4.5) * 0.16, u_explode);
      worldXY.x = mix(worldXY.x, worldXY.x * 0.86 + (u_explodeIdx - 4.5) * 0.15, u_explode);
    }

    vec3 p = vec3(worldXY.x, worldXY.y, z);
    float cy = cos(effYaw * 0.36), sy = sin(effYaw * 0.36);
    float cp = cos(effPitch * 0.22), sp = sin(effPitch * 0.22);

    vec3 p1 = vec3(p.x * cy + p.z * sy, p.y, -p.x * sy + p.z * cy);
    vec3 p2 = vec3(p1.x, p1.y * cp - p1.z * sp, p1.y * sp + p1.z * cp);

    // Slight scale-up on background planes so edges never expose empty borders during parallax
    float bgPad = u_isBg > 0.5 ? 1.055 : 1.0;
    float camDist = 3.1;
    float persp = (camDist / max(0.6, camDist - p2.z)) * bgPad;

    vec2 ndc = vec2((p2.x * persp) / 1.7777778, p2.y * persp);
    gl_Position = vec4(ndc, clamp(-p2.z * 0.1, -0.95, 0.95), 1.0);
    v_facing = effYaw;
  }
  `;

  const FS = `#version 300 es
  precision highp float;

  in vec2 v_uv;
  in float v_facing;
  in float v_shade;

  uniform sampler2D u_tex;
  uniform float u_alpha;
  uniform float u_sheen;
  uniform float u_time;
  uniform float u_glow;
  uniform float u_wire;
  uniform float u_explode;
  uniform float u_isBg;
  uniform vec3 u_tint;

  out vec4 outColor;

  void main() {
    if (u_wire > 0.5) {
      outColor = vec4(0.49, 0.87, 0.84, 0.36);
      return;
    }
    vec4 c = texture(u_tex, v_uv);
    if (u_explode > 0.05 && u_isBg < 0.5) {
      float edge = min(min(v_uv.x, 1.0 - v_uv.x), min(v_uv.y, 1.0 - v_uv.y));
      if (edge < 0.008) {
        outColor = vec4(1.0, 0.82, 0.54, u_explode * 0.55);
        return;
      }
    }
    if (c.a < 0.02) discard;

    vec3 col = c.rgb * u_tint * v_shade;

    // 2.5D diagonal brass sheen sweep on character parts
    if (u_sheen > 0.001 && u_isBg < 0.5) {
      float luma = dot(col, vec3(0.299, 0.587, 0.114));
      float band = v_uv.x + v_uv.y * 0.42 - 0.54 - 0.36 * sin(u_time * 1.35) - v_facing * 0.55;
      float sheen = u_sheen * 0.28 * exp(-band * band * 34.0) * smoothstep(0.18, 0.72, luma);
      col += vec3(1.0, 0.84, 0.54) * sheen;
    }

    // Furnace core / attack warm emissive glow
    col += vec3(1.0, 0.62, 0.22) * u_glow * 0.40;

    outColor = vec4(col, c.a * u_alpha);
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

  const prog = gl.createProgram();
  gl.attachShader(prog, compile(gl.VERTEX_SHADER, VS));
  gl.attachShader(prog, compile(gl.FRAGMENT_SHADER, FS));
  gl.linkProgram(prog);
  if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) {
    throw new Error(gl.getProgramInfoLog(prog));
  }

  const U = {};
  [
    "u_pos", "u_size", "u_pivot", "u_z", "u_rot", "u_cam", "u_camVel",
    "u_depthScale", "u_swayScale", "u_time", "u_explode", "u_explodeIdx",
    "u_deformMode", "u_move", "u_isBg", "u_tex", "u_alpha", "u_sheen",
    "u_glow", "u_wire", "u_tint"
  ].forEach(name => { U[name] = gl.getUniformLocation(prog, name); });

  function buildGrid(nx, ny) {
    const verts = [];
    const tris = [];
    const lines = [];
    for (let y = 0; y <= ny; y++) {
      for (let x = 0; x <= nx; x++) {
        verts.push(x / nx, y / ny);
      }
    }
    for (let y = 0; y < ny; y++) {
      for (let x = 0; x < nx; x++) {
        const i = y * (nx + 1) + x;
        const j = i + nx + 1;
        tris.push(i, i + 1, j, j, i + 1, j + 1);
        lines.push(i, i + 1, i, j);
      }
    }
    const vao = gl.createVertexArray();
    gl.bindVertexArray(vao);
    const vbo = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, vbo);
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(verts), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);

    const triBuf = gl.createBuffer();
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, triBuf);
    gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(tris), gl.STATIC_DRAW);

    const lineBuf = gl.createBuffer();
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, lineBuf);
    gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(lines), gl.STATIC_DRAW);

    gl.bindVertexArray(null);
    return { vao, triBuf, triCount: tris.length, lineBuf, lineCount: lines.length };
  }

  const gridQuad = buildGrid(4, 4);
  const gridBody = buildGrid(10, 10);
  const gridScarf = buildGrid(16, 6);

  const ASSETS = window.DIVER_ASSETS || { images: {}, meta: {} };
  const textures = {};
  let loadedCount = 0;
  const keys = Object.keys(ASSETS.images);

  function loadTex(key, src) {
    const tex = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, tex);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array([0, 0, 0, 0]));
    const img = new Image();
    img.onload = () => {
      gl.bindTexture(gl.TEXTURE_2D, tex);
      gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, img);
      gl.generateMipmap(gl.TEXTURE_2D);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
      loadedCount++;
      if (loadedCount === keys.length) {
        hud.textContent = "已就绪 · 2.5D 立体模式（10 层模块化骨骼 + 柔性围巾网格 + 动态黄铜扫光）";
      }
    };
    img.src = src;
    textures[key] = tex;
  }
  keys.forEach(k => loadTex(k, ASSETS.images[k]));

  // Populate bottom gallery
  const GALLERY_META = [
    ["scarf", "红围巾", "Z = -0.22 · 16×6 柔性风动网格"],
    ["back_thruster", "推进背罐 (7)", "Z = -0.20 · 背部负视差"],
    ["leg_boot", "液压重靴 (8)", "Z = -0.14 / +0.06 · 远近双腿"],
    ["sleeve", "潜水袖臂", "Z = -0.12 / +0.22 · 主/副双臂"],
    ["arm_drill", "铆骨肉钻 (0)", "Z = -0.10 · 远侧主臂武装"],
    ["suit", "潜骸工装躯干", "Z = 0.00 · 呼吸圆柱隆起"],
    ["chest_furnace", "熔炉胸核 (4)", "Z = +0.12 · 前凸火芯视差"],
    ["helmet", "深潜铜盔", "Z = +0.15 · 随视角微偏转"],
    ["visor_eyes", "眼盔三瞳 (6)", "Z = +0.21 · 独立球面追踪"],
    ["arm_shield", "折跃锯齿盾 (2)", "Z = +0.26 · 前景自转锯盾"],
  ];
  const gallery = document.getElementById("gallery");
  GALLERY_META.forEach(([key, title, desc]) => {
    const card = document.createElement("div");
    card.className = "card";
    card.innerHTML = `<div class="thumb"><img src="${ASSETS.images[key]}" alt="${title}"></div><div class="name">${title}</div><div class="meta">${desc}</div>`;
    gallery.appendChild(card);
  });

  // UI state
  const state = {
    mode: "25d",      // "25d" | "flat" | "explode"
    bg: "bell",       // "bell" | "dark"
    orbit: true,
    wire: false,
    walking: false,
    depthScale: 1.0,
    swayScale: 1.0,
    sheenScale: 1.0,
    mouseX: 0,
    mouseY: 0,
    pointerIn: false,
    camX: 0,
    camY: 0,
    camVelX: 0,
    camVelY: 0,
    explodeAnim: 0,
    thrustT: 0,
    guardT: 0,
    hitT: 0,
  };

  function setPressed(ids, activeId) {
    ids.forEach(id => document.getElementById(id).setAttribute("aria-pressed", String(id === activeId)));
  }

  document.getElementById("mode-25d").onclick = () => {
    state.mode = "25d";
    setPressed(["mode-25d", "mode-flat", "mode-explode"], "mode-25d");
    hud.textContent = "2.5D 立体模式 · 移动鼠标观察背包 / 胸核 / 头盔 / 锯盾的 Z 深度视差与围巾风动";
  };
  document.getElementById("mode-flat").onclick = () => {
    state.mode = "flat";
    setPressed(["mode-25d", "mode-flat", "mode-explode"], "mode-flat");
    hud.textContent = "原版平面 2D 对照 · 关闭 Z 视差、柔性网格与黄铜扫光";
  };
  document.getElementById("mode-explode").onclick = () => {
    state.mode = "explode";
    setPressed(["mode-25d", "mode-flat", "mode-explode"], "mode-explode");
    hud.textContent = "3D 部件爆炸图 · 查看 10 个模块化骨骼切片的前后 Z 深度排布";
  };

  document.getElementById("bg-bell").onclick = () => {
    state.bg = "bell";
    setPressed(["bg-bell", "bg-dark"], "bg-bell");
  };
  document.getElementById("bg-dark").onclick = () => {
    state.bg = "dark";
    setPressed(["bg-bell", "bg-dark"], "bg-dark");
  };

  document.getElementById("act-thrust").onclick = () => { state.thrustT = 1.0; };
  document.getElementById("act-guard").onclick = () => { state.guardT = 1.0; };
  document.getElementById("act-hit").onclick = () => { state.hitT = 1.0; };
  document.getElementById("tog-walk").onclick = (e) => {
    state.walking = !state.walking;
    e.currentTarget.setAttribute("aria-pressed", String(state.walking));
  };
  document.getElementById("tog-orbit").onclick = (e) => {
    state.orbit = !state.orbit;
    e.currentTarget.setAttribute("aria-pressed", String(state.orbit));
  };
  document.getElementById("tog-wire").onclick = (e) => {
    state.wire = !state.wire;
    e.currentTarget.setAttribute("aria-pressed", String(state.wire));
  };

  function bindSlider(slId, outId, prop) {
    const sl = document.getElementById(slId);
    const out = document.getElementById(outId);
    sl.oninput = () => {
      state[prop] = Number(sl.value) / 100;
      out.textContent = `${sl.value}%`;
    };
  }
  bindSlider("sl-depth", "out-depth", "depthScale");
  bindSlider("sl-sway", "out-sway", "swayScale");
  bindSlider("sl-sheen", "out-sheen", "sheenScale");

  canvas.addEventListener("pointermove", (e) => {
    const r = canvas.getBoundingClientRect();
    state.mouseX = ((e.clientX - r.left) / r.width) * 2 - 1;
    state.mouseY = ((e.clientY - r.top) / r.height) * 2 - 1;
    state.pointerIn = true;
  });
  canvas.addEventListener("pointerleave", () => { state.pointerIn = false; });
  canvas.addEventListener("click", () => { state.thrustT = 1.0; });
  canvas.addEventListener("wheel", (e) => {
    e.preventDefault();
    const sl = document.getElementById("sl-depth");
    const next = Math.max(0, Math.min(180, Number(sl.value) - Math.sign(e.deltaY) * 12));
    sl.value = String(next);
    sl.oninput();
  }, { passive: false });

  // World coordinate conversion matching diver.gd (feet at y = -0.66)
  const S = 0.00295;
  const FEET_Y = -0.66;
  const toWorld = (px, py) => [px * S, FEET_Y - py * S];
  const rotVec = (vx, vy, rad) => [
    vx * Math.cos(rad) - vy * Math.sin(rad),
    vx * Math.sin(rad) + vy * Math.cos(rad),
  ];

  function drawMesh(grid, texKey, opts) {
    const tex = textures[texKey];
    if (!tex) return;
    gl.activeTexture(gl.TEXTURE0);
    gl.bindTexture(gl.TEXTURE_2D, tex);
    gl.uniform1i(U.u_tex, 0);
    gl.uniform2f(U.u_pos, opts.pos[0], opts.pos[1]);
    gl.uniform2f(U.u_size, opts.size[0], opts.size[1]);
    gl.uniform2f(U.u_pivot, opts.pivot[0], opts.pivot[1]);
    gl.uniform1f(U.u_z, opts.z || 0);
    gl.uniform1f(U.u_rot, opts.rot || 0);
    gl.uniform1f(U.u_explodeIdx, opts.explodeIdx ?? 4.5);
    gl.uniform1i(U.u_deformMode, opts.deformMode || 0);
    gl.uniform1f(U.u_isBg, opts.isBg ? 1.0 : 0.0);
    gl.uniform1f(U.u_alpha, opts.alpha ?? 1.0);
    gl.uniform1f(U.u_sheen, opts.sheen ?? 0.0);
    gl.uniform1f(U.u_glow, opts.glow ?? 0.0);
    const tint = opts.tint || [1, 1, 1];
    gl.uniform3f(U.u_tint, tint[0], tint[1], tint[2]);

    gl.bindVertexArray(grid.vao);
    gl.uniform1f(U.u_wire, 0.0);
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, grid.triBuf);
    gl.drawElements(gl.TRIANGLES, grid.triCount, gl.UNSIGNED_SHORT, 0);

    if (state.wire && !opts.isBg) {
      gl.uniform1f(U.u_wire, 1.0);
      gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, grid.lineBuf);
      gl.drawElements(gl.LINES, grid.lineCount, gl.UNSIGNED_SHORT, 0);
    }
  }

  function drawPart(texKey, px, py, scaleX, scaleY, rot, z, explodeIdx, extra = {}) {
    const m = ASSETS.meta[texKey];
    if (!m) return;
    drawMesh(extra.grid || gridQuad, texKey, {
      pos: toWorld(px, py),
      size: [m.w * scaleX * S, m.h * scaleY * S],
      pivot: [m.px / m.w, m.py / m.h],
      rot,
      z,
      explodeIdx,
      deformMode: extra.deformMode || 0,
      sheen: extra.sheen ?? 0,
      glow: extra.glow ?? 0,
      tint: extra.tint || [1, 1, 1],
    });
  }

  let prevTime = performance.now();
  function frame(now) {
    const dt = Math.min(0.05, (now - prevTime) / 1000);
    prevTime = now;
    const t = now * 0.001;

    // Decay action triggers
    state.thrustT = Math.max(0, state.thrustT - dt * 1.65);
    state.guardT = Math.max(0, state.guardT - dt * 0.95);
    state.hitT = Math.max(0, state.hitT - dt * 2.2);

    const isFlat = state.mode === "flat";
    const effDepth = isFlat ? 0.0 : state.depthScale;
    const effSway = isFlat ? 0.0 : state.swayScale;
    const effSheen = isFlat ? 0.0 : state.sheenScale;

    const targetExplode = state.mode === "explode" ? 1.0 : 0.0;
    state.explodeAnim += (targetExplode - state.explodeAnim) * Math.min(1, dt * 7.0);

    // Camera yaw/pitch
    let targetX = state.pointerIn ? state.mouseX : (state.orbit ? Math.sin(t * 0.95) * 0.78 : 0.0);
    let targetY = state.pointerIn ? -state.mouseY * 0.55 : (state.orbit ? Math.sin(t * 0.62) * 0.25 : 0.0);
    if (isFlat) { targetX = 0; targetY = 0; }

    const prevCamX = state.camX, prevCamY = state.camY;
    state.camX += (targetX - state.camX) * Math.min(1, dt * 6.5);
    state.camY += (targetY - state.camY) * Math.min(1, dt * 6.5);
    state.camVelX = (state.camX - prevCamX) / Math.max(0.004, dt);
    state.camVelY = (state.camY - prevCamY) / Math.max(0.004, dt);

    const thrust = Math.sin(state.thrustT * Math.PI);
    const guard = Math.sin(state.guardT * Math.PI);
    const hit = Math.sin(state.hitT * Math.PI);
    const walk = state.walking ? 1.0 : 0.0;
    const wp = t * 6.5;

    gl.viewport(0, 0, canvas.width, canvas.height);
    gl.clearColor(0.055, 0.085, 0.115, 1.0);
    gl.clear(gl.COLOR_BUFFER_BIT);

    gl.enable(gl.BLEND);
    gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);
    gl.useProgram(prog);

    gl.uniform2f(U.u_cam, state.camX, state.camY);
    gl.uniform2f(U.u_camVel, state.camVelX, state.camVelY);
    gl.uniform1f(U.u_depthScale, effDepth);
    gl.uniform1f(U.u_swayScale, effSway);
    gl.uniform1f(U.u_time, t);
    gl.uniform1f(U.u_explode, state.explodeAnim);
    gl.uniform1f(U.u_move, Math.max(walk, thrust * 0.9, guard * 0.6));

    // 1. Optional 3-layer 2.5D Bell Workshop backdrop
    if (state.bg === "bell") {
      const bgSize = [3.5556, 2.0];
      drawMesh(gridQuad, "bg_far", { pos: [0, 0], size: bgSize, pivot: [0.5, 0.5], z: -0.95, isBg: true, tint: [0.76, 0.80, 0.84] });
      drawMesh(gridQuad, "bg_mid", { pos: [0, 0], size: bgSize, pivot: [0.5, 0.5], z: -0.42, isBg: true, tint: [0.84, 0.86, 0.88] });
      drawMesh(gridBody, "bg_front", { pos: [0, 0], size: bgSize, pivot: [0.5, 0.5], z: 0.28, isBg: true, deformMode: 4, tint: [0.90, 0.90, 0.90] });
    }

    // 2. Diver exact modular rig math (matching diver.gd!)
    const walkBob = Math.abs(Math.sin(wp)) * 7.0 * walk;
    const waistX = -hit * 18.0 + thrust * 24.0;
    const waistY = -186.0 + Math.sin(t * 2.3) * 3.0 * (isFlat ? 0.5 : 1.0) - walkBob;
    const neckX = waistX + 3.0;
    const neckY = waistY - 163.0;
    const backX = waistX - 87.0;
    const backY = waistY - 94.0;
    const shX = waistX + 49.0;
    const shY = waistY - 123.0;
    const offShX = waistX - 45.0;
    const offShY = waistY - 121.0;

    // Legs (hydraulic boots id=8): far leg side=+1, near leg side=-1
    const axisX = 9.0, axisY = -485.0;
    const axisLen = Math.hypot(axisX, axisY);
    for (const side of [1, -1]) {
      const strideX = Math.sin(wp) * 40.0 * walk * side;
      const liftY = Math.max(0, Math.cos(wp) * side) * 18.0 * walk;
      const footX = side * 38.0 + strideX + side * thrust * 26.0;
      const footY = (side === 1 ? -6.0 : 0.0) + 10.0 - liftY;
      const hipX = waistX + (side * 26.0 + 4.0);
      const hipY = waistY - 4.0 - Math.abs(Math.sin(wp)) * 7.0 * walk;
      const dx = hipX - footX, dy = hipY - footY;
      const stretch = Math.hypot(dx, dy) / axisLen;
      const legRot = Math.atan2(dy, dx) - Math.atan2(axisY * stretch, axisX * 0.39);
      const zLeg = side === 1 ? -0.14 : 0.06;
      const exIdx = side === 1 ? 2.0 : 5.0;
      drawPart("leg_boot", footX, footY, 0.39, stretch, legRot, zLeg, exIdx, {
        tint: side === 1 ? [0.78, 0.72, 0.67] : [1, 1, 1],
        sheen: effSheen * 0.85,
      });
    }

    // Scarf (16x6 flexible cloth mesh in 2.5D mode, rigid in flat 2D mode)
    const scarfRot = isFlat ? (0.31 + 0.072 * Math.sin(t * 2.0)) : (0.28 + 0.05 * Math.sin(t * 2.0));
    drawPart("scarf", neckX, neckY, 0.417, 0.417, scarfRot, -0.22, 0.0, {
      grid: isFlat ? gridQuad : gridScarf,
      deformMode: isFlat ? 0 : 1,
      sheen: effSheen * 0.35,
    });

    // Thruster backpack (id=7)
    drawPart("back_thruster", backX - thrust * 6.0, backY, 0.365, 0.365, -0.15 + thrust * 0.12, -0.20, 1.0, {
      sheen: effSheen * 0.9,
    });

    // Far main arm + Bone Drill (id=0)
    const armAngle = -0.34 - 0.56 * thrust + Math.sin(t * 2.1) * 0.035;
    drawPart("sleeve", shX + thrust * 16.0, shY, 0.36, 0.36, armAngle, -0.12, 3.0, {
      tint: [0.91, 0.84, 0.75],
      sheen: effSheen * 0.7,
    });
    const [hxOff, hyOff] = rotVec(-5.0, 116.0, armAngle);
    const handX = shX + thrust * 16.0 + hxOff;
    const handY = shY + hyOff;
    const drillAng = (0.72 * (1.0 - thrust) - 0.06 * thrust) + 0.025 * Math.sin(t * 2.1);
    const drillExt = thrust * 68.0;
    const drillJitter = (Math.sin(t * 42.0) * 1.4) * (0.3 + thrust * 0.7);
    const drillX = handX + Math.cos(drillAng) * drillExt + drillJitter;
    const drillY = handY + Math.sin(drillAng) * drillExt;
    const drillSc = 0.32 + thrust * 0.14;
    drawPart("arm_drill", drillX, drillY, drillSc, drillSc, drillAng - Math.PI, -0.10, 4.0, {
      sheen: effSheen * 1.15,
      glow: thrust * 0.45,
    });

    // Suit torso
    drawPart("suit", waistX, waistY, 0.427, 0.427, 0.0, 0.0, 5.5, {
      grid: gridBody,
      deformMode: isFlat ? 0 : 2,
      sheen: effSheen * 0.9,
    });

    // Furnace chest core (id=4)
    const furnacePulse = 0.25 + 0.20 * Math.sin(t * 4.2) + thrust * 0.35;
    drawPart("chest_furnace", waistX + 22.0, waistY - 84.0, 0.271, 0.271, 0.0, 0.12, 6.5, {
      sheen: effSheen * 1.1,
      glow: furnacePulse,
    });

    // Helmet + independent forward-parallax visor eyes (id=6)
    const headTilt = 0.02 * Math.sin(t * 1.6) + (isFlat ? 0.0 : state.camX * 0.10 * effDepth);
    drawPart("helmet", neckX, neckY, 0.445, 0.445, headTilt, 0.15, 7.5, {
      grid: gridBody,
      deformMode: isFlat ? 0 : 3,
      sheen: effSheen * 1.15,
    });
    const eyeShiftX = isFlat ? 0.0 : state.camX * 6.5 * effDepth;
    const eyeShiftY = isFlat ? 0.0 : -state.camY * 4.0 * effDepth;
    drawPart("visor_eyes", neckX + eyeShiftX, neckY + eyeShiftY, 1.0, 1.0, headTilt, 0.21, 8.2, {
      sheen: effSheen * 0.5,
      glow: 0.12,
    });

    // Foreground off-hand sleeve + spinning Saw Shield (id=2)
    const sAngle = 0.24 + 0.035 * Math.sin(t * 2.3) - guard * 1.52;
    drawPart("sleeve", offShX, offShY, 0.38, 0.38, sAngle, 0.22, 9.0, {
      sheen: effSheen * 0.85,
    });
    const [wxOff, wyOff] = rotVec(-2.0, 132.0, sAngle);
    const wristX = offShX + wxOff;
    const wristY = offShY + wyOff;
    const shieldX = wristX + (168.0 - wristX) * guard;
    const shieldY = wristY + (-240.0 - wristY) * guard;
    const shieldSc = 0.33 + guard * 0.12;
    const shieldSpin = t * (0.55 + guard * 2.4);
    drawPart("arm_shield", shieldX, shieldY, shieldSc, shieldSc, shieldSpin, 0.26, 9.8, {
      sheen: effSheen * 1.25,
      glow: guard * 0.35,
    });

    requestAnimationFrame(frame);
  }

  requestAnimationFrame(frame);
})();
