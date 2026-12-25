/* Scènes 3D de la vitrine : un petit moteur WebGL de blocs arrondis, sans bibliothèque. */
(function () {
  'use strict';
  var root = document.documentElement;
  var reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
  var MAX = 14, FOV = 0.5;
  var STOP = {};

  /* ---------- maths ---------- */
  function mul(a, b) {
    var o = new Float32Array(16), i, j, k, s;
    for (i = 0; i < 4; i++) for (j = 0; j < 4; j++) { s = 0; for (k = 0; k < 4; k++) s += a[k * 4 + j] * b[i * 4 + k]; o[i * 4 + j] = s }
    return o;
  }
  function persp(f, asp, n, r) { var t = 1 / Math.tan(f / 2); return new Float32Array([t / asp, 0, 0, 0, 0, t, 0, 0, 0, 0, (r + n) / (n - r), -1, 0, 0, 2 * r * n / (n - r), 0]) }
  function look(e, c) {
    var z = norm([e[0] - c[0], e[1] - c[1], e[2] - c[2]]), x = norm([z[2], 0, -z[0]]);
    var y = [z[1] * x[2] - z[2] * x[1], z[2] * x[0] - z[0] * x[2], z[0] * x[1] - z[1] * x[0]];
    return new Float32Array([x[0], y[0], z[0], 0, x[1], y[1], z[1], 0, x[2], y[2], z[2], 0, -dot(x, e), -dot(y, e), -dot(z, e), 1]);
  }
  function dot(a, b) { return a[0] * b[0] + a[1] * b[1] + a[2] * b[2] }
  function norm(v) { var l = Math.sqrt(dot(v, v)) || 1; return [v[0] / l, v[1] / l, v[2] / l] }
  function ease(t) { return t < .5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2 }

  /* ---------- couleurs, lues dans la feuille de style ---------- */
  function rgb(s) {
    s = s.trim(); var m = /^#([0-9a-f]{6})$/i.exec(s); if (!m) return [.5, .5, .5];
    var n = parseInt(m[1], 16); return [(n >> 16) / 255, (n >> 8 & 255) / 255, (n & 255) / 255];
  }

  /* ---------- shaders ---------- */
  var VS = 'attribute vec3 aS;attribute vec3 aN;uniform mat4 uVP;uniform vec3 uP;uniform vec3 uH;uniform float uR;uniform vec2 uYaw;uniform float uFlip;' +
    'varying vec3 vW;varying vec3 vN;varying vec3 vL;varying vec3 vO;' +
    'vec3 rot(vec3 p){return vec3(uYaw.x*p.x+uYaw.y*p.z,p.y,-uYaw.y*p.x+uYaw.x*p.z);}' +
    'void main(){float r=min(uR,min(uH.x,min(uH.y,uH.z)));vec3 l=aS*(uH-r)+aN*r;vec3 w=uP+rot(l);vec3 n=rot(aN);w.y*=uFlip;n.y*=uFlip;' +
    'vW=w;vN=n;vL=l;vO=aN;gl_Position=uVP*vec4(w,1.);}';
  var FS = 'precision highp float;varying vec3 vW;varying vec3 vN;varying vec3 vL;varying vec3 vO;' +
    'uniform vec3 uC;uniform vec3 uInk;uniform vec3 uEye;uniform vec3 uH;uniform float uA;uniform float uG;uniform float uFace;uniform float uAsp;uniform vec2 uCell;uniform float uFlip;uniform sampler2D uT;' +
    'float txt(vec2 c,vec2 h){float s=min(h.y*2.,h.x*2./uAsp)*.82;vec2 q=c/vec2(s*uAsp,s)+.5;vec2 k=clamp(q,.04,.96);float a=texture2D(uT,(uCell+vec2(k.x,1.-k.y))*vec2(.125,.25)).a;return a*step(abs(q.x-.5),.46)*step(abs(q.y-.5),.46);}' +
    'void main(){vec3 N=normalize(vN);vec3 V=normalize(uEye-vW);vec3 L=normalize(vec3(-.45,.85,.6));float d=max(dot(N,L)*.5+.5,0.);' +
    'vec3 col=uC*(.34+.78*d*d);col+=uC*max(N.y*uFlip,0.)*.1;' +
    'vec3 hv=normalize(L+V);col+=vec3(1.)*pow(max(dot(N,hv),0.),60.)*.28;col+=mix(uC,vec3(1.),.5)*pow(1.-max(dot(N,V),0.),3.)*.22;' +
    'col=mix(col,uC*1.06+.02,uG*.55);' +
    'float t=0.;if(uCell.x>=0.){if(uFace!=1.&&vO.z>.98){vec2 c=vL.xy;vec2 h=uH.xy;if(uH.y>uH.x&&uAsp<=1.){c.y-=uH.y-uH.x;h.y=uH.x;}t=txt(c,h);}' +
    'if(uFace>0.&&vO.y>.98)t=txt(vec2(vL.x,-vL.z),uH.xz);}' +
    'col=mix(col,uInk,t);float a=uA;if(uFlip<0.)a*=exp(vW.y*1.1);gl_FragColor=vec4(col*a,a);}';
  var FVS = 'attribute vec3 aS;uniform mat4 uVP;uniform vec3 uE;varying vec2 vP;void main(){vP=aS.xz*uE.xy;gl_Position=uVP*vec4(vP.x,0.,vP.y,1.);}';
  var FFS = 'precision highp float;varying vec2 vP;uniform vec4 uB[' + MAX + '];uniform vec4 uL[' + MAX + '];uniform vec4 uS;' +
    'void main(){float k=1.;vec3 g=vec3(0.);float ga=0.;for(int i=0;i<' + MAX + ';i++){vec4 b=uB[i];if(b.z<=0.)continue;vec2 q=abs(vP-b.xy)-b.zw;' +
    'float d=length(max(q,0.))+min(max(q.x,q.y),0.);float lift=uL[i].w;float o=lift<0.?0.:1.;lift=abs(lift);float s=.34+lift*.55;' +
    'k*=1.-uS.a*(1.-smoothstep(-s*.5,s,d))/(1.+lift*1.5);float e=exp(-max(d,0.)*1.7)*.34;g+=uL[i].rgb*e;ga+=max(uL[i].r,max(uL[i].g,uL[i].b))*e;}' +
    'ga=min(ga,.6);float a=1.-k*(1.-ga*.6);gl_FragColor=vec4(uS.rgb*(1.-k)+g*.75,a);}';

  /* Boîte arrondie : chaque sommet porte son coin et sa normale, la taille se règle au rendu. */
  function boxMesh() {
    var N = 4, us = [], i, f, a, b, v = [], idx = [];
    for (i = N; i >= 0; i--) us.push([-Math.tan(i / N * Math.PI / 4), -1]);
    for (i = 0; i <= N; i++) us.push([Math.tan(i / N * Math.PI / 4), 1]);
    var M = us.length;
    for (f = 0; f < 6; f++) {
      var ax = f >> 1, sg = f & 1 ? 1 : -1, b0 = v.length / 6;
      for (a = 0; a < M; a++) for (b = 0; b < M; b++) {
        var p = [0, 0, 0], s = [0, 0, 0];
        p[ax] = sg; s[ax] = sg; p[(ax + 1) % 3] = us[a][0]; s[(ax + 1) % 3] = us[a][1]; p[(ax + 2) % 3] = us[b][0]; s[(ax + 2) % 3] = us[b][1];
        v.push.apply(v, s.concat(norm(p)));
        if (a < M - 1 && b < M - 1) { var q = b0 + a * M + b; idx.push(q, q + 1, q + M, q + 1, q + M + 1, q + M) }
      }
    }
    return { v: new Float32Array(v), i: new Uint16Array(idx) };
  }

  var KEYS = ['x', 'y', 'z', 'w', 'h', 'd', 'ry', 'k', 'g', 'c0', 'c1', 'c2'];

  function Scene(cv) {
    this.cv = cv; this.vis = false; this.gen = 0; this.time = 0; this.waits = []; this.tweens = []; this.ptr = [0, 0]; this.sp = [0, 0];
    this.cam = { w: 8, h: 5, cy: 1, cx: 0, pitch: .4, yaw: 0 }; this.cc = null; this.cells = {}; this.nc = 0; this.b = [];
    for (var i = 0; i < MAX; i++) { var t = { x: 0, y: 0, z: 0, w: 1, h: 1, d: 1, ry: 0, k: 0, g: 0, c0: .5, c1: .5, c2: .5 }, c = {}, v = {}; KEYS.forEach(function (n) { c[n] = t[n]; v[n] = 0 }); this.b.push({ t: t, c: c, v: v, ox: 0, oy: 0, oz: 0, col: 'idle', cell: null, asp: 1, face: 0 }) }
    this.ok = this.gl_();
    if (!this.ok) { cv.hidden = true; root.classList.add('no-gl'); return }
    var self = this;
    this.theme();
    new IntersectionObserver(function (e) { self.vis = e[0].isIntersecting; self.wake() }, { rootMargin: '80px' }).observe(cv);
    if ('ResizeObserver' in window) new ResizeObserver(function () { self.wake(true) }).observe(cv);
    document.addEventListener('visibilitychange', function () { self.wake() });
    cv.addEventListener('webglcontextlost', function (e) { e.preventDefault(); self.ok = false });
    cv.addEventListener('webglcontextrestored', function () { self.ok = self.gl_(); self.cells = {}; self.nc = 0; self.relabel(); self.wake(true) });
    if (matchMedia('(hover: hover)').matches && !reduce) addEventListener('pointermove', function (e) { self.ptr = [e.clientX / innerWidth * 2 - 1, e.clientY / innerHeight * 2 - 1] }, { passive: true });
  }
  var S = Scene.prototype;

  S.gl_ = function () {
    var gl = this.gl = this.cv.getContext('webgl', { alpha: true, antialias: true, premultipliedAlpha: true, powerPreference: 'low-power' });
    if (!gl) return false;
    function prog(vs, fs) {
      var p = gl.createProgram();
      [[gl.VERTEX_SHADER, vs], [gl.FRAGMENT_SHADER, fs]].forEach(function (x) { var s = gl.createShader(x[0]); gl.shaderSource(s, x[1]); gl.compileShader(s); if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) console.error(gl.getShaderInfoLog(s)); gl.attachShader(p, s) });
      gl.bindAttribLocation(p, 0, 'aS'); gl.bindAttribLocation(p, 1, 'aN'); gl.linkProgram(p);
      if (!gl.getProgramParameter(p, gl.LINK_STATUS)) return null;
      var u = {}, n = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS), i, q;
      for (i = 0; i < n; i++) { q = gl.getActiveUniform(p, i).name.replace('[0]', ''); u[q] = gl.getUniformLocation(p, q) }
      return { p: p, u: u };
    }
    this.pb = prog(VS, FS); this.pf = prog(FVS, FFS); if (!this.pb || !this.pf) return false;
    var m = boxMesh(); this.n = m.i.length;
    this.vb = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, this.vb); gl.bufferData(gl.ARRAY_BUFFER, m.v, gl.STATIC_DRAW);
    this.ib = gl.createBuffer(); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, this.ib); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, m.i, gl.STATIC_DRAW);
    this.fb = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, this.fb); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, 0, -1, 1, 0, -1, -1, 0, 1, 1, 0, 1]), gl.STATIC_DRAW);
    this.ani = gl.getExtension('EXT_texture_filter_anisotropic'); this.tex = gl.createTexture(); this.at = document.createElement('canvas'); this.at.width = 2048; this.at.height = 1024; this.dirty = true;
    gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); gl.enable(gl.DEPTH_TEST); gl.depthFunc(gl.LEQUAL);
    return true;
  };

  S.theme = function () {
    var cs = getComputedStyle(this.cv), self = this; this.pal = {};
    ['idle', 'tile', 'hot', 'ok', 'alt', 'bad', 'shadow'].forEach(function (n) { self.pal[n] = rgb(cs.getPropertyValue('--b-' + n)) });
    this.shA = parseFloat(cs.getPropertyValue('--b-shadow-a')) || .5;
    this.b.forEach(function (b) { self.paint(b, b.col) }); this.wake(true);
  };
  S.paint = function (b, c) { b.col = c; var p = this.pal[c]; b.t.c0 = p[0]; b.t.c1 = p[1]; b.t.c2 = p[2] };

  /* Chaque texte occupe une case d'une texture partagée. */
  S.cell = function (txt, asp) {
    var key = txt + '|' + asp; if (this.cells[key]) return this.cells[key];
    if (this.nc >= 32) { this.cells = {}; this.nc = 0; var o = this; this.b.forEach(function (b) { if (b.txt != null && b.cell) b.cell = null }); this.at.getContext('2d').clearRect(0, 0, 2048, 1024); this.b.forEach(function (b) { if (b.txt != null) b.cell = o.cell(b.txt, b.asp) }); if (this.cells[key]) return this.cells[key] }
    var i = this.nc++, x = i % 8, y = i >> 3, g = this.at.getContext('2d');
    g.save(); g.translate(x * 256 + 128, y * 256 + 128); g.beginPath(); g.rect(-126, -126, 252, 252); g.clip(); g.clearRect(-128, -128, 256, 256);
    g.scale(1 / asp, 1); var size = asp > 1 ? 190 : 168; g.font = '700 ' + size + 'px Archivo, sans-serif';
    var w = g.measureText(txt).width, lim = 216 * asp; if (w > lim) { size *= lim / w; g.font = '700 ' + size + 'px Archivo, sans-serif' }
    g.fillStyle = '#fff'; g.textAlign = 'center'; g.textBaseline = 'alphabetic'; g.fillText(txt, 0, size * .355); g.restore();
    this.dirty = true; return (this.cells[key] = [x, y]);
  };
  S.relabel = function () { var s = this; s.cells = {}; s.nc = 0; s.at.getContext('2d').clearRect(0, 0, 2048, 1024); s.b.forEach(function (b) { if (b.txt != null) b.cell = s.cell(b.txt, b.asp) }); s.dirty = true; s.wake(true) };

  /* Règle la cible d'un bloc : il la rejoint en ressort, ou tout de suite avec snap. */
  S.set = function (i, o, snap) {
    var b = this.b[i], n;
    for (n in o) {
      if (n === 'c') this.paint(b, o.c);
      else if (n === 'txt') { b.txt = o.txt; b.asp = o.asp || 1; b.cell = o.txt == null ? null : this.cell(String(o.txt), b.asp) }
      else if (n === 'face') b.face = o.face;
      else if (n !== 'asp') b.t[n] = o[n];
    }
    if (snap || reduce) KEYS.forEach(function (k) { b.c[k] = b.t[k]; b.v[k] = 0 });
    this.wake(); return b;
  };
  S.wait = function (ms) {
    var self = this, g = this.gen;
    if (reduce) return this.alive(g) ? Promise.resolve() : Promise.reject(STOP);
    return new Promise(function (ok, no) { self.waits.push({ t: self.time + ms / 1000, ok: ok, no: no, g: g }); self.wake() });
  };
  S.alive = function (g) { return g === this.gen };
  /* Déplacement en arc : lift soulève le bloc, side le fait passer devant ou derrière. */
  S.move = function (i, o, dur, lift, side) {
    var b = this.b[i], self = this, from = {}, n, g = this.gen;
    if (reduce) { this.set(i, o, true); return Promise.resolve() }
    for (n in o) { from[n] = b.c[n] }
    return new Promise(function (ok, no) { self.tweens.push({ b: b, from: from, to: o, t0: self.time, dur: dur / 1000, lift: lift || 0, side: side || 0, ok: ok, no: no, g: g }); self.wake() });
  };
  S.run = function (fn) {
    this.gen++; this.waits.forEach(function (w) { w.no(STOP) }); this.waits = []; this.tweens.forEach(function (w) { w.b.ox = w.b.oy = w.b.oz = 0; w.no(STOP) }); this.tweens = [];
    if (!this.ok) return;
    fn(this, this.gen).catch(function (e) { if (e !== STOP) console.error(e) });
  };

  S.wake = function () {
    if (this.raf || !this.ok || !this.vis || document.hidden) return;
    var self = this; this.last = 0; this.raf = requestAnimationFrame(function f(t) {
      self.raf = 0; if (!self.ok || !self.vis || document.hidden) return;
      var dt = self.last ? Math.min((t - self.last) / 1000, .04) : .016; self.last = t; self.tick(dt); self.draw();
      if (!reduce) self.raf = requestAnimationFrame(f);
    });
  };

  S.tick = function (dt) {
    this.time += dt; var T = this.time, self = this, i, s, h = dt / 2;
    this.tweens = this.tweens.filter(function (w) {
      var p = Math.min((T - w.t0) / w.dur, 1), e = ease(p), a = Math.sin(Math.PI * e), n;
      for (n in w.to) { w.b.c[n] = w.b.t[n] = w.from[n] + (w.to[n] - w.from[n]) * e; w.b.v[n] = 0 }
      w.b.oy = a * w.lift; w.b.oz = a * w.side;
      if (p < 1) return true; w.b.oy = w.b.oz = 0; w.ok(); return false;
    });
    this.waits = this.waits.filter(function (w) { if (w.t > T) return true; if (w.g === self.gen) w.ok(); else w.no(STOP); return false });
    for (i = 0; i < MAX; i++) { var b = this.b[i]; KEYS.forEach(function (k) { if (b.c[k] === b.t[k] && !b.v[k]) return; for (s = 0; s < 2; s++) { b.v[k] += ((b.t[k] - b.c[k]) * 130 - b.v[k] * 17) * h; b.c[k] += b.v[k] * h } if (Math.abs(b.t[k] - b.c[k]) < 1e-4 && Math.abs(b.v[k]) < 1e-3) { b.c[k] = b.t[k]; b.v[k] = 0 } }) }
    if (!this.cc) { this.cc = {}; for (var n in this.cam) this.cc[n] = this.cam[n] }
    var f = 1 - Math.exp(-dt * 4); for (n in this.cam) this.cc[n] = reduce ? this.cam[n] : this.cc[n] + (this.cam[n] - this.cc[n]) * f;
    this.sp[0] += (this.ptr[0] - this.sp[0]) * f; this.sp[1] += (this.ptr[1] - this.sp[1]) * f;
  };

  S.draw = function () {
    var gl = this.gl, cv = this.cv, r = cv.getBoundingClientRect(), dpr = Math.min(devicePixelRatio || 1, innerWidth < 700 ? 2 : 1.75), W = Math.round(cv.clientWidth * dpr), H = Math.round(cv.clientHeight * dpr), i, self = this;
    if (!W || !H) return; if (cv.width !== W || cv.height !== H) { cv.width = W; cv.height = H }
    gl.viewport(0, 0, W, H); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    if (this.dirty) { gl.bindTexture(gl.TEXTURE_2D, this.tex); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, this.at); gl.generateMipmap(gl.TEXTURE_2D); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE); if (this.ani) gl.texParameterf(gl.TEXTURE_2D, this.ani.TEXTURE_MAX_ANISOTROPY_EXT, Math.min(8, gl.getParameter(this.ani.MAX_TEXTURE_MAX_ANISOTROPY_EXT))); this.dirty = false }
    var c = this.cc || this.cam, asp = W / H, t = Math.tan(FOV / 2), D = Math.max(c.w / 2 / (t * asp), c.h / 2 / t) + 1;
    var yaw = c.yaw + this.sp[0] * .16 + (reduce ? 0 : Math.sin(this.time * .35) * .035), pitch = Math.max(.08, c.pitch + this.sp[1] * .07);
    var at = [c.cx, c.cy, 0], eye = [at[0] + D * Math.sin(yaw) * Math.cos(pitch), at[1] + D * Math.sin(pitch), D * Math.cos(yaw) * Math.cos(pitch)];
    var VP = this.VP = mul(persp(FOV, asp, .5, 80), look(eye, at));
    var uB = new Float32Array(MAX * 4), uL = new Float32Array(MAX * 4);
    this.b.forEach(function (b, i) {
      var q = b.c; if (q.k < .03) return; var cs = Math.abs(Math.cos(q.ry)), sn = Math.abs(Math.sin(q.ry));
      uB.set([q.x + b.ox, q.z + b.oz, (q.w * cs + q.d * sn) / 2 * q.k, (q.d * cs + q.w * sn) / 2 * q.k], i * 4);
      uL.set([q.c0 * q.g, q.c1 * q.g, q.c2 * q.g, Math.max(0, q.y + b.oy)], i * 4);
    });
    this.boxes(VP, eye, -1); gl.clear(gl.DEPTH_BUFFER_BIT);
    gl.useProgram(this.pf.p); gl.depthMask(false); gl.bindBuffer(gl.ARRAY_BUFFER, this.fb); gl.enableVertexAttribArray(0); gl.disableVertexAttribArray(1); gl.vertexAttribPointer(0, 3, gl.FLOAT, false, 12, 0);
    var u = this.pf.u, sh = this.pal.shadow; gl.uniformMatrix4fv(u.uVP, false, VP); gl.uniform3f(u.uE, 14, 12, 0); gl.uniform4fv(u.uB, uB); gl.uniform4fv(u.uL, uL); gl.uniform4f(u.uS, sh[0], sh[1], sh[2], this.shA);
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4); gl.depthMask(true);
    this.boxes(VP, eye, 1);
  };
  S.boxes = function (VP, eye, flip) {
    var gl = this.gl, u = this.pb.u; gl.useProgram(this.pb.p);
    gl.bindBuffer(gl.ARRAY_BUFFER, this.vb); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, this.ib); gl.enableVertexAttribArray(0); gl.enableVertexAttribArray(1);
    gl.vertexAttribPointer(0, 3, gl.FLOAT, false, 24, 0); gl.vertexAttribPointer(1, 3, gl.FLOAT, false, 24, 12);
    gl.uniformMatrix4fv(u.uVP, false, VP); gl.uniform3fv(u.uEye, eye); gl.uniform1f(u.uFlip, flip);
    this.b.forEach(function (b) {
      var q = b.c, k = Math.max(0, q.k); if (k < .09) return;
      var h = [q.w / 2 * k, Math.max(.02, q.h) / 2 * k, q.d / 2 * k], lum = q.c0 * .3 + q.c1 * .59 + q.c2 * .11, ink = lum > .5 ? [.043, .071, .125] : [.93, .96, 1];
      gl.uniform3f(u.uP, q.x + b.ox, q.y + b.oy + h[1], q.z + b.oz); gl.uniform3fv(u.uH, h); gl.uniform1f(u.uR, .1); gl.uniform2f(u.uYaw, Math.cos(q.ry), Math.sin(q.ry));
      gl.uniform3f(u.uC, q.c0, q.c1, q.c2); gl.uniform3fv(u.uInk, ink); gl.uniform1f(u.uG, q.g); gl.uniform1f(u.uA, (flip < 0 ? .2 : 1) * Math.min(1, k * 1.6)); gl.uniform1f(u.uFace, b.face); gl.uniform1f(u.uAsp, b.asp);
      gl.uniform2f(u.uCell, b.cell ? b.cell[0] : -1, b.cell ? b.cell[1] : -1); gl.drawElements(gl.TRIANGLES, gl._n || this.n, gl.UNSIGNED_SHORT, 0);
    }, this);
  };
  /* Bloc le plus proche d'un point de l'écran. */
  S.pick = function (cx, cy) {
    var r = this.cv.getBoundingClientRect(), best = -1, bd = 60, m = this.VP; if (!m) return -1;
    this.b.forEach(function (b, i) {
      if (b.c.k < .5) return; var p = [b.c.x, b.c.y + b.c.h / 2, b.c.z], w = m[3] * p[0] + m[7] * p[1] + m[11] * p[2] + m[15];
      var x = ((m[0] * p[0] + m[4] * p[1] + m[8] * p[2] + m[12]) / w * .5 + .5) * r.width + r.left, y = (.5 - (m[1] * p[0] + m[5] * p[1] + m[9] * p[2] + m[13]) / w * .5) * r.height + r.top;
      var d = Math.abs(x - cx) + Math.max(0, Math.abs(y - cy) - 90); if (d < bd) { bd = d; best = i }
    });
    return best;
  };

  /* ---------- accueil : un vrai tri à bulle ---------- */
  function hero(cv, cap) {
    var E = new Scene(cv); if (!E.ok) return null;
    var small = innerWidth < 700, N = small ? 7 : 9, gap = 1.16, order = [];
    function X(i) { return (i - (N - 1) / 2) * gap }
    function say(t, k) { cap.textContent = t; cap.dataset.k = k || '' }
    E.cam = { w: N * gap + (small ? .5 : 2.2), h: small ? 5 : 5.3, cx: small ? -.2 : -.5, cy: small ? 1.35 : 1.05, pitch: .3, yaw: small ? -.3 : -.38 };
    function shuffle() { var a = [], i, j, t; for (i = 1; i <= N; i++) a.push(i); do { for (i = N - 1; i > 0; i--) { j = Math.random() * (i + 1) | 0; t = a[i]; a[i] = a[j]; a[j] = t } } while (a[N - 1] === N || a[0] === 1); return a }
    var first = true;
    async function loop(E, g) {
      do {
        var v = shuffle(), i, j, t, n;
        if (first) { order = v.map(function (x) { return x - 1 }); order.forEach(function (b, i) { E.set(b, { x: X(i), y: 5 + i * .7, z: 0, w: 1, d: 1, h: .55 + (b + 1) * (small ? .34 : .29), k: 1, g: 0, c: 'idle', txt: b + 1 }, true) }); first = false; say('Un tableau en désordre') }
        else { order = v.map(function (x) { return x - 1 }); say('Un tableau en désordre'); order.forEach(function (b, i) { E.set(b, { c: 'idle', g: 0 }); if (!reduce) E.move(b, { x: X(i), y: 0, z: 0 }, 900, 1.2 + (i % 3) * .5, i % 2 ? 1.4 : -1.4).catch(function () { }) }) }
        order.forEach(function (b) { E.b[b].t.y = 0 });
        await E.wait(1700);
        for (i = N - 1; i > 0; i--) {
          var moved = false;
          for (j = 0; j < i; j++) {
            var a = order[j], b = order[j + 1], pace = i === N - 1 ? 1 : .72;
            E.set(a, { c: 'hot', g: 1 }); E.set(b, { c: 'hot', g: 1 });
            say('t[' + (j + 1) + '] > t[' + (j + 2) + '] ?  ' + (a + 1) + ' > ' + (b + 1), 'q'); await E.wait(430 * pace);
            if (a > b) {
              say((a + 1) + ' > ' + (b + 1) + ' : on échange', 'x'); moved = true;
              order[j] = b; order[j + 1] = a;
              await Promise.all([E.move(a, { x: X(j + 1) }, 520 * pace, .35, 1.25), E.move(b, { x: X(j) }, 520 * pace, .15, -1.1)]);
            } else { say((a + 1) + ' < ' + (b + 1) + ' : bien placés'); await E.wait(200 * pace) }
            E.set(a, { c: 'idle', g: 0 }); E.set(b, { c: 'idle', g: 0 });
          }
          E.set(order[i], { c: 'ok', g: .7 }); if (!moved) break;
        }
        say('Trié !', 'ok');
        for (n = 0; n < N; n++) { E.set(order[n], { c: 'ok', g: 1 }); if (!reduce) E.move(order[n], { ry: E.b[order[n]].t.ry + Math.PI * 2 }, 900, 1, 0).catch(function () { }); await E.wait(85) }
        await E.wait(3200);
        order.forEach(function (b) { E.b[b].t.ry = E.b[b].c.ry = 0; E.b[b].v.ry = 0 });
      } while (!reduce);
    }
    E.start = function () { E.b.forEach(function (b, i) { if (i < N) { b.t.ry = b.c.ry = 0; b.t.y = Math.max(0, b.t.y); b.t.z = 0 } }); E.run(loop) };
    cv.addEventListener('click', function (e) { var i = E.pick(e.clientX, e.clientY); if (i >= 0 && !reduce) { E.b[i].v.y = 9; E.b[i].v.ry = 0; E.b[i].c.y += .001; E.set(i, { g: 1 }); setTimeout(function () { if (E.b[i].col === 'idle') E.set(i, { g: 0 }) }, 500) } });
    E.start(); return E;
  }

  /* ---------- apprendre : cinq idées, les mêmes blocs ---------- */
  function hideFrom(E, n) { for (var i = n; i < MAX; i++) E.set(i, { k: 0, g: 0 }) }
  var CH = [
    { // une variable est une boîte
      cam: { w: 4.8, h: 4.5, cx: 0, cy: 1.05, pitch: .62, yaw: -.5 },
      go: async function (E, line) {
        var W = { ry: 0, y: 0, k: 1, g: 0, c: 'tile', txt: null };
        [[0, -.92, 2, 1.25, .16], [-.92, 0, .16, 1.25, 1.7], [.92, 0, .16, 1.25, 1.7], [0, .92, 2, .95, .16]].forEach(function (p, i) { E.set(i, Object.assign({}, W, { x: p[0], z: p[1], w: p[2], h: p[3], d: p[4] })) });
        E.set(3, { txt: 'x', face: 0 }); E.set(4, Object.assign({}, W, { x: 0, z: 0, w: 1.7, h: .12, d: 1.7 })); hideFrom(E, 5);
        line(0); await E.wait(1300);
        do {
          for (var n = 0; n < 2; n++) {
            var v = n ? 8 : 5, i = 5 + n, o = n ? 5 : 6;
            line(1 + n);
            E.set(i, { x: 0, y: 4.2, z: 0, w: 1.2, h: 1.2, d: 1.2, ry: 0, k: 1, g: .8, c: n ? 'ok' : 'hot', txt: v, face: 2 }, true);
            if (E.b[o].t.k) E.move(o, { x: 2.6, y: 0, z: 1.2, ry: -1.2, k: 0 }, 800, 2, 0).catch(function () { });
            await E.move(i, { y: .13 }, 620); E.b[4].v.y = -.6; await E.wait(1500);
          }
          line(3); E.set(6, { g: 1 }); if (!reduce) await E.move(6, { y: .13 }, 700, .7); await E.wait(1700);
        } while (!reduce);
      }
    },
    { // une condition choisit un chemin
      cam: { w: 9.6, h: 5, cx: -.35, cy: .3, pitch: .72, yaw: -.2 },
      go: async function (E, line) {
        var P = [[-3.4, 0], [-2.25, 0], [-1.1, 0], [.05, -.85], [1.2, -1.35], [2.6, -1.35], [.05, .85], [1.2, 1.35], [2.6, 1.35]];
        P.forEach(function (p, i) { var e = i === 5 || i === 8; E.set(i, { x: p[0], z: p[1], y: 0, w: e ? 1.5 : 1, d: e ? 1.5 : 1, h: .22, ry: 0, k: 1, g: 0, c: 'tile', face: 1, txt: i === 5 ? 'VRAI' : i === 8 ? 'FAUX' : i === 2 ? '?' : null }) });
        hideFrom(E, 10); var note = 14;
        do {
          for (var r = 0; r < 2; r++) {
            note = r ? 7 : 14; var yes = note >= 10, path = yes ? [3, 4, 5] : [6, 7, 8], c = yes ? 'ok' : 'bad', i;
            for (i = 0; i < 9; i++) E.set(i, { c: 'tile', g: 0 });
            line(0); E.set(9, { x: P[0][0], z: 0, y: 3.4, w: .82, h: .82, d: .82, ry: 0, k: 1, g: .5, c: 'hot', txt: note, face: 2 }, true);
            await E.move(9, { y: .22 }, 600); await E.wait(500);
            line(1); for (i = 1; i < 3; i++) await E.move(9, { x: P[i][0] }, 420, .7);
            E.set(2, { c: 'hot', g: 1 }); await E.wait(900); E.set(2, { c: 'tile', g: 0 }); E.set(9, { c: c, g: .9 }); line(yes ? 2 : 3);
            for (i = 0; i < 3; i++) { await E.move(9, { x: P[path[i]][0], z: P[path[i]][1] - (i === 2 ? .0 : 0) }, 420, .7); E.set(path[i], { c: c, g: .8 }) }
            line(yes ? 2 : 4); if (!reduce) await E.move(9, { ry: Math.PI * 2, y: .22 }, 700, .9); await E.wait(1500);
            if (reduce) break;
            await E.move(9, { k: 0 }, 300);
          }
        } while (!reduce);
      }
    },
    { // une boucle est un circuit
      cam: { w: 7.2, h: 6, cx: 0, cy: -.1, pitch: .82, yaw: -.12 },
      go: async function (E, line) {
        var R = 2.65, i; function at(i) { var a = (i - 1) / 10 * Math.PI * 2 - Math.PI * .75; return [Math.cos(a) * R, Math.sin(a) * R * .92] }
        for (i = 1; i <= 10; i++) { var p = at(i); E.set(i - 1, { x: p[0], z: p[1], y: 0, w: 1.08, h: .22, d: 1.08, ry: 0, k: 1, g: 0, c: 'tile', txt: i, face: 1 }) }
        hideFrom(E, 11);
        do {
          for (i = 0; i < 10; i++) E.set(i, { c: 'tile', g: 0 });
          var q = at(1); E.set(10, { x: q[0], z: q[1], y: 3.2, w: .78, h: .78, d: .78, ry: 0, k: 1, g: .6, c: 'hot', txt: 1, face: 2 }, true); line(0);
          await E.move(10, { y: .22 }, 560);
          for (i = 1; i <= 10; i++) {
            if (i > 1) { line(0); q = at(i); E.set(10, { txt: i }); await E.move(10, { x: q[0], z: q[1] }, 360, .85) }
            line(1); E.set(i - 1, { c: 'ok', g: .7 }); await E.wait(i < 3 ? 520 : 170);
          }
          line(2); await E.wait(300); if (reduce) break;
          E.move(10, { x: 0, z: 0, ry: Math.PI * 2 }, 900, 1.8).catch(function () { });
          for (i = 0; i < 10; i++) { E.b[i].v.y = 5; await E.wait(55) }
          await E.wait(1900); await E.move(10, { k: 0 }, 260);
        } while (!reduce);
      }
    },
    { // un tableau est une rangée
      cam: { w: 10, h: 5.4, cx: .1, cy: 1.5, pitch: .3, yaw: -.3 },
      go: async function (E, line) {
        var V = [4, 7, 2, 6, 9, 3, 8, 5], i; function X(i) { return (i - 3.5) * 1.08 } function H(v) { return .4 + v * .24 }
        hideFrom(E, 10);
        do {
          V.forEach(function (v, i) { E.set(i, { x: X(i), z: 0, y: 0, w: .94, d: .94, h: H(v), ry: 0, k: 1, g: 0, c: 'idle', txt: v, face: 0 }) });
          E.set(8, { x: X(0), z: 1.05, y: 0, w: .8, h: .12, d: .34, ry: 0, k: 0, g: 0, c: 'alt', txt: null });
          E.set(9, { k: 0 }); await E.wait(900);
          line(0); var m = 0; E.set(0, { c: 'hot', g: .8 }); E.set(9, { x: X(0), y: H(V[0]) + .45, z: 0, w: 1.3, h: .56, d: .56, ry: 0, k: 1, g: .8, c: 'hot', txt: 'max', asp: 2.2, face: 0 }, true); await E.wait(1300);
          for (i = 1; i < 8; i++) {
            line(1); E.set(8, { x: X(i), k: 1, g: .6 }); await E.wait(330); line(2); E.set(i, { g: .35 }); await E.wait(420);
            if (V[i] > V[m]) { line(3); E.set(m, { c: 'idle', g: 0 }); m = i; E.set(m, { c: 'hot', g: .9 }); await E.move(9, { x: X(m), y: H(V[m]) + .45 }, 520, .5); await E.wait(350) } else E.set(i, { g: 0 });
          }
          line(5); E.set(8, { k: 0 }); E.set(m, { c: 'ok', g: 1 }); E.set(9, { c: 'ok', g: 1 }); if (!reduce) await E.move(9, { ry: Math.PI * 2 }, 800, .5); await E.wait(2300);
          E.b[9].c.ry = E.b[9].t.ry = 0;
        } while (!reduce);
      }
    },
    { // un appel attend le suivant
      cam: { w: 5.4, h: 5, cx: 0, cy: 1.45, pitch: .26, yaw: -.42 },
      go: async function (E, line) {
        var R = ['1', '2 × 1 = 2', '3 × 2 = 6', '4 × 6 = 24'], i;
        hideFrom(E, 0);
        do {
          for (i = 0; i < 4; i++) {
            line(i === 3 ? 1 : 0); E.set(i, { x: 0, z: 0, y: 5.4, w: 3, h: .68, d: 1.5, ry: 0, k: 1, g: .7, c: 'hot', txt: 'fact(' + (4 - i) + ')', asp: 4, face: 0 }, true);
            await E.move(i, { y: i * .75 }, 560); if (i) E.set(i - 1, { c: 'idle', g: 0 }); if (i < 3) { line(4); await E.wait(620) } else { line(1); await E.wait(500) }
          }
          for (i = 3; i >= 0; i--) {
            line(i === 3 ? 2 : 4); E.set(i, { c: 'ok', g: .9, txt: R[3 - i], asp: 4 }); await E.wait(1250);
            if (i) await E.move(i, { x: 3.4, y: i * .75 + .6, ry: -.7, k: 0 }, 520, .4);
          }
          if (!reduce) await E.move(0, { ry: Math.PI * 2 }, 900, .9); await E.wait(2200);
          if (!reduce) await E.move(0, { k: 0 }, 300);
        } while (!reduce);
      }
    }
  ];

  function story(sec) {
    var cv = sec.querySelector('canvas'), arts = [].slice.call(sec.querySelectorAll('.idea')), btns = [].slice.call(sec.querySelectorAll('.idea-nav button')), cur = -1, E = new Scene(cv), rail = sec.querySelector('.idea-nav');
    var lines = arts.map(function (a) { return [].slice.call(a.querySelectorAll('.idea-code .ln')) });
    function pick(k) {
      if (k === cur) return; cur = k;
      arts.forEach(function (a, i) { a.classList.toggle('on', i === k); a.classList.toggle('past', i < k) });
      btns.forEach(function (b, i) { if (i === k) b.setAttribute('aria-current', 'step'); else b.removeAttribute('aria-current') });
      if (!E.ok) return;
      E.cam = CH[k].cam;
      E.run(function (E) { return CH[k].go(E, function (n) { lines[k].forEach(function (l, i) { l.classList.toggle('cur', i === n) }) }) });
    }
    function sync() {
      var r = sec.getBoundingClientRect(), span = r.height - innerHeight, p = Math.max(0, Math.min(.9999, -r.top / span));
      rail.style.setProperty('--p', p); pick(Math.floor(p * 5));
    }
    btns.forEach(function (b, i) { b.addEventListener('click', function () { var r = sec.getBoundingClientRect(); scrollTo({ top: scrollY + r.top + (r.height - innerHeight) * (i + .5) / 5, behavior: reduce ? 'auto' : 'smooth' }) }) });
    addEventListener('scroll', sync, { passive: true }); addEventListener('resize', sync); sync(); return E;
  }

  /* ---------- 500 tests qui passent au vert ---------- */
  function tests(cv) {
    var g = cv.getContext('2d'), N = 500, t0 = 0, raf = 0, done = false;
    function draw(t) {
      var W = cv.clientWidth, dpr = Math.min(devicePixelRatio || 1, 2), cols = W < 500 ? 25 : W < 900 ? 36 : 50, rows = Math.ceil(N / cols), s = W / cols, H = rows * s, cs = getComputedStyle(cv), i;
      cv.style.height = H + 'px'; cv.width = W * dpr; cv.height = H * dpr; g.scale(dpr, dpr);
      var off = cs.getPropertyValue('--line-strong'), on = cs.getPropertyValue('--accent-text'), max = cols + rows;
      for (i = 0; i < N; i++) {
        var x = i % cols, y = i / cols | 0, p = done ? 1 : Math.max(0, Math.min(1, t * 1.9 - (x + y + (i * 7919 % 13)) / (max + 13))), k = Math.min(1, p * 5), e = 1 + Math.sin(Math.PI * k) * .35, z = s * .56 * e;
        g.globalAlpha = k > .4 ? 1 : .55; g.fillStyle = k > .4 ? on : off; g.beginPath(); if (g.roundRect) g.roundRect((x + .5) * s - z / 2, (y + .5) * s - z / 2, z, z, z * .28); else g.rect((x + .5) * s - z / 2, (y + .5) * s - z / 2, z, z); g.fill();
      }
    }
    function go(t) { if (!t0) t0 = t; var p = (t - t0) / 2600; if (p >= 1) { done = true; draw(1); return } draw(p); raf = requestAnimationFrame(go) }
    if (reduce) done = true; draw(0);
    new IntersectionObserver(function (e, o) { if (e[0].isIntersecting) { o.disconnect(); if (!done) requestAnimationFrame(go) } }, { threshold: .3 }).observe(cv);
    addEventListener('resize', function () { if (done || !t0) draw(done ? 1 : 0) }); return function () { if (done || !t0) draw(done ? 1 : 0) };
  }

  /* ---------- apparitions et relief ---------- */
  function reveals() {
    var els = [].slice.call(document.querySelectorAll('.sec-h, .bento > .card, .trust > .card, .kv > .card, .parts > li, .faq details, .contact-card, .film-big, .pg-stage, .codeblock, .dl, .news'));
    if (reduce || !('IntersectionObserver' in window)) return;
    var io = new IntersectionObserver(function (es) { var n = 0; es.forEach(function (e) { if (!e.isIntersecting) return; e.target.style.setProperty('--i', n++); e.target.classList.add('in'); io.unobserve(e.target) }) }, { rootMargin: '0px 0px -8% 0px' });
    els.forEach(function (e) { if (e.getBoundingClientRect().top > innerHeight * .9) { e.classList.add('rv'); io.observe(e) } });
    if (matchMedia('(hover: hover) and (pointer: fine)').matches) [].forEach.call(document.querySelectorAll('.bento > .card'), function (c) {
      c.addEventListener('pointermove', function (e) { var r = c.getBoundingClientRect(); c.style.setProperty('--rx', ((.5 - (e.clientY - r.top) / r.height) * 5).toFixed(2) + 'deg'); c.style.setProperty('--ry', (((e.clientX - r.left) / r.width - .5) * 6).toFixed(2) + 'deg') });
      c.addEventListener('pointerleave', function () { c.style.removeProperty('--rx'); c.style.removeProperty('--ry') });
    });
    var win = document.getElementById('hero-win'), tick = false;
    function tilt() { tick = false; var r = win.parentNode.getBoundingClientRect(), p = Math.max(0, Math.min(1, (innerHeight - r.top) / (innerHeight * .75))); win.style.setProperty('--t', (1 - p).toFixed(3)) }
    addEventListener('scroll', function () { if (!tick) { tick = true; requestAnimationFrame(tilt) } }, { passive: true }); tilt();
  }

  /* ---------- départ ---------- */
  var scenes = [], redraw, cap = document.getElementById('sort-cap'), h = hero(document.getElementById('sort'), cap);
  if (h) { scenes.push(h); document.getElementById('sort-again').addEventListener('click', function () { h.start() }) } else document.querySelector('.stage-bar').hidden = true;
  var hl = window.senalgoHl;
  [].forEach.call(document.querySelectorAll('.idea-code'), function (p) { p.innerHTML = p.textContent.replace(/^\n|\s+$/g, '').split('\n').map(function (l) { return '<div class="ln"><span class="tx">' + (hl ? hl(l, 'algo') : l) + '</span></div>' }).join('') });
  var st = story(document.getElementById('idees')); if (st.ok) scenes.push(st);
  redraw = tests(document.getElementById('tests')); reveals();
  function theme() { scenes.forEach(function (s) { s.theme() }); redraw() }
  new MutationObserver(theme).observe(root, { attributes: true, attributeFilter: ['data-theme'] });
  matchMedia('(prefers-color-scheme: light)').addEventListener('change', theme);
  if (document.fonts) document.fonts.load('700 100px Archivo', '0123456789').then(function () { scenes.forEach(function (s) { s.relabel() }) });
  window.senalgoScenes = scenes;
})();
