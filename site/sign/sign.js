// SPDX-License-Identifier: AGPL-3.0-only
import { KEYS, code, letter, make, message, pack, packStrokes, path, simplify, site, unpack } from "./letter.js";

const $ = (id) => document.getElementById(id);
const [WIDTH, HEIGHT] = [255, 90];

let values;
try {
  const list = unpack(location.hash.slice(1));
  if (!Array.isArray(list) || list.length !== KEYS.length || list.some((item) => typeof item !== "string")) throw new Error("odd");
  values = Object.fromEntries(KEYS.map((key, at) => [key, list[at]]));
} catch {
  $("bad").hidden = false;
}
addEventListener("hashchange", () => location.reload());

if (values) {
  const text = letter(values);
  $("main").hidden = false;
  $("from").textContent = `From ${values.firm}. It takes about three minutes.`;
  $("who").textContent = values.client;
  let open;
  for (const part of text.split("\n\n")) {
    const lines = part.split("\n");
    if (lines[0].startsWith("# ")) $("letter").append(make("h2", lines.shift().slice(2)));
    if (lines.length) $("letter").append(open = make("p", lines.join("\n")));
  }
  open.after(make("p", `Signed by ${values.firm}, ${values.date}`, "theirs"));

  const pad = $("pad"), strokes = [];
  let stroke, typed = false, answer;
  const show = () => $("ink").setAttribute("d", path(strokes.filter((s) => s.length)));
  const point = (event) => {
    const box = pad.getBoundingClientRect();
    const keep = (value, most) => Math.max(0, Math.min(most, Math.round(value)));
    return [keep((event.clientX - box.left) / box.width * WIDTH, WIDTH), keep((event.clientY - box.top) / box.height * HEIGHT, HEIGHT)];
  };
  pad.addEventListener("pointerdown", (event) => {
    event.preventDefault();
    pad.setPointerCapture(event.pointerId);
    strokes.push(stroke = [point(event)]);
    $("problem").textContent = "";
    show();
  });
  pad.addEventListener("pointermove", (event) => {
    if (!stroke) return;
    for (const one of event.getCoalescedEvents?.().length ? event.getCoalescedEvents() : [event]) {
      const next = point(one), last = stroke.at(-1);
      if (next[0] !== last[0] || next[1] !== last[1]) stroke.push(next);
    }
    show();
  });
  for (const end of ["pointerup", "pointercancel"]) pad.addEventListener(end, () => { stroke = undefined; });
  $("clear").onclick = () => { strokes.length = 0; show(); };

  const typing = (on) => {
    typed = on;
    $("draw").hidden = on;
    $("typing").hidden = !on;
    $("problem").textContent = "";
    (on ? $("name") : $("type")).focus();
  };
  $("type").onclick = () => typing(true);
  $("back").onclick = () => typing(false);

  $("send").onclick = async () => {
    const name = $("name").value.trim();
    const drawn = strokes.reduce((sum, s) => sum + s.length, 0) > 5;
    if (typed ? !name : !drawn) {
      $("problem").textContent = typed ? "Please type your full name first." : "Please sign in the field first.";
      if (typed) $("name").focus();
      return;
    }
    const now = new Date();
    const mark = typed ? name : packStrokes(strokes.map((s) => simplify(s)));
    const link = `${site}signed/#${pack([values.client, Math.floor(now / 1000), await code(text), typed ? 1 : 0, mark])}`;
    answer = `I have read and signed the engagement letter.\n${link}`;
    const to = message(values.phone, answer);
    $("again").href = to;

    const mine = make("div", null, "mine");
    if (typed) {
      mine.append(make("p", name, "typed"));
    } else {
      const copy = pad.cloneNode(true);
      copy.removeAttribute("id");
      copy.setAttribute("aria-label", "Your signature");
      copy.querySelector("path").removeAttribute("id");
      mine.append(copy);
    }
    mine.append(make("p", `Signed by ${values.client}, ${now.toLocaleString("en-US", { dateStyle: "long", timeStyle: "short" })}`, "theirs"));
    $("letter").append(mine);
    $("signing").hidden = true;
    $("done").hidden = false;
    $("done-title").focus();
    location.href = to;
  };
  $("save").onclick = () => print();
  $("copy").onclick = async () => {
    try {
      await navigator.clipboard.writeText(answer);
      $("copied").textContent = `Copied. Paste it into a message to ${values.firm}.`;
    } catch {
      $("copied").textContent = "Your browser did not allow it. Use Open Messages Again.";
    }
  };
}
