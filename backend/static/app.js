const $ = (selector) => document.querySelector(selector);
const main = $("#main"),
  modal = $("#modal");
let state = { games: [], owned: [] },
  slide = 0,
  filter = "all",
  search = "",
  renderId = 0;
const money = (amount) => "$" + Number(amount).toFixed(2);
const safe = (text) =>
  String(text ?? "").replace(
    /[&<>"']/g,
    (c) =>
      ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[
        c
      ],
  );
const display = (name) => (name === "alexgamer" ? "Lara" : name);
function avatar(name) {
  return name === "alexgamer"
    ? '<img class="avatar" src="/static/lara.svg" alt="">'
    : '<b class="avatar">' + safe(name[0].toUpperCase()) + "</b>";
}
const icons = {
  friends:
    "M15 21v-2a6 6 0 0 0-12 0v2M13 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0M17 4a4 4 0 0 1 0 7M17 14q5 1 5 7",
  store:
    "M3 10v10h18V10M3 10l2-7h14l2 7M3 10q2 5 6 0 3 5 6 0 4 5 6 0M9 20v-5h6v5",
  library: "M4 4v16M8 4v16M12 6v14M16 4l5 15",
  history: "M3 11a9 9 0 1 1 2 7M3 5v6h6M12 7v5l3 2",
  wallet: "M20 8V5H5a2 2 0 0 0 0 4h16v11H5a2 2 0 0 1-2-2V7M21 13h-5v3h5",
  plus: "M12 5v14M5 12h14",
  down: "m6 9 6 6 6-6",
  prev: "m15 5-7 7 7 7",
  next: "m9 5 7 7-7 7",
  arrow: "M4 12h16M14 6l6 6-6 6",
  search: "M17 10a7 7 0 1 1-14 0 7 7 0 0 1 14 0M15 15l6 6",
  star: "m12 2 3 7 7 .6-5.3 5 1.5 7-6.2-3.8-6.2 3.8 1.5-7-5.3-5L9 9Z",
  close: "m6 6 12 12M6 18 18 6",
  check: "m4 12 5 5L20 6",
};
function icon(name) {
  return (
    '<i aria-hidden="true"><svg viewBox="0 0 24 24"><path d="' +
    icons[name] +
    '"/></svg></i>'
  );
}
document
  .querySelectorAll("[data-icon]")
  .forEach((i) => (i.outerHTML = icon(i.dataset.icon)));

// Editorial artwork and genre labels. Oracle supplies all prices and availability.
const genres = {
  "Speed Legends": "Racing",
  "Dragon Questlands": "Fantasy RPG",
  "Ocean Explorer": "Adventure",
  "Farm Life": "Simulation",
  "Shadow Valley": "Open world",
  "Battle Arena": "Action",
  "Dark Echo": "Horror",
  "Kingdom Wars": "Strategy",
  "Pixel World": "Sandbox",
  "Football Stars": "Sports",
  "Lost Island": "Survival",
  "Mystic Forest": "Fantasy RPG",
  "City Builder": "Simulation",
  "Puzzle Master": "Puzzle",
  "Night Escape": "Horror",
  "Street Racing": "Racing",
  "Zombie Survival": "Survival",
  "Chess Online": "Strategy",
  "Coffee Shop": "Simulation",
  "Frozen Lands": "Survival",
  "Basketball Heroes": "Sports",
  "Ancient Secrets": "Adventure",
  "Space Frontier": "Space exploration",
};
const feature = [
  [
    "Space Frontier",
    "Journey beyond the solar system and explore the uncharted worlds of a distant galaxy.",
  ],
  [
    "Shadow Valley",
    "Follow the mountain trail into a forgotten kingdom shrouded in mist.",
  ],
  [
    "Speed Legends",
    "Chase the perfect racing line through the neon streets of the city.",
  ],
];
const art = (g) =>
  "/static/art/" +
  (Object.hasOwn(genres, g.title) ? g.title : "Space Frontier")
    .toLowerCase()
    .replaceAll(" ", "-") +
  ".png";
const owns = (g) => state.owned.includes(g.game_id);
const gamePrice = (g) => (Number(g.price) ? money(g.price) : "Free");
const route = () => location.hash.slice(1) || "store";
const game = (id) => state.games.find((g) => g.game_id === Number(id));
let category = "All",
  timer;
function toast(message) {
  const box = $("#toast");
  box.textContent = message;
  box.hidden = false;
  clearTimeout(timer);
  timer = setTimeout(() => (box.hidden = true), 4200);
}
async function api(path, data) {
  const options = data
    ? {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-GameVault": "1",
          "X-CSRF": state.csrf || "",
        },
        body: JSON.stringify(data),
      }
    : {};
  const res = await fetch("/api/" + path, options);
  const body = await res
    .json()
    .catch(() => ({ error: "Request failed. Refresh and try again." }));
  if (!res.ok) {
    if (res.status === 401 && path !== "login") {
      state.username = null;
      state.owned = [];
      state.csrf = null;
      account();
      main.innerHTML = empty(
        "Session expired",
        "Sign in again to continue.",
        true,
      );
    }
    throw Error(body.error);
  }
  return body;
}
function account() {
  $("#account").innerHTML = state.username
    ? `
  <button class="wallet" data-action="wallet" aria-label="Wallet, ${money(state.balance)}. Add funds">
    ${icon("wallet")}${money(state.balance)}${icon("plus")}</button>
  <button class="profile" data-action="profile" aria-label="Account menu" aria-expanded="false">
    ${avatar(state.username)}<span>${safe(display(state.username))}</span>${icon("down")}</button>
  <div class="dropdown" hidden><a class="label" href="#profile">My profile</a><br><small>Local demo account</small>
    <br><button data-action="logout">Sign out</button></div>`
    : '<button class="btn small" data-action="login">Sign in</button>';
}
function empty(title, desc, login = false) {
  return `<div class="empty"><h3>${title}</h3><p class="muted">${desc}</p>${
    login
      ? '<button class="btn" data-action="login">Sign in</button>'
      : '<a class="btn" href="#store">Browse store</a>'
  }</div>`;
}
function showHero() {
  const [name, blurb] = feature[slide],
    g = state.games.find((x) => x.title === name);
  if (!g) {
    $("#featured").innerHTML = "";
    return;
  }
  $("#featured").innerHTML = `<section class="hero" aria-label="Featured games">
   <img src="${art(g)}" alt="">
   <div class="copy"><div class="label">${icon("star")} Featured game</div>
    <h1>${safe(g.title)}</h1><p>${blurb}</p>
    <div class="herofoot"><a class="btn" href="#game/${g.game_id}">View game ${icon("arrow")}</a>
      <strong>${owns(g) ? "In library" : gamePrice(g)}</strong></div>
   </div>
   <div class="dots">${feature.map(([name], i) => `<button aria-label="Show ${name}" data-slide="${i}" class="${i === slide ? "on" : ""}"></button>`).join("")}</div>
   <div class="pager"><button class="circle" aria-label="Previous game" data-slide="${(slide + 2) % 3}">${icon("prev")}</button>
   <button class="circle" aria-label="Next game" data-slide="${(slide + 1) % 3}">${icon("next")}</button></div>
 </section>`;
}
function grid(library) {
  const games = state.games.filter(
    (g) =>
      (!library || owns(g)) &&
      (library || category === "All" || genres[g.title] === category) &&
      (library ||
        filter === "all" ||
        (filter === "free" ? Number(g.price) === 0 : Number(g.price) > 0)) &&
      (g.title + " " + g.publisher_name + " " + (genres[g.title] || ""))
        .toLowerCase()
        .includes(search.trim().toLowerCase()),
  );
  const priority = Object.keys(genres);
  games.sort((a, b) => priority.indexOf(a.title) - priority.indexOf(b.title));
  $("#games").innerHTML =
    games
      .map(
        (g) => `<a class="card" href="#game/${g.game_id}">
   <div class="cover"><img loading="lazy" src="${art(g)}" alt="">
     ${owns(g) && !library ? `<span class="tag">${icon("check")} In library</span>` : ""}</div>
   <div class="caption"><div class="row"><h3>${safe(g.title)}</h3>
   ${library ? "" : `<span class="price ${g.price ? "" : "free"}">${gamePrice(g)}</span>`}</div>
   <p class="muted">${safe(genres[g.title] || g.publisher_name)}</p></div></a>`,
      )
      .join("") ||
    (library && !state.owned.length
      ? empty(
          "Your library is empty",
          "Get a free game or buy one from the store.",
        )
      : '<div class="empty"><h3>No games found</h3><p>Try another name or price filter.</p><button class="btn" data-action="reset">Clear search</button></div>');
}
function browse(library) {
  main.innerHTML = `${library ? "" : '<div id="featured"></div>'}
 <div class="section"><h2>${library ? "My library" : "Explore games"}</h2>
 <div class="filters"><label class="search">${icon("search")}<input type="search" aria-label="Search games" placeholder="Search games..." value="${safe(search)}"></label>
 ${library ? "" : '<select aria-label="Price filter"><option value="all">All games</option><option value="free">Free to play</option><option value="paid">Paid games</option></select>'}</div></div>
 ${library ? "" : '<div class="categories"></div>'}
 <div class="grid" id="games"></div>`;
  if (!library) {
    showHero();
    const cats = [
      "All",
      ...new Set(state.games.map((g) => genres[g.title]).filter(Boolean)),
    ];
    $(".categories").innerHTML = cats
      .map(
        (c) =>
          '<button aria-pressed="' +
          (category === c) +
          '">' +
          safe(c) +
          "</button>",
      )
      .join("");
    $(".categories").onclick = (e) => {
      if (!e.target.matches("button")) return;
      category = e.target.textContent;
      $(".categories")
        .querySelectorAll("button")
        .forEach((b) => b.setAttribute("aria-pressed", b === e.target));
      grid(false);
    };
    $("select").value = filter;
    $("select").onchange = (e) => {
      filter = e.target.value;
      grid(false);
    };
  }
  $(".search input").oninput = (e) => {
    search = e.target.value;
    grid(library);
  };
  grid(library);
}
let myReview;
async function details(g, id) {
  if (!g) {
    main.innerHTML = empty(
      "Game unavailable",
      "This game is no longer in the store.",
    );
    return;
  }
  const reviews = await api("games/" + g.game_id + "/reviews");
  if (id !== renderId) return;
  myReview = reviews.find((r) => r.mine);
  const score = reviews.length
    ? Math.round((100 * g.positives) / reviews.length) + "% positive"
    : "No reviews yet";
  main.innerHTML = `<a class="back" href="#${backTo}">${icon("prev")} Back to ${backTo}</a>
  <section class="detail"><img alt="" src="${art(g)}"><div class="details">
    <div class="label">${safe(genres[g.title] || "Game")}</div><h1>${safe(g.title)}</h1>
    <p>${safe(g.description)}</p><dl><dt>Publisher</dt><dd>${safe(g.publisher_name)}</dd>
    <dt>Release date</dt><dd>${safe(g.released)}</dd><dt>Reviews</dt><dd>${score}</dd></dl>
    ${
      owns(g)
        ? '<a class="btn secondary" href="#library">' +
          icon("check") +
          " In library</a>"
        : `<button data-action="purchase" class="btn">${g.price ? "Buy for " + money(g.price) : "Get for free"} ${icon("arrow")}</button>`
    }
   </div></section>
  <section><div class="section"><h2>Reviews (${reviews.length})</h2>
    ${owns(g) ? `<button class="btn small" data-action="review">${myReview ? "Edit review" : "Write a review"}</button>` : "<small>Only owners can review this game.</small>"}</div>
   <div class="reviews">${
     reviews
       .map(
         (r) => `<article class="review"><div class="row">
    <div class="chips"><b>${safe(display(r.username))}${r.mine ? " (you)" : ""}</b>
    <span class="stat ${r.rating === "P" ? "positive" : "negative"}">${r.rating === "P" ? "Recommended" : "Not recommended"}</span></div>
    <small>${r.edited ? "Edited " : ""}${safe(r.posted)}</small></div><p>${safe(r.comment_text)}</p></article>`,
       )
       .join("") || '<p class="muted">No one has reviewed this game yet.</p>'
   }</div></section>`;
}
let backTo = "store";
async function render() {
  const id = ++renderId,
    page = route();
  if (modal.open) modal.close();
  account();
  document
    .querySelectorAll("nav a")
    .forEach((a) =>
      a.classList.toggle(
        "active",
        a.hash === "#" + (page.startsWith("game/") ? backTo : page),
      ),
    );
  if (
    ["library", "orders", "profile", "friends"].includes(page) &&
    !state.username
  ) {
    main.innerHTML = empty(
      "Sign in to view your " + page,
      "Use your local demonstration account.",
      true,
    );
    return;
  }
  if (page.startsWith("game/")) return details(game(page.slice(5)), id);
  if (page === "profile" || page === "friends") return social(page, id);
  if (page === "orders") {
    const list = await api("orders");
    if (id !== renderId) return;
    main.innerHTML =
      `<div class="section"><h2>Order history</h2></div>` +
      (list.length
        ? `<div class="tablebox"><table><thead><tr><th>Order</th><th>Date</th><th>Status</th><th>Total</th></tr></thead><tbody>
    ${list
      .map(
        (
          o,
        ) => `<tr><td>#${o.order_id}</td><td>${safe(o.ordered)}</td><td class="${safe(o.order_status)}">${safe(o.order_status)}</td>
    <td>${money(o.total_amount)}</td></tr>`,
      )
      .join("")}</tbody></table></div>`
        : empty("No orders yet", "Your purchases will appear here."));
  } else {
    backTo = page === "library" ? "library" : "store";
    browse(page === "library");
  }
}
function form(title, body, action, submit) {
  modal.innerHTML = `<button class="close" aria-label="Close">${icon("close")}</button>
 <h2 id="modalTitle">${safe(title)}</h2><form>${body}<p role="alert" class="error"></p>
 <button type="submit" class="btn">${safe(action)}</button></form>`;
  $(".close").onclick = () => modal.close();
  $("form").onsubmit = async (e) => {
    e.preventDefault();
    const btn = e.target.querySelector("button[type=submit]");
    btn.disabled = true;
    const err = $(".error");
    err.textContent = "";
    try {
      const message = await submit(Object.fromEntries(new FormData(e.target)));
      modal.close();
      toast(message);
      await refresh();
    } catch (error) {
      if (modal.open) err.textContent = error.message;
      else toast(error.message);
    } finally {
      btn.disabled = false;
    }
  };
  modal.showModal();
}
function login() {
  form(
    "Local demo sign-in",
    `<p class="muted">Use a one-time code from this computer. No Oracle password is needed.</p>
 <label>Demo code<input name="code" type="password" required autocomplete="one-time-code" autofocus></label>
 <p class="muted">To generate a code in the backend folder, run <code>python demo.py alexgamer</code>. It expires in five minutes.</p>`,
    "Sign in",
    async (data) => {
      await api("login", data);
      return "Signed in to GameVault.";
    },
  );
}
const choice = (name, value, label, selected) =>
  `<label><input type="radio" name="${name}" value="${value}" ${selected ? "checked" : ""}>${label}</label>`;
