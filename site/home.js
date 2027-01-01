"use strict";

CatStage.create({
  element: document.querySelector("#desk"),
  catCanvas: document.querySelector("#cat"),
  laserCanvas: document.querySelector("#laser"),
  start: [0.46, 0.64],
});
CatStage.board(document.querySelector("#cats"), (data) => CatArt.look(data.cat));

document.querySelector("#copy").addEventListener("click", async (event) => {
  const button = event.currentTarget;
  try {
    await navigator.clipboard.writeText(document.querySelector("#command").textContent);
    button.textContent = "Copied";
  } catch {
    button.textContent = "Copy it by hand";
  }
  setTimeout(() => { button.textContent = "Copy"; }, 2000);
});
