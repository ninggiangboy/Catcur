"use strict";

/* Puts a live cat in an element, and animates still cards of it. */
(function (root) {
  const { draw, laser, fit, pose, look } = root.CatArt;
  const T = root.CatTuning;
  const reducedMotion = root.matchMedia("(prefers-reduced-motion: reduce)");
  const seconds = () => performance.now() / 1000;

  const LABELS = {
    sit: "Sitting", arrived: "Standing", notice: "Looking", walk: "Walking", run: "Running", loaf: "Loafing",
    sleep: "Sleeping", stretch: "Stretching", groom: "Grooming", yawn: "Yawning", tilt: "Tilting its head",
    swatL: "Swatting", swatR: "Swatting", crouch: "Crouching", stalk: "Stalking", pounce: "Pouncing",
    roll: "Rolling", purr: "Purring", dizzy: "Dizzy",
  };

  /**
   * options: element (the screen), catCanvas, laserCanvas, start ([x, y] as fractions),
   * wheel (roll on scroll), onState(label).
   */
  function createStage(options) {
    const { element, catCanvas, laserCanvas } = options;
    const brain = new root.CatBrain();
    const view = { look: look("catcur"), showCat: true, laserDot: true, hideCursor: false };
    let width = 0, height = 0, placed = false, visible = true, frame = 0;
    let dot = null, trail = [], clickAt = -9, shown = "";

    const local = (e) => {
      const r = element.getBoundingClientRect();
      return { x: e.clientX - r.left, y: e.clientY - r.top };
    };

    function measure() {
      width = element.clientWidth;
      height = element.clientHeight;
      brain.screen = { minX: 0, minY: 0, maxX: width, maxY: height };
    }

    /* Puts the laser dot somewhere and tells the cat, as a move of the pointer. */
    function point(p) {
      dot = p;
      brain.pointerMoved(p, seconds());
    }

    function place() {
      const [fx, fy] = options.start || [0.5, 0.6];
      const at = { x: width * fx, y: height * fy };
      brain.teleport(at);
      point({ x: at.x + brain.standingOffset(), y: at.y - 30 * brain.scale });
      placed = true;
    }

    function onMove(e) {
      brain.setOverText(!!e.target.closest("textarea, [data-text]"), seconds());
      point(local(e));
    }

    function onDown(e) {
      onMove(e);
      if (e.button !== 0) return;
      clickAt = seconds();
      brain.leftClick(clickAt);
    }

    function onWheel(e) {
      if (e.ctrlKey || e.target.closest("textarea")) return;
      e.preventDefault();
      brain.scroll(e.deltaY * (e.deltaMode === 1 ? 16 : 1), seconds());
    }

    function tick() {
      frame = 0;
      if (!visible) return;
      const now = seconds();
      if (element.clientWidth !== width || element.clientHeight !== height) measure();
      if (width && height) {
        if (!placed) place();
        brain.reduceMotion = reducedMotion.matches;
        brain.update(now);
        render(now);
      }
      frame = requestAnimationFrame(tick);
    }

    function render(now) {
      const g = fit(catCanvas, width, height);
      if (view.showCat) {
        draw(g, brain.output, { x: brain.position.x, y: brain.position.y, s: brain.scale, yaw: brain.yaw, t: now, look: view.look });
      }
      const over = fit(laserCanvas, width, height);
      if (view.showCat && view.laserDot && dot) {
        const last = trail[trail.length - 1];
        if (!last || last.x !== dot.x || last.y !== dot.y) trail.push({ x: dot.x, y: dot.y, time: now });
        trail = trail.filter((s) => now - s.time < T.trailTime);
        laser(over, dot.x, dot.y, view.hideCursor ? T.hiddenCursorLaserScale : 1, reducedMotion.matches ? [] : trailPoints(), now - clickAt);
      }
      let name = brain.state;
      if (name === "move") name = brain.runBlend() > 0.5 ? "run" : "walk";
      if (name !== shown) {
        shown = name;
        if (options.onState) options.onState(LABELS[name]);
      }
    }

    /* The streak, cut where it leaves the app's 128 pt laser panel. */
    function trailPoints() {
      const points = [];
      for (let i = trail.length - 1; i >= 0; i--) {
        if (Math.hypot(trail[i].x - dot.x, trail[i].y - dot.y) > T.trailMaxReach) break;
        points.unshift([trail[i].x, trail[i].y]);
      }
      return points;
    }

    /* Shows one move without the gesture that causes it. */
    function play(name) {
      if (!placed || brain.forcedSleep || brain.menu || ["dizzy", "roll", "pounce"].includes(brain.state)) return;
      const t = seconds();
      brain.update(t);
      brain.isTyping = false;
      brain.isOverText = false;
      brain.textLostTime = null;
      brain.lastMove = t;

      const beside = () => {
        let side = brain.side;
        const x = () => brain.position.x - side * brain.standingOffset();
        if (x() < 12 || x() > width - 12) side = -side;
        return { x: x(), y: brain.position.y - 30 * brain.scale };
      };
      const away = (distance) => {
        const right = brain.position.x < width / 2;
        const x = brain.position.x + (right ? 1 : -1) * distance;
        return { x: Math.max(40, Math.min(width - 40, x)), y: height * (0.4 + Math.random() * 0.3) };
      };
      const jump = (p) => { point(p); brain.drift = 0; };

      if (name === "walk") jump(away(180));
      else if (name === "run") jump(away(width * 0.55));
      else if (name === "pounce") { jump(away(Math.max(240, width * 0.4))); clickAt = t; brain.leftClick(t); }
      else if (name === "swat") { jump(beside()); clickAt = t; brain.leftClick(t); }
      else if (name === "stalk") { jump(beside()); brain.combo = 2; brain.go("stalk"); }
      else if (name === "roll") { brain.scroll(240, t); brain.wheelTime = t + 0.6; }
      else if (name === "dizzy") brain.startDizzy();
      else if (name === "loaf" || name === "sleep") {
        jump(beside());
        brain.lastMove = t - (name === "sleep" ? T.sleepAfterStill : T.loafAfterStill) - 1;
        brain.go(name);
      } else { jump(beside()); brain.go(name); }
    }

    element.addEventListener("pointermove", onMove);
    element.addEventListener("pointerdown", onDown);
    if (options.wheel) element.addEventListener("wheel", onWheel, { passive: false });
    new IntersectionObserver((entries) => {
      visible = entries[entries.length - 1].isIntersecting;
      if (visible && !frame) frame = requestAnimationFrame(tick);
    }).observe(element);
    frame = requestAnimationFrame(tick);

    return { brain, view, play, point, now: seconds };
  }

  /* What one card shows at time t. */
  function cardPose(name, t) {
    if (name === "pounce") {
      const v = reducedMotion.matches ? 1.1 : t % 2;
      if (v < 0.85) return pose("stalk", v);
      if (v >= 1.25) return pose("sit", t);
      const u = (v - 0.85) / 0.4, p = pose("pounce", u);
      p.lift = 150 * u * (1 - u);
      return p;
    }
    const length = { swatL: 1.6, stretch: 2, stalk: 1.6, groom: 3.4, yawn: 2.6, tilt: 2.6 }[name];
    return pose(name, length ? t % length : t);
  }

  /**
   * Draws every canvas[data-pose] under `container`, sized by data-w, -h, -s, -x, -y and -yaw.
   * Cards animate while on screen, unless data-still or motion is reduced. Returns a redraw function.
   */
  function createBoard(container, currentLook) {
    const cards = Array.from(container.querySelectorAll("canvas[data-pose]"));
    const onScreen = new Set();
    let last = 0, frame = 0;

    function paint(canvas, t) {
      const d = canvas.dataset, w = Number(d.w), h = Number(d.h);
      draw(fit(canvas, w, h), cardPose(d.pose, t), {
        x: Number(d.x || w / 2), y: Number(d.y || h * 0.8), s: Number(d.s || 1), yaw: Number(d.yaw || 0.9), t,
        look: currentLook(d),
      });
    }
    const still = (canvas) => reducedMotion.matches || "still" in canvas.dataset;
    const restingTime = (canvas) => Number(canvas.dataset.at || 0.5);

    function tick(ms) {
      frame = 0;
      const moving = [...onScreen].filter((c) => !still(c));
      if (!moving.length) return;
      if (ms - last >= 30) {
        last = ms;
        for (const c of moving) paint(c, ms / 1000);
      }
      frame = requestAnimationFrame(tick);
    }
    function redraw() {
      for (const c of onScreen) paint(c, still(c) ? restingTime(c) : seconds());
      if (!frame) frame = requestAnimationFrame(tick);
    }

    const observer = new IntersectionObserver((entries) => {
      for (const e of entries) {
        if (e.isIntersecting) onScreen.add(e.target); else onScreen.delete(e.target);
      }
      redraw();
    });
    for (const c of cards) observer.observe(c);
    reducedMotion.addEventListener("change", redraw);
    return redraw;
  }

  root.CatStage = { create: createStage, board: createBoard };
})(globalThis);