async function handle(action) {
  if (action === "reset") {
    search = "";
    category = "All";
    filter = "all";
    browse(route() === "library");
    return;
  }
  if (action === "login" || !state.username) return login();
  if (action === "profile") {
    $(".dropdown").hidden = !$(".dropdown").hidden;
    $(".profile").setAttribute("aria-expanded", String(!$(".dropdown").hidden));
    return;
  }
  if (action === "logout") {
    await api("logout", {});
    state = { games: [], owned: [] };
    search = "";
    category = "All";
    filter = "all";
    location.hash = "store";
    await refresh();
    toast("Signed out.");
    return;
  }
  if (action === "wallet") {
    form(
      "Add funds",
      `<div class="row">Wallet balance<strong>${money(state.balance)}</strong></div>
    <div class="options">${[5, 10, 25, 50].map((x) => `<button type="button" data-amount="${x}">$${x}</button>`).join("")}</div>
    <label>Amount ($)<input name="amount" type="number" step="0.01" min="0.01" max="99999999.99" value="10" required></label>
    <small>Simulated card payment. No real funds are transferred.</small>`,
      "Add funds",
      async (d) => {
        await api("top-up", d);
        return money(d.amount) + " added to your wallet.";
      },
    );
    return;
  }
  const g = game(route().slice(5));
  if (!g) return;
  if (action === "purchase") {
    form(
      g.price ? "Confirm purchase" : "Add to library",
      `<div class="row"><strong>${safe(g.title)}</strong><b>${gamePrice(g)}</b></div>
    ${
      g.price
        ? `<p>Payment method</p><div class="options">
     ${choice("method", "Card", "Card", true)}${choice("method", "Wallet", "Wallet", false)}</div>
     <div class="row">Wallet balance <strong>${money(state.balance)}</strong></div>
     <small>Card payments are simulated. No real charge will be made.</small>`
        : "<p>This game is free. No payment is required.</p>"
    }`,
      g.price ? "Buy for " + money(g.price) : "Add to library",
      async (d) => {
        await api("games/" + g.game_id + "/purchase", {
          method: d.method || "Card",
        });
        return g.title + " added to your library.";
      },
    );
  }
  if (action === "review") {
    form(
      myReview ? "Edit review" : "Write a review",
      `<p>Do you recommend ${safe(g.title)}?</p>
    <div class="options">${choice("rating", "P", "Yes", myReview?.rating !== "N")}${choice("rating", "N", "No", myReview?.rating === "N")}</div>
    <label>Review<textarea name="comment" required maxlength="2000" placeholder="Share your experience…">${safe(myReview?.comment_text)}</textarea></label>`,
      myReview ? "Save changes" : "Post review",
      async (d) => {
        await api("games/" + g.game_id + "/review", d);
        return "Review saved.";
      },
    );
  }
}
document.addEventListener("click", (e) => {
  const btn = e.target.closest("button");
  if ($(".dropdown") && !e.target.closest("#account")) {
    $(".dropdown").hidden = true;
    $(".profile").setAttribute("aria-expanded", "false");
  }
  if (!btn) return;
  if (btn.dataset.action)
    handle(btn.dataset.action).catch((err) => toast(err.message));
  if (btn.dataset.slide) {
    slide = Number(btn.dataset.slide);
    showHero();
  }
  if (btn.dataset.amount) $("[name=amount]").value = btn.dataset.amount;
});
window.addEventListener("hashchange", () => {
  if (!route().startsWith("game/") && route() !== backTo) {
    search = "";
    category = "All";
    filter = "all";
  }
  window.scrollTo(0, 0);
  render().catch((e) => toast(e.message));
});
async function refresh() {
  try {
    state = await api("state");
    await render();
  } catch (e) {
    main.innerHTML = empty("Unable to load GameVault", safe(e.message));
  }
}
refresh();

