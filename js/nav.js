// Role-aware navigation. Hiding links is only a convenience; real access control lives in the database (RLS).
(async function () {
  const nav = document.getElementById("nav");
  if (!nav) return;
  const page = location.pathname.split("/").pop() || "index.html";
  const link = (h, t, c = "") => `<a href="${h}" class="${c}"${page === h ? ' aria-current="page"' : ""}>${t}</a>`;
  const publicLinks = link("index.html", "Home") + link("listings.html", "Browse houses", "nav-primary") + link("About.html", "About");
  const setMenuOpen = (open) => {
    nav.classList.toggle("open", open);
    const toggle = nav.querySelector(".nav-toggle");
    if (!toggle) return;
    toggle.setAttribute("aria-expanded", String(open));
    toggle.setAttribute("aria-label", open ? "Close navigation menu" : "Open navigation menu");
  };

  nav.addEventListener("click", (e) => {
    const target = e.target;
    if (!(target instanceof Element)) return;
    if (target.closest(".nav-toggle")) {
      e.preventDefault();
      setMenuOpen(!nav.classList.contains("open"));
    } else if (target.closest(".nav-links a")) {
      setMenuOpen(false);
    }
  });
  document.addEventListener("click", (e) => {
    if (nav.classList.contains("open") && !nav.contains(e.target)) setMenuOpen(false);
  });
  document.addEventListener("keydown", (e) => {
    if (e.key !== "Escape" || !nav.classList.contains("open")) return;
    setMenuOpen(false);
    nav.querySelector(".nav-toggle")?.focus();
  });

  const render = (inner) => {
    nav.classList.remove("open");
    nav.innerHTML = `<button class="nav-toggle" id="nav-toggle" type="button" aria-expanded="false" aria-controls="nav-links" aria-label="Open navigation menu"><span aria-hidden="true"></span></button><div class="nav-links" id="nav-links">${inner}</div>`;
  };
  render(publicLinks + link("login.html", "Log in") + link("signup.html", "Sign up", "btn"));

  const me = await getMe();
  if (!me.user) return;
  const name = me.profile?.full_name?.split(" ")[0] || "Account";
  let items = publicLinks;
  if (me.role === "student") items += link("favorites.html", "Favourites");
  if (me.role === "landlord") items += link("dashboard.html", "My listings") + link("post-house.html", "Post a house", "btn");
  if (me.role === "admin") items += link("admin.html", "Admin") + link("dashboard.html", "My listings");
  const ROLE_LABEL = { student: "Student", landlord: "Landlord / agent", admin: "Admin" };
const initial = (me.profile?.full_name || me.user.email || "?").trim()[0].toUpperCase();
items += `<div class="profile">
  <button class="profile-btn" id="profile-btn" type="button" data-role="${me.role}" aria-haspopup="true" aria-expanded="false">
    <span class="profile-avatar">${esc(initial)}</span>
    <span class="profile-role">${ROLE_LABEL[me.role] || "Student"}</span>
  </button>
  <div class="profile-menu" id="profile-menu" hidden>
    <div class="who"><strong>${esc(me.profile?.full_name || "Account")}</strong><span>${esc(me.user.email)}</span></div>
    <a href="#" id="logout">Log out</a>
  </div>
</div>`;
render(items);

const pBtn = document.getElementById("profile-btn");
const pMenu = document.getElementById("profile-menu");
pBtn.addEventListener("click", (e) => {
  e.stopPropagation();
  const open = pMenu.hidden;
  pMenu.hidden = !open;
  pBtn.setAttribute("aria-expanded", String(open));
});
document.addEventListener("click", () => {
  pMenu.hidden = true;
  pBtn.setAttribute("aria-expanded", "false");
});
  document.getElementById("logout").addEventListener("click", async (e) => {
    e.preventDefault();
    await db.auth.signOut();
    location.href = "index.html";
  });
})();
