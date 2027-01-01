"use strict";

(function () {
  const { cats, look } = CatArt;
  const $ = (selector) => document.querySelector(selector);
  const desk = $("#desk");

  const SIZES = [["Small", 0.64], ["Medium", 0.96], ["Large", 1.28]];
  // The choices in the app's menu, with its defaults and rules.
  const prefs = { showCat: true, asleep: false, cat: "catcur", coats: {}, size: 0.96, laserDot: true, hideCursor: false, shrinkOnMenu: true };
  const currentLook = () => look(prefs.cat, prefs.coats[prefs.cat]);

  const stage = CatStage.create({
    element: desk, catCanvas: $("#cat"), laserCanvas: $("#laser"), wheel: true,
    start: window.innerWidth < 900 ? [0.5, 0.94] : [0.56, 0.74],
    onState: (label) => { $("#state").textContent = label; },
  });

  function element(tag, properties, children) {
    const node = Object.assign(document.createElement(tag), properties);
    if (children) node.append(...children);
    return node;
  }

  function catCanvas(data, width, height, label) {
    const canvas = element("canvas", {});
    Object.assign(canvas.dataset, data, { w: width, h: height });
    canvas.style.aspectRatio = width + " / " + height;
    if (label) { canvas.setAttribute("role", "img"); canvas.setAttribute("aria-label", label); }
    else canvas.setAttribute("aria-hidden", "true");
    return canvas;
  }

  // ---------- Settings ----------

  function change(edit) {
    edit(prefs);
    sync();
  }
  const setCat = (id) => change((p) => { p.cat = id; });
  const setCoat = (id) => change((p) => { p.coats[p.cat] = id; });
  const setSize = (size) => change((p) => { p.size = size; });
  // Hiding the system cursor turns the dot on; turning the dot off brings the cursor back.
  const toggleLaser = () => change((p) => { p.laserDot = !p.laserDot; if (!p.laserDot) p.hideCursor = false; });
  const toggleCursor = () => change((p) => { p.hideCursor = !p.hideCursor; if (p.hideCursor) p.laserDot = true; });
  const toggleSleep = () => change((p) => { p.asleep = !p.asleep; });

  let redrawPicker = () => {}, redrawMoves = () => {}, redrawDirections = () => {};
  let drawn = "";

  function sync() {
    const current = currentLook();
    Object.assign(stage.view, { look: current, showCat: prefs.showCat, laserDot: prefs.laserDot, hideCursor: prefs.hideCursor });
    stage.brain.baseScale = prefs.size;
    stage.brain.setForcedSleep(prefs.asleep, stage.now());
    desk.classList.toggle("no-cursor", prefs.hideCursor && prefs.showCat);

    for (const button of $("#cats").children) button.setAttribute("aria-pressed", button.dataset.id === prefs.cat);
    $("#coat-name").textContent = current.coat.name;
    $("#coats").replaceChildren(...current.cat.coats.map((coat) => {
      const button = element("button", { type: "button", className: "swatch", title: coat.name, onclick: () => setCoat(coat.id) });
      button.setAttribute("aria-label", coat.name);
      button.setAttribute("aria-pressed", coat.id === current.coat.id);
      button.style.setProperty("--fur", coat.fur);
      button.style.setProperty("--tip", coat.mask || coat.tip);
      return button;
    }));
    for (const button of $("#sizes").children) button.setAttribute("aria-pressed", Number(button.dataset.size) === prefs.size);

    $("#toggle-laser").setAttribute("aria-pressed", prefs.laserDot);
    $("#toggle-cursor").setAttribute("aria-pressed", prefs.hideCursor);
    $("#toggle-sleep").setAttribute("aria-pressed", prefs.asleep);
    $("#eyes-open").toggleAttribute("hidden", prefs.asleep || !prefs.showCat);
    $("#eyes-closed").toggleAttribute("hidden", !prefs.asleep || !prefs.showCat);
    $("#status svg").style.opacity = prefs.showCat ? 1 : 0.45;

    const key = current.cat.id + current.coat.id;
    if (key !== drawn) {
      drawn = key;
      redrawPicker();
      redrawMoves();
      redrawDirections();
    }
    if (!$("#app-menu").hidden) buildAppMenu();
  }

  for (const cat of cats) {
    const button = element("button", { type: "button", onclick: () => setCat(cat.id) }, [
      catCanvas({ pose: "sit", still: "", s: 0.62, yaw: 1.05, x: 34, y: 58, cat: cat.id }, 60, 66),
      element("span", { textContent: cat.name }),
    ]);
    button.dataset.id = cat.id;
    $("#cats").append(button);
  }
  for (const [name, size] of SIZES) {
    const button = element("button", { type: "button", textContent: name, onclick: () => setSize(size) });
    button.dataset.size = size;
    $("#sizes").append(button);
  }
  $("#toggle-laser").onclick = toggleLaser;
  $("#toggle-cursor").onclick = toggleCursor;
  $("#toggle-sleep").onclick = toggleSleep;

  for (const [label, move] of [["Run", "run"], ["Pounce", "pounce"], ["Swat", "swat"], ["Stalk", "stalk"], ["Roll", "roll"], ["Purr", "purr"], ["Dizzy", "dizzy"], ["Groom", "groom"]]) {
    $("#actions").append(element("button", { type: "button", className: "pill", textContent: label, onclick: () => stage.play(move) }));
  }

  // ---------- Menus ----------

  const appMenu = $("#app-menu"), contextMenu = $("#context-menu");
  let openSubmenu = null;

  /* Tells the cat where the open menu is, so it can shrink and stand beside it. */
  function reportMenu() {
    const open = [appMenu, contextMenu].find((m) => !m.hidden);
    let rect = null;
    if (open && prefs.shrinkOnMenu) {
      const parts = [open, ...open.querySelectorAll(".submenu")].map((m) => m.getBoundingClientRect());
      const base = desk.getBoundingClientRect();
      const left = Math.min(...parts.map((r) => r.left)), top = Math.min(...parts.map((r) => r.top));
      rect = {
        x: left - base.left, y: top - base.top,
        width: Math.max(...parts.map((r) => r.right)) - left, height: Math.max(...parts.map((r) => r.bottom)) - top,
      };
    }
    stage.brain.setMenu(rect, stage.now());
  }

  function closeMenus() {
    if (appMenu.hidden && contextMenu.hidden) return;
    appMenu.hidden = contextMenu.hidden = true;
    openSubmenu = null;
    $("#status").setAttribute("aria-expanded", "false");
    reportMenu();
  }

  function item(label, options) {
    const o = options || {};
    const button = element("button", { type: "button", className: "item" }, [
      element("span", { className: "check", textContent: o.checked ? "✓" : "" }),
      element("span", { className: "label", textContent: label }),
      element("span", { className: "hint", textContent: o.submenu ? "›" : o.hint || "" }),
    ]);
    if (o.checked !== undefined) button.setAttribute("aria-pressed", o.checked);
    const open = (id) => {
      if (openSubmenu === id) return;
      openSubmenu = id;
      buildAppMenu();
      reportMenu();
    };
    if (o.submenu) {
      button.setAttribute("aria-haspopup", "true");
      button.setAttribute("aria-expanded", openSubmenu === label);
      button.onpointerenter = () => open(label);
      button.onclick = () => open(label);
    } else {
      button.onclick = o.run;
      if (!o.child) button.onpointerenter = () => open(null);
    }
    const row = element("div", { className: "row-item" }, [button]);
    if (o.submenu && openSubmenu === label) {
      row.append(element("div", { className: "menu submenu" }, o.submenu.map(([text, checked, run]) => item(text, { checked, run, child: true }))));
    }
    return row;
  }

  function buildAppMenu() {
    const current = currentLook();
    const separator = () => element("hr", {});
    appMenu.replaceChildren(
      item("Show Cat", { checked: prefs.showCat, run: () => change((p) => { p.showCat = !p.showCat; }) }),
      item("Put Cat to Sleep", { checked: prefs.asleep, run: toggleSleep }),
      separator(),
      item("Cat", { submenu: cats.map((c) => [c.name, c.id === prefs.cat, () => setCat(c.id)]) }),
      item("Color", { submenu: current.cat.coats.map((c) => [c.name, c.id === current.coat.id, () => setCoat(c.id)]) }),
      item("Size", { submenu: SIZES.map(([name, size]) => [name, size === prefs.size, () => setSize(size)]) }),
      item("Laser Dot", { checked: prefs.laserDot, run: toggleLaser }),
      item("Hide System Cursor", { checked: prefs.hideCursor, run: toggleCursor, hint: "⌃⌥⌘C" }),
      item("Shrink When a Menu Opens", { checked: prefs.shrinkOnMenu, run: () => { change((p) => { p.shrinkOnMenu = !p.shrinkOnMenu; }); reportMenu(); } }),
    );
  }

  function openAppMenu() {
    closeMenus();
    buildAppMenu();
    appMenu.hidden = false;
    $("#status").setAttribute("aria-expanded", "true");
    const icon = $("#status").getBoundingClientRect(), base = desk.getBoundingClientRect();
    // The pointer is on the menu bar, just above the desk.
    stage.point({ x: icon.left + icon.width / 2 - base.left, y: 4 });
    reportMenu();
  }

  function openContextMenu(x, y) {
    closeMenus();
    contextMenu.replaceChildren(...["Cut", "Copy", "Paste", "Rename", "Share", "Move to Trash"].map((name) =>
      element("button", { type: "button", className: "item", onclick: closeMenus }, [
        element("span", { className: "check" }), element("span", { className: "label", textContent: name }),
      ])));
    contextMenu.hidden = false;
    contextMenu.style.left = Math.max(8, Math.min(x, desk.clientWidth - contextMenu.offsetWidth - 8)) + "px";
    contextMenu.style.top = Math.max(8, Math.min(y, desk.clientHeight - contextMenu.offsetHeight - 8)) + "px";
    reportMenu();
  }

  $("#status").onclick = () => { if (appMenu.hidden) openAppMenu(); else closeMenus(); };
  $("#open-menu").onclick = () => {
    const x = desk.clientWidth * 0.6, y = desk.clientHeight * 0.4;
    stage.point({ x, y });
    openContextMenu(x, y);
  };
  desk.addEventListener("contextmenu", (e) => {
    if (e.target.closest("textarea")) return;
    e.preventDefault();
    const base = desk.getBoundingClientRect();
    openContextMenu(e.clientX - base.left, e.clientY - base.top);
  });
  // Runs after the stage has given the cat its tap, then the menu closes.
  document.addEventListener("pointerdown", (e) => {
    if (e.button === 0 && !e.target.closest(".menu, #status, #open-menu")) closeMenus();
  });

  document.addEventListener("keydown", (e) => {
    if (e.code === "KeyC" && e.ctrlKey && e.altKey && e.metaKey) { e.preventDefault(); toggleCursor(); }
    else if (e.key === "Escape") { closeMenus(); if (prefs.hideCursor) toggleCursor(); }
  });
  // Only that something was typed matters, never what, as in the app.
  $("#note").addEventListener("input", () => stage.brain.typed(stage.now()));

  // ---------- Cards ----------

  const MOVES = [
    ["walk", "Walk", "The pointer moves away, or the cat would cover it", "Steps match the distance, so paws never slide", { s: 1.5, yaw: 0.7, y: 184 }],
    ["run", "Run", "The pointer is far and fast", "Speeds up, brakes and leans back", { s: 1.3, yaw: 0.35, y: 170, x: 122 }],
    ["pounce", "Pounce", "Click far from the cat", "Crouches for 0.32 s, flies for 0.4 s", { s: 1.2, yaw: 0.45, y: 186, x: 112 }],
    ["swatL", "Swat", "Click near the cat", "0.5 s, changing paws", { s: 1.5, yaw: 0.6, y: 184 }],
    ["stalk", "Stalk", "Drift the dot gently near it", "Wiggles its hips, then swats twice", { s: 1.2, yaw: 0.5, y: 172, x: 130 }],
    ["roll", "Roll", "Scroll", "As fast as you scroll", { s: 1.5, yaw: 0.5, y: 164 }],
    ["purr", "Purr", "Shake the pointer gently", "2.6 s of hearts", { s: 1.5, yaw: 1.2, y: 188 }],
    ["dizzy", "Dizzy", "Shake the pointer hard", "2.3 s, then shakes its head", { s: 1.5, yaw: 1.2, y: 188 }],
    ["groom", "Groom", "On its own, when idle", "3 s", { s: 1.5, yaw: 1.1, y: 184 }],
    ["yawn", "Yawn", "On its own, when idle", "1.7 s", { s: 1.5, yaw: 1.2, y: 184 }],
    ["loaf", "Loaf", "Pointer still for 14 s", "Legs tucked in, eyes half closed", { s: 1.55, yaw: 0.7, y: 172 }],
    ["sleep", "Sleep", "Pointer still for 32 s", "Stretches on waking", { s: 1.55, yaw: 0.6, y: 172 }],
  ];
  for (const [move, name, when, detail, data] of MOVES) {
    const card = element("button", { type: "button", className: "card" }, [
      catCanvas(Object.assign({ pose: move }, data), 236, 220),
      element("strong", { textContent: name }),
      element("span", { textContent: when }),
      element("small", { textContent: detail }),
    ]);
    card.onclick = () => {
      $(".screen").scrollIntoView({ behavior: "smooth", block: "nearest" });
      stage.play(move === "swatL" ? "swat" : move);
    };
    $("#move-cards").append(card);
  }

  ["Right", "Front right", "Front", "Front left", "Left", "Back left", "Back", "Back right"].forEach((label, i) => {
    $("#direction-cards").append(element("figure", {}, [
      catCanvas({ pose: "walk", still: "", at: 0.13, s: 1.05, y: 122, yaw: i * Math.PI / 4 + 0.001 }, 140, 150, "The cat facing " + label.toLowerCase()),
      element("figcaption", { textContent: label }),
    ]));
  });

  redrawPicker = CatStage.board($("#cats"), (data) => look(data.cat, prefs.coats[data.cat]));
  redrawMoves = CatStage.board($("#move-cards"), currentLook);
  redrawDirections = CatStage.board($("#direction-cards"), currentLook);

  const clock = () => { $("#clock").textContent = new Date().toLocaleString("en-US", { weekday: "short", hour: "numeric", minute: "2-digit" }); };
  clock();
  setInterval(clock, 15000);
  sync();
})();