function person(p) {
  const button = (action, label, primary = false) =>
    `<button data-friend="${action}" class="${primary ? "accent" : ""}">${label}</button>`;
  let actions;
  if (!p.status) actions = button("send", "Add friend", true);
  else if (p.status === "Accepted") actions = button("remove", "Remove");
  else if (p.status === "Rejected") actions = "Request closed";
  else if (p.outgoing) actions = button("cancel", "Cancel");
  else actions = button("accept", "Accept", true) + button("reject", "Reject");
  return `<div class="person" data-id="${p.friendship_id || ""}" data-name="${safe(p.username)}">
    ${avatar(p.username)}<b>${safe(display(p.username))}
    <small>${p.username === "alexgamer" ? "@alexgamer " : ""}${safe(p.since)}</small></b>${actions}</div>`;
}

async function social(page, id) {
  const list = await api("friends");
  if (id !== renderId) return;
  const accepted = list.filter((p) => p.status === "Accepted");
  if (page === "profile") {
    main.innerHTML = `<section class="bio">${avatar(state.username)}
      <div><div class="label">Player profile</div><h1>${safe(display(state.username))}</h1>
      <p>@${safe(state.username)}</p>
      <a href="#library">${state.owned.length} games</a>
      <a href="#friends">${accepted.length} friends</a>
      <a href="#orders">Order history</a></div></section>
      <div class="section"><h2>My collection</h2></div><div class="grid" id="games"></div>`;
    search = "";
    grid(true);
    return;
  }
  const group = (title, rows) => `<section><h3>${title} · ${rows.length}</h3>
    ${rows.map(person).join("") || '<p class="muted">Nothing here yet.</p>'}</section>`;
  main.innerHTML = `<div class="section"><h2>Friends</h2>
    <label class="search">${icon("search")}<input type="search" maxlength="100" aria-label="Find players" placeholder="Find by username"></label></div>
    <div id="matches" class="people"></div>
    <div class="people">${group("Friends", accepted)}
    ${group(
      "Incoming",
      list.filter((p) => p.status === "Pending" && !p.outgoing),
    )}
    ${group(
      "Sent",
      list.filter((p) => p.status === "Pending" && p.outgoing),
    )}</div>`;
  const box = $(".search input");
  box.oninput = async () => {
    const q = box.value.trim();
    $("#matches").innerHTML = "";
    if (!q) return;
    try {
      const results = await api("friends?q=" + encodeURIComponent(q));
      if (id === renderId && box.value.trim() === q)
        $("#matches").innerHTML = group("Search results", results);
    } catch (err) {
      toast(err.message);
    }
  };
}

document.addEventListener("click", async (e) => {
  const btn = e.target.closest("[data-friend]");
  if (!btn) return;
  const { name, id } = btn.closest(".person").dataset;
  const action = btn.dataset.friend;
  if (action === "remove" && !confirm("Remove " + name + " from friends?"))
    return;
  if (
    action === "reject" &&
    !confirm("Reject this request? Neither player can request again.")
  )
    return;
  btn.disabled = true;
  try {
    if (action === "send") await api("friends", { username: name });
    else await api("friends/" + id, { action });
    await render();
    toast(
      {
        send: "Request sent.",
        accept: "Friend added.",
        reject: "Request rejected.",
        cancel: "Request canceled.",
        remove: "Friend removed.",
      }[action],
    );
  } catch (err) {
    toast(err.message);
  } finally {
    btn.disabled = false;
  }
});
