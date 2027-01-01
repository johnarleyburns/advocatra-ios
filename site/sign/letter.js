// SPDX-License-Identifier: AGPL-3.0-only
// A test (owner, 2027-01-01): how signing by a link looks to a client. Everything about the client is invented.
// The link carries only what is different in this letter. It stands behind the "#", which a browser does not send to the website.

// A copy of EngagementLetter.starterTemplate. A letter that was sent has to look the same for ever, so a change gets a new number.
export const TEMPLATE = "{{firm}}\n{{firm_address}}\n{{phone}}\n\n{{date}}\n\n{{client}}\n{{client_address}}\n\nThank you for choosing me for your tax matters. This letter says what I will do, what I need from you and what it costs. {{credential}}\n\n# What I will do\n{{services}}\n\nTax years: {{years}}\n\n{{scope}}\n\n{{state_taxes}}\n\nAnything not listed here is not part of this engagement. If you need more, we will agree on it in writing first.\n\n# What I need from you\nPlease give me complete and accurate information, keep the records behind it, and send me every letter you receive from the IRS or a state as soon as it arrives. I rely on what you tell me and do not audit it. You remain responsible for your tax returns. If I find an error or something left out, I will tell you and explain what can follow from it.\n\n# Fee\n{{fee}}\n\n# Confidentiality\nI keep your information confidential and share it only with your permission or when the law requires or allows it. Federal law limits how I may use and disclose the information for your return (26 U.S.C. 7216). {{privilege}}\n\n# Your records\nI return your own records when you ask for them. Please keep copies of what you send me and of every return.\n\n# Ending this engagement\nEither of us may end this engagement in writing at any time. The fee for work already done is still due.\n\n# The law that applies\nFederal rules apply to my practice before the IRS. For everything else the law of {{practice_state}} governs this letter. If we disagree, we first try to settle it between us. A case that still has to go to court belongs in the courts there.\n\n# Agreement\nWe may sign on paper or on a screen, and a signed copy counts like the original. If this letter is right, please sign and date it below.";

const FIXED = {
  credential: "I am an enrolled agent, enrolled to practice before the Internal Revenue Service. I am not an attorney, and this is not legal service.",
  scope: "I prepare the return from the information you give me. Read it before you sign: nothing is filed until you have approved it. An extension gives more time to file and not more time to pay. Answering questions from the IRS or a state about the return later is new work.",
  privilege: "Tax advice may be protected from disclosure in noncriminal tax matters before the IRS and in noncriminal tax cases in federal court with the United States (26 U.S.C. 7525). This protection is narrow. Do not count on it for what you give me to prepare a return, for state taxes, or in any criminal matter. If you worry about a criminal case, speak with an attorney before you tell me more.",
  state_taxes: "Texas taxes, such as franchise tax and sales tax, are part of this work only if they are listed above. Before I can speak with the Texas Comptroller for you, you have to authorize me there as well.",
  practice_state: "Texas",
};

export const KEYS = ["client", "client_address", "firm", "firm_address", "phone", "services", "years", "fee", "date"];

export function letter(values) {
  const all = { ...FIXED, ...values };
  return TEMPLATE.replace(/\{\{(\w+)\}\}/g, (whole, key) => all[key] ?? whole);
}

export const toText = (bytes) => btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
export const toBytes = (text) => Uint8Array.from(atob(text.replaceAll("-", "+").replaceAll("_", "/")), (c) => c.charCodeAt(0));

export const pack = (list) => toText(new TextEncoder().encode(JSON.stringify(list)));
export const unpack = (text) => JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(toBytes(text)));

// Short, and enough to tell whether it is this very letter.
export async function code(text) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return toText(new Uint8Array(digest).slice(0, 9));
}

export const site = new URL("../", import.meta.url).href;

// Opens Messages with the words in it. Nothing goes out before somebody taps Send there.
export const message = (number, text) => `sms:${number.replace(/[^+\d]/g, "")}?&body=${encodeURIComponent(text)}`;

// A signature is a list of strokes on a field of 255 by 90, each a count and then its points.
export function packStrokes(strokes) {
  const bytes = [];
  for (const stroke of strokes) {
    for (let start = 0; start < stroke.length; start += 250) {
      const part = stroke.slice(start, start + 251);
      bytes.push(part.length, ...part.flat());
    }
  }
  return toText(bytes);
}

export function unpackStrokes(text) {
  const bytes = toBytes(text), strokes = [];
  for (let at = 0; at < bytes.length;) {
    const count = bytes[at++], stroke = [];
    for (let n = 0; n < count && at + 1 < bytes.length; n++, at += 2) stroke.push([bytes[at], bytes[at + 1]]);
    strokes.push(stroke);
  }
  return strokes;
}

// Drops the points that a straight line already goes through, near enough.
export function simplify(points, slack = 0.7) {
  if (points.length < 3) return points;
  const [a, b] = [points[0], points.at(-1)];
  const [dx, dy] = [b[0] - a[0], b[1] - a[1]], length = Math.hypot(dx, dy);
  let far = 0, index = 0;
  for (let i = 1; i < points.length - 1; i++) {
    const [x, y] = [points[i][0] - a[0], points[i][1] - a[1]];
    const away = length ? Math.abs(x * dy - y * dx) / length : Math.hypot(x, y);
    if (away > far) [far, index] = [away, i];
  }
  if (far <= slack) return [a, b];
  return [...simplify(points.slice(0, index + 1), slack).slice(0, -1), ...simplify(points.slice(index), slack)];
}

export function path(strokes) {
  return strokes.map((s) => {
    if (s.length === 1) return `M${s[0]}l0.1 0`;
    let d = `M${s[0]}`;
    for (let i = 1; i < s.length - 1; i++) d += `Q${s[i]} ${(s[i][0] + s[i + 1][0]) / 2},${(s[i][1] + s[i + 1][1]) / 2}`;
    return d + `L${s.at(-1)}`;
  }).join("");
}

export const make = (tag, text, name) => {
  const element = document.createElement(tag);
  if (text != null) element.textContent = text;
  if (name) element.className = name;
  return element;
};
