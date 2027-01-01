// SPDX-License-Identifier: AGPL-3.0-only
import { KEYS, message, pack, site } from "../letter.js";

const $ = (id) => document.getElementById(id);
const SAMPLE = {
  client: "Ada Example", client_address: "2 Oak Ave\nDallas, TX 75201", firm: "Pat Preparer, EA", firm_address: "1 Main St\nAustin, TX 78701",
  services: "Prepare your Form 1040 with Schedule C.", years: "2026", fee: "$500, due when I finish.",
};

function link() {
  const phone = $("number").value.replace(/[^+\d]/g, "");
  const date = new Date().toLocaleDateString("en-US", { dateStyle: "long" });
  const all = { ...SAMPLE, phone, date };
  return `${site}sign/#${pack(KEYS.map((key) => all[key]))}`;
}
const text = () => `Hello Ada, here is your engagement letter. Please read and sign it:\n${link()}`;
const ready = () => {
  const ok = $("number").value.replace(/\D/g, "").length >= 10;
  $("problem").textContent = ok ? "" : "Please enter your mobile number with the area code.";
  if (!ok) $("number").focus();
  return ok;
};
const update = () => {
  $("see").href = link();
  $("length").textContent = `The whole link has ${link().length} characters.`;
};
$("number").addEventListener("input", update);
update();
$("see").onclick = (event) => { if (!ready()) event.preventDefault(); };
$("text").onclick = () => { if (ready()) location.href = message("", text()); };
$("copy").onclick = async () => {
  if (!ready()) return;
  try {
    await navigator.clipboard.writeText(link());
    $("length").textContent = "Copied.";
  } catch {
    $("length").textContent = "Your browser did not allow it.";
  }
};
