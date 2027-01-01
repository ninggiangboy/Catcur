"use strict";

/* The behavior state machine, ported from Sources/CatcurCore. Thresholds are in points and seconds
   and follow docs/requirements.md. WebParityTests compares the two. */
(function (root) {
  const { pose, mix, ease } = root.CatArt;
  const PI = Math.PI, sin = Math.sin, cos = Math.cos, max = Math.max, min = Math.min;
  const clamp = (v, low, high) => max(low, min(high, v));
  const wrapAngle = (a) => Math.atan2(sin(a), cos(a));
  const distance = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);

  const T = {
    standingGap: 16, followStart: 60, noticeTime: 0.12, maxSpeed: 950, braking: 1700, runSpeed: 260,
    sitAfterArriving: 1.2, idleActionStillness: 1.5, loafAfterStill: 14, sleepAfterStill: 32,
    groom: 3, yawn: 1.7, tilt: 2, stretch: 1.1,
    besideDistance: 70, swatTime: 0.5, crouchTime: 0.32, leapTime: 0.4, leapMaxDistance: 340, fastRunSpeed: 200, landingSwatDistance: 90,
    stalkDriftDistance: 130, gentleSpeed: 2400, driftDecay: 45, stalkTime: 0.95, stalkCooldown: 6,
    scrollEnd: 0.35, scrollGain: 2.2, rollMaxSpeed: 620, rollStopSpeed: 70, rollEdgeMargin: 70,
    smallestSwing: 10, hardSwing: 60, purrSwings: 5, purrWindow: 1.2, purrTime: 2.6, purrCooldown: 4,
    dizzySwings: 4, dizzyWindow: 0.7, dizzyTime: 2.3, dizzyCooldown: 7,
    menuScale: 0.45, menuFollowDistance: 14,
    textGap: 16, catHeight: 100, typingScale: 0.45, typingMoveDistance: 8, textCursorLinger: 0.4,
    trailTime: 0.14, trailMaxReach: 56, hiddenCursorLaserScale: 1.4,
  };

  const PRIORITY = { dizzy: 6, roll: 5, pounce: 4, crouch: 4, swatL: 3, swatR: 3, purr: 2, stalk: 1 };
  /* How quickly the current pose approaches the target pose. */
  const RATE = { move: 26, pounce: 26, arrived: 11, sit: 9, loaf: 4.5, sleep: 3.5, swatL: 34, swatR: 34, stalk: 15, crouch: 15, roll: 20, dizzy: 13, stretch: 9, yawn: 9, purr: 9, groom: 10, tilt: 10, notice: 14 };
  /* How much the eyes and head follow the laser dot. */
  const TRACKING = { sit: 1, notice: 1, arrived: 1, loaf: 0.7, stalk: 0.8, crouch: 0.8, tilt: 0.8, move: 0.5, swatL: 0.6, swatR: 0.6 };
  const IDLE = { groom: T.groom, yawn: T.yawn, tilt: T.tilt, stretch: T.stretch };

  const spring = () => ({ value: 0, velocity: 0 });
  function stepSpring(s, to, stiffness, damping, dt) {
    s.velocity += ((to - s.value) * stiffness - s.velocity * damping) * dt;
    s.value += s.velocity * dt;
  }

  class CatBrain {
    constructor() {
      this.state = "sit";
      this.screen = { minX: 0, minY: 0, maxX: 1e6, maxY: 1e6 };
      this.baseScale = 0.96;
      this.scale = 0.96;
      this.forcedSleep = false;
      this.menu = null; // { x, y, width, height }
      this.pointer = null;
      this.isOverText = false;
      this.isTyping = false;
      this.position = { x: 0, y: 0 };
      this.velocity = { x: 0, y: 0 };
      this.yaw = 1.05;
      this.yawVelocity = 0;
      this.stride = 0;
      this.side = -1;
      this.output = pose("sit", 0);
      this._reduceMotion = false;

      this.turns = [];
      this.drift = 0;
      this.direction = 0;
      this.swing = 0;

      this.now = 0;
      this.started = false;
      this.clip = 0;
      this.lastMove = 0;
      this.lastSampleTime = 0;
      this.textLostTime = null;
      this.typingStart = { x: 0, y: 0 };
      this.idleNext = 4;
      this.idleLast = null;

      this.paw = 0;
      this.combo = 0;
      this.stalkReady = 0;
      this.purrReady = 0;
      this.dizzyReady = 0;
      this.leapFrom = { x: 0, y: 0 };
      this.leapTo = { x: 0, y: 0 };
      this.leapHeight = 0;
      this.queued = null; // a reaction that arrived mid-leap and starts on landing
      this.wheelTime = -9;
      this.rollSpeed = 0;
      this.spin = 0;

      this.current = pose("sit", 0);
      this.look = [0, 0, 0];
      this.lean = 0;
      this.lastSpeed = 0;
      this.tail = spring();
      this.ear = spring();
      this.squash = spring();
      this.shake = 0;
    }

    get speed() { return Math.hypot(this.velocity.x, this.velocity.y); }
    get reduceMotion() { return this._reduceMotion; }
    set reduceMotion(on) {
      this._reduceMotion = on;
      if (on && this.state === "roll") { this.spin = 0; this.rollSpeed = 0; this.go("sit"); }
    }

    // ---------- Events ----------

    /* Brings the state up to an event's time, so that what it starts is timed from the event. */
    catchUp(time) { if (this.started) this.update(time); }

    pointerMoved(point, time) {
      this.catchUp(time);
      const previous = this.pointer;
      if (!previous) { this.pointer = point; this.lastSampleTime = time; return; }
      const dx = point.x - previous.x, dy = point.y - previous.y;
      if (dx === 0 && dy === 0) return;
      const dt = time - this.lastSampleTime;
      this.pointer = point;
      this.lastSampleTime = time;
      if (Math.hypot(dx, dy) > 0.5) this.lastMove = time;
      if (this.isTyping && distance(point, this.typingStart) > T.typingMoveDistance) this.isTyping = false;
      if (this.forcedSleep || this.menu) { this.resetGestures(); return; }
      this.gesture(dx, dy, dt, time);
      this.detectShake(time);
    }

    gesture(dx, dy, dt, time) {
      const d = Math.hypot(dx, dy);
      if (d / max(dt, 1 / 240) < T.gentleSpeed) this.drift += d;
      const direction = dx > 0 ? 1 : dx < 0 ? -1 : 0;
      if (direction !== 0 && direction !== this.direction) {
        if (this.swing > T.smallestSwing) this.turns.push({ time, length: this.swing });
        this.swing = 0;
        this.direction = direction;
      }
      this.swing += Math.abs(dx);
      this.turns = this.turns.filter((q) => time - q.time < T.purrWindow);
    }

    resetGestures() { this.drift = 0; this.turns = []; }

    detectShake(time) {
      const hard = this.turns.filter((q) => time - q.time < T.dizzyWindow && q.length > T.hardSwing).length;
      const gentle = this.turns.filter((q) => time - q.time < T.purrWindow && q.length <= T.hardSwing).length;
      if (hard >= T.dizzySwings && time >= this.dizzyReady) {
        this.dizzyReady = time + T.dizzyTime + T.dizzyCooldown;
        this.resetGestures();
        if (this.state === "pounce") this.queued = "dizzy";
        else if (this.state !== "dizzy") this.startDizzy();
      } else if (gentle >= T.purrSwings && hard < 2 && time >= this.purrReady && (PRIORITY[this.state] || 0) <= PRIORITY.purr) {
        this.purrReady = time + T.purrCooldown;
        this.resetGestures();
        this.velocity = { x: 0, y: 0 };
        this.go("purr");
      }
    }

    /* Call with what the pointer shows now. */
    setOverText(on, time) {
      this.catchUp(time);
      if (on) { this.isOverText = true; this.textLostTime = null; }
      else if (this.isOverText && this.textLostTime == null) this.textLostTime = time;
    }

    /* A key was pressed: get out of the way until the pointer is used again. */
    typed(time) {
      this.catchUp(time);
      if (this.isTyping || this.forcedSleep || this.menu || !this.pointer) return;
      this.isTyping = true;
      this.typingStart = this.pointer;
      this.lastMove = time; // a woken cat should not doze off again before it has moved
      this.resetGestures();
    }

    leftClick(time) {
      this.catchUp(time);
      this.lastMove = time;
      this.isTyping = false;
      if (this.forcedSleep) return;
      // Choosing from a menu gets a tap from where the cat stands: a pounce would go under the menu.
      if (this.menu) {
        if (!this.isSwat()) this.paw = 0;
        this.combo = 0;
        this.swat();
        return;
      }
      // A swat or a pounce would land on the field being clicked.
      if (this.isOverText) return;
      if (this.state === "dizzy" || this.state === "roll" || this.state === "pounce") return;
      const target = this.standingTarget();
      if (!target) return;
      if (distance(target, this.position) > T.besideDistance) {
        if (this.reduceMotion || this.state === "crouch") return;
        if (this.speed > T.fastRunSpeed) this.startLeap(target);
        else this.go("crouch");
      } else if (this.state !== "crouch") {
        if (!this.isSwat()) this.paw = 0;
        this.combo = 0;
        this.swat();
      }
    }

    /* delta is the scroll distance in points; positive rolls toward the pointer. */
    scroll(delta, time) {
      if (delta === 0) return;
      this.catchUp(time);
      this.lastMove = time;
      if (this.forcedSleep || this.menu || this.reduceMotion || this.state === "dizzy") return;
      this.wheelTime = time;
      this.rollSpeed = clamp(this.rollSpeed + delta * T.scrollGain, -T.rollMaxSpeed, T.rollMaxSpeed);
      if (this.state === "pounce") { if (this.queued !== "dizzy") this.queued = "roll"; }
      else if (this.state !== "roll") this.startRoll();
    }

    setMenu(rect, time) {
      this.catchUp(time);
      if (rect && !this.menu && !this.forcedSleep && this.state !== "move" && this.state !== "sit" && this.state !== "arrived") {
        this.rollSpeed = 0;
        this.spin = 0;
        this.combo = 0;
        this.queued = null;
        this.velocity = { x: 0, y: 0 };
        this.go("arrived");
      }
      if (!rect !== !this.menu) { this.lastMove = time; this.resetGestures(); }
      this.menu = rect;
    }

    setForcedSleep(on, time) {
      if (on === this.forcedSleep) return;
      this.catchUp(time);
      this.forcedSleep = on;
      this.velocity = { x: 0, y: 0 };
      this.queued = null;
      this.rollSpeed = 0;
      this.spin = 0;
      this.resetGestures();
      this.lastMove = time;
      if (on) this.go("sleep");
      else { this.shake = 1; this.go("stretch"); }
    }

    teleport(point) {
      this.position = { x: point.x, y: point.y };
      this.velocity = { x: 0, y: 0 };
      if (!this.forcedSleep) this.go("arrived");
    }

    // ---------- Time ----------

    /* Advances to `time` in steps no longer than a sixtieth of a second so springs stay stable. */
    update(time) {
      if (!this.started) {
        this.started = true;
        this.now = time;
        this.lastMove = max(this.lastMove, time);
        this.step(1 / 60);
        return;
      }
      if (time <= this.now) return;
      let remaining = min(0.25, time - this.now);
      this.now = time - remaining;
      while (remaining > 1e-9) {
        const dt = min(remaining, 1 / 60);
        this.now += dt;
        this.step(dt);
        remaining -= dt;
      }
    }

    standingOffset() { return 50 * this.scale + T.standingGap; }

    /* Where the cat wants its feet: beside the pointer on the side it comes from, or beside an open menu. */
    standingTarget() {
      const pointer = this.pointer;
      if (!pointer) return null;
      const { minX, minY, maxX, maxY } = this.screen, scale = this.scale, menu = this.menu;
      const offset = this.standingOffset();
      if ((this.position.x - pointer.x) * this.side < -20) this.side = -this.side;
      if (pointer.x + this.side * offset < minX + 55 * scale) this.side = 1;
      else if (pointer.x + this.side * offset > maxX - 55 * scale) this.side = -1;
      const reach = T.catHeight * scale;
      let y = min(maxY - 14 * scale, max(minY + reach, pointer.y + 30 * scale));
      if ((this.isOverText || this.isTyping) && !menu) {
        const below = pointer.y + T.textGap + reach;
        y = below <= maxY - 14 * scale ? below : max(minY + reach, pointer.y - T.textGap);
      }
      if (menu) { // slide along the edge of an open menu, never over it
        const gap = 46 * scale + 8, left = menu.x - gap, right = menu.x + menu.width + gap, goLeft = left > minX + 40 * scale;
        this.side = goLeft ? -1 : 1;
        return { x: goLeft ? left : min(maxX - 40 * scale, right), y };
      }
      return { x: pointer.x + this.side * offset, y };
    }

    go(next) {
      this.state = next;
      this.clip = 0;
      if (next === "sit") this.idleNext = this.now + 2.5 + Math.random() * 3.5;
    }

    pickIdle() {
      const choices = ["groom", "tilt", "yawn", "tilt", "groom"].filter((c) => c !== this.idleLast);
      this.idleLast = choices[Math.floor(Math.random() * choices.length)];
      return this.idleLast;
    }

    isSwat() { return this.state === "swatL" || this.state === "swatR"; }

    swat() {
      this.go(this.paw % 2 === 0 ? "swatL" : "swatR");
      this.paw += 1;
    }

    startLeap(target) {
      const dx = target.x - this.position.x, dy = target.y - this.position.y, length = Math.hypot(dx, dy);
      const k = length > T.leapMaxDistance ? T.leapMaxDistance / length : 1;
      this.leapFrom = { x: this.position.x, y: this.position.y };
      this.leapTo = { x: this.position.x + dx * k, y: this.position.y + dy * k };
      this.leapHeight = min(1, length * k / 200);
      this.velocity = { x: 0, y: 0 };
      this.go("pounce");
    }

    startRoll() {
      this.spin = 0;
      this.velocity = { x: 0, y: 0 };
      this.go("roll");
    }

    startDizzy() {
      this.rollSpeed = 0;
      this.spin = 0;
      this.combo = 0;
      this.velocity = { x: 0, y: 0 };
      this.go("dizzy");
    }

    land(target) {
      this.squash.velocity += 5.5;
      this.ear.velocity += 9;
      this.combo = 0;
      const next = this.queued;
      this.queued = null;
      if (next === "dizzy") this.startDizzy();
      else if (next === "roll") this.startRoll();
      else if (distance(target, this.position) < T.landingSwatDistance) { this.paw = 0; this.swat(); }
      else this.go("move");
    }

    step(dt) {
      this.clip += dt;
      this.scale += (this.targetScale() - this.scale) * (1 - Math.exp(-dt * (this.menu || this.isTyping ? 16 : 9)));
      if (this.textLostTime != null && this.now - this.textLostTime >= T.textCursorLinger) {
        this.isOverText = false;
        this.textLostTime = null;
      }

      const target = this.standingTarget() || this.position;
      const delta = { x: target.x - this.position.x, y: target.y - this.position.y };
      const dist = Math.hypot(delta.x, delta.y);
      const quiet = this.now - this.lastMove;
      const mouse = this.pointer, at = this.position, s = this.scale;
      const covers = !!mouse && Math.abs(mouse.x - at.x) < 50 * s + 4 && mouse.y > at.y - 100 * s && mouse.y < at.y + 12 * s;
      const exact = this.menu || this.isOverText || this.isTyping;
      const away = dist > (exact ? T.menuFollowDistance : T.followStart) || (covers && !this.menu);
      const faceMouse = mouse ? mouse.x >= at.x : cos(this.yaw) >= 0;
      this.drift = max(0, this.drift - dt * T.driftDecay);

      this.decide(target, dist, quiet, away);
      const goalYaw = this.move(target, dist, covers, faceMouse, dt);
      this.turn(goalYaw, delta, dist, faceMouse, dt);
      this.animate(goalYaw, dt);
    }

    targetScale() {
      return this.baseScale * (this.menu ? T.menuScale : this.isTyping ? T.typingScale : 1);
    }

    decide(target, dist, quiet, away) {
      if (this.forcedSleep) return;
      const state = this.state, clip = this.clip;
      const calm = state === "sit" || state === "loaf" || state === "groom" || state === "yawn" || state === "tilt";
      if (calm && away) { this.go("notice"); return; }
      switch (state) {
        case "notice":
          if (clip > T.noticeTime) this.go(away ? "move" : "sit");
          break;
        case "sleep":
          // Typing next to a sleeping cat wakes it too, so that it can move out of the way.
          if (quiet < 0.1 || ((this.isOverText || this.isTyping) && away)) { this.shake = 1; this.go("stretch"); }
          break;
        case "stretch":
          if (clip > T.stretch) this.go("sit");
          break;
        case "groom": case "yawn": case "tilt":
          if (this.startStalkIfDrifting()) break;
          if (quiet > T.loafAfterStill) this.go("loaf");
          else if (clip > IDLE[state]) this.go("sit");
          break;
        case "sit":
          if (this.startStalkIfDrifting()) break;
          if (quiet > T.loafAfterStill) this.go("loaf");
          else if (!this.menu && this.now > this.idleNext && quiet > T.idleActionStillness) this.go(this.pickIdle());
          break;
        case "loaf":
          if (quiet > T.sleepAfterStill) this.go("sleep");
          break;
        case "stalk": case "crouch":
          if (clip > (state === "crouch" ? T.crouchTime : T.stalkTime)) {
            if (dist > T.besideDistance && !this.reduceMotion) this.startLeap(target);
            else if (dist > T.besideDistance) { this.combo = 0; this.go("move"); }
            else { this.paw = 0; this.combo = state === "stalk" ? 1 : 0; this.swat(); }
          }
          break;
        case "swatL": case "swatR":
          if (clip > T.swatTime) {
            if (this.combo > 0) { this.combo -= 1; this.swat(); }
            else this.go(away ? "move" : "sit");
          }
          break;
        case "purr":
          if (clip > T.purrTime) this.go(away ? "move" : "sit");
          break;
        case "dizzy":
          if (clip > T.dizzyTime) { this.shake = 1; this.go("sit"); }
          break;
        case "arrived":
          if (clip > T.sitAfterArriving) this.go("sit");
          else if (away) this.go("move");
          break;
      }
    }

    /* A sitting cat, idle actions included, hunts a pointer that drifts gently. */
    startStalkIfDrifting() {
      if (!(this.drift > T.stalkDriftDistance && this.now >= this.stalkReady && !this.menu && !this.isOverText && !this.isTyping && this.pointer)) return false;
      this.stalkReady = this.now + T.stalkCooldown;
      this.drift = 0;
      this.combo = 2;
      this.go("stalk");
      return true;
    }

    runBlend() { return ease((this.speed / this.scale - T.runSpeed * 0.75) / (T.runSpeed * 0.7)); }

    /* Accelerates toward the target and brakes on a curve. Returns true on arrival. */
    run(target, maxSpeed, dt) {
      const dx = target.x - this.position.x, dy = target.y - this.position.y, d = Math.hypot(dx, dy);
      const wanted = min(maxSpeed, Math.sqrt(2 * T.braking * d));
      const hx = d > 0 ? dx / d : 0, hy = d > 0 ? dy / d : 0;
      const gain = 1 - Math.exp(-dt * (wanted < this.speed ? 18 : 6.5));
      this.velocity = { x: this.velocity.x + (hx * wanted - this.velocity.x) * gain, y: this.velocity.y + (hy * wanted - this.velocity.y) * gain };
      if (d < 3 || this.speed * dt >= d) {
        this.position = { x: target.x, y: target.y };
        this.velocity = { x: 0, y: 0 };
        return true;
      }
      this.position = { x: this.position.x + this.velocity.x * dt, y: this.position.y + this.velocity.y * dt };
      return false;
    }

    /* Moves the feet. Returns the heading the motion asks for, if it asks for one. */
    move(target, dist, covers, faceMouse, dt) {
      let goalYaw = null;
      if (this.state === "move") {
        const limit = this.reduceMotion ? T.runSpeed * 0.75 * this.scale : T.maxSpeed;
        if (dist > 10) goalYaw = Math.atan2(target.y - this.position.y, target.x - this.position.x);
        if (this.run(target, limit, dt)) this.go("arrived");
        this.stride += this.speed * dt / ((58 + 92 * this.runBlend()) * this.scale);
      } else if (this.state !== "pounce") {
        this.velocity = { x: 0, y: 0 };
      }
      if (this.state === "pounce") {
        const u = min(1, this.clip / T.leapTime), from = this.leapFrom, to = this.leapTo;
        this.position = { x: from.x + (to.x - from.x) * u, y: from.y + (to.y - from.y) * u };
        goalYaw = Math.atan2(to.y - from.y, to.x - from.x);
        if (u >= 1) this.land(target);
      }
      if ((this.state === "dizzy" || this.state === "purr") && covers) {
        const k = 1 - Math.exp(-dt * 3);
        this.position = { x: this.position.x + (target.x - this.position.x) * k, y: this.position.y + (target.y - this.position.y) * k };
      }
      if (this.state === "roll") this.roll(faceMouse, dt);
      return goalYaw;
    }

    roll(faceMouse, dt) {
      const stopping = this.now - this.wheelTime > T.scrollEnd;
      if (stopping) this.rollSpeed *= Math.exp(-dt * 5);
      const next = clamp(this.position.x + this.rollSpeed * dt * (faceMouse ? 1 : -1), this.screen.minX + T.rollEdgeMargin, this.screen.maxX - T.rollEdgeMargin);
      const offset = this.standingOffset(), pointer = this.pointer;
      if (!pointer || Math.abs(next - pointer.x) >= offset || Math.abs(next - pointer.x) > Math.abs(this.position.x - pointer.x)) {
        this.position = { x: next, y: this.position.y };
      }
      this.spin += this.rollSpeed * dt / (25 * this.scale) * (Math.abs(this.rollSpeed) < 60 ? 1.6 : 1);
      if (stopping && Math.abs(this.rollSpeed) < T.rollStopSpeed) {
        const full = Math.round(this.spin / (2 * PI)) * 2 * PI;
        this.spin += (full - this.spin) * (1 - Math.exp(-dt * 11));
        if (Math.abs(full - this.spin) < 0.08) {
          this.spin = 0;
          this.rollSpeed = 0;
          this.shake = 0.8;
          this.go("sit");
        }
      }
    }

    turn(goalYaw, delta, dist, faceMouse, dt) {
      if (this.state === "dizzy" && this.clip < 0.9 && !this.reduceMotion) {
        this.yawVelocity = 17 * (1 - this.clip / 0.9) + 1;
        this.yaw += this.yawVelocity * dt;
        return;
      }
      let goal = goalYaw;
      if (goal == null) {
        const rest = this.state === "sleep" || this.state === "loaf" ? 0.6 : 1.05;
        switch (this.state) {
          case "stalk": case "crouch": {
            const far = dist > T.besideDistance;
            goal = Math.atan2(far ? delta.y : 0.5, far ? delta.x : faceMouse ? 1 : -1);
            break;
          }
          case "notice": goal = this.yaw; break;
          case "roll": case "swatL": case "swatR": goal = faceMouse ? 0.4 : PI - 0.4; break;
          default: goal = this.forcedSleep ? this.yaw : faceMouse ? rest : PI - rest;
        }
      }
      const stiffness = this.state === "move" || this.state === "pounce" ? 130 : 60;
      this.yawVelocity += (wrapAngle(goal - this.yaw) * stiffness - this.yawVelocity * Math.sqrt(stiffness) * 1.75) * dt;
      this.yaw += this.yawVelocity * dt;
    }

    animate(goalYaw, dt) {
      const speed = this.speed, state = this.state, now = this.now, clip = this.clip;
      let runBlend = 0, goal;
      if (state === "move") {
        runBlend = this.runBlend();
        const gait = mix(pose("walk", this.stride * 0.72), pose("run", this.stride * 0.44), runBlend);
        goal = mix(pose("idle", now), gait, min(1, speed / 70));
      } else if (state === "notice") { goal = pose("sit", now); goal.pupil = 1; goal.eye = 1; }
      else if (state === "pounce") { goal = pose("pounce", clip / T.leapTime); goal.lift = 0; }
      else if (state === "arrived") goal = pose("idle", now);
      else if (state === "crouch") goal = pose("stalk", clip);
      else if (state === "sit" || state === "loaf" || state === "sleep") goal = pose(state, now);
      else goal = pose(state, clip);
      goal.spin = 0;

      // Eyes and head follow the dot.
      let turn = 0, tilt = 0;
      const tracking = TRACKING[state] || 0;
      if (this.pointer && tracking > 0 && !this.forcedSleep) {
        const hx = this.pointer.x - this.position.x, hy = this.pointer.y - this.position.y + 60 * this.scale;
        turn = clamp(wrapAngle(Math.atan2(hy * 0.7 + 8, hx) - this.yaw), -0.95, 0.95) * tracking;
        tilt = clamp(-hy / 260, -0.3, 0.4) * tracking;
      }
      if (state === "move") {
        turn = goalYaw == null ? 0 : clamp(wrapAngle(goalYaw - this.yaw) * 0.8, -0.6, 0.6);
        tilt = 0;
      }
      // The head stays turned slightly toward the viewer, even when running away.
      if (state !== "sleep" && state !== "roll" && !(state === "dizzy" && clip < 0.9)) {
        const heading = this.yaw + turn;
        turn += clamp(wrapAngle(Math.atan2(max(sin(heading), 0.55), cos(heading)) - heading), -1.05, 1.05);
      }
      const lookGain = 1 - Math.exp(-dt * (state === "notice" ? 26 : 12));
      this.look[0] += (turn - this.look[0]) * lookGain;
      this.look[1] += (tilt - this.look[1]) * lookGain;

      this.current = mix(this.current, goal, 1 - Math.exp(-dt * RATE[state]));
      const p = mix(this.current, this.current, 0);

      // Secondary motion on top.
      const acceleration = clamp((speed - this.lastSpeed) / dt / 2600, -1, 1);
      this.lastSpeed = speed;
      this.lean += (acceleration - this.lean) * (1 - Math.exp(-dt * 12));
      stepSpring(this.tail, clamp(-this.yawVelocity * 0.13, -1.1, 1.1), 90, 9, dt);
      stepSpring(this.ear, runBlend * 0.15, 260, 13, dt);
      stepSpring(this.squash, 0, 420, 24, dt);
      this.shake = max(0, this.shake - dt * 1.7);
      p.look[0] += this.look[0];
      p.look[1] += this.look[1];
      p.tail[2] += this.tail.value;
      p.tail[3] += this.tail.value * 0.13;
      p.ear += max(-0.3, this.ear.value);
      if (state === "move" || state === "arrived") {
        const braking = max(0, -this.lean), accelerating = max(0, this.lean);
        p.hip[2] -= braking * 6; p.hip[0] -= braking * 4; p.fl[0] += braking * 11; p.fr[0] += braking * 11;
        p.head[0] -= braking * 6; p.head[2] += braking * 3; p.tail[0] += braking * 0.7;
        p.chest[2] -= accelerating * 4; p.head[0] += accelerating * 5; p.head[2] -= accelerating * 4; p.ear += accelerating * 0.25;
      }
      if (this.shake > 0) {
        const wobble = sin(now * 34) * this.shake;
        p.look[0] += wobble * 0.42; p.look[2] += wobble * 0.18; p.ear += Math.abs(wobble) * 0.6;
      }
      const z = 1 - clamp(this.squash.value, -0.12, 0.3);
      p.hip[2] *= z; p.chest[2] *= z; p.head[2] *= z; p.hipR *= 1 + (1 - z) * 0.35;
      p.lift *= runBlend !== 0 ? runBlend : state === "move" ? 0 : 1;
      if (state === "pounce") {
        const u = min(1, clip / T.leapTime);
        p.lift = 4 * u * (1 - u) * (16 + 38 * this.leapHeight);
      }
      if (state === "loaf" && now % 5 > 4.4) p.eye = 0.05;
      p.spin = state === "roll" ? this.spin : 0;
      this.output = p;
    }
  }

  root.CatBrain = CatBrain;
  root.CatTuning = T;
})(globalThis);
