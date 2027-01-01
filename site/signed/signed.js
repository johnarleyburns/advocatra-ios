// SPDX-License-Identifier: AGPL-3.0-only
import { make, path, unpack, unpackStrokes } from "../sign/letter.js";

const $ = (id) => document.getElementById(id);
try {
  const [client, seconds, code, typed, mark] = unpack(location.hash.slice(1));
  $("title").textContent = `${client} signed`;
  $("when").textContent = new Date(seconds * 1000).toLocaleString("en-US", { dateStyle: "long", timeStyle: "short" });
  if (typed) {
    $("mark").append(make("p", mark, "typed"));
  } else {
    const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg"), ink = document.createElementNS(svg.namespaceURI, "path");
    svg.setAttribute("viewBox", "0 0 255 90");
    svg.setAttribute("role", "img");
    svg.setAttribute("aria-label", `Signature of ${client}`);
    ink.setAttribute("d", path(unpackStrokes(mark).filter((stroke) => stroke.length)));
    svg.append(ink);
    $("mark").append(svg);
  }
  $("match").textContent = `Code of the letter: ${code}. It shows that this is the letter you sent, word for word.`;
  $("main").hidden = false;
} catch {
  $("bad").hidden = false;
}
