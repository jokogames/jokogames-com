// Shared by every project page of jokogames.com (/rts/, /mmo/, ...) and their /play/ pages, so
// they all behave alike. Load it in <head>, without defer: <script src="/shared/joko.js"></script>
//
// Language: French or English, the same choice as the rest of the site. The `locale` cookie set by
// the FR/EN switch (here or on the home page) wins, then the browser's language; anything other than
// French gets English. Write both texts side by side, each with its `lang`:
//   <span lang="en">Play in the browser</span><span lang="fr">Jouer dans le navigateur</span>
// and only the visitor's shows. A <button data-joko-lang></button> becomes the FR/EN switch.
// Code reads the language from `Joko.lang` ("fr" or "en"), or `Joko.t("en", "fr")`.
//
// Downloads: <div data-joko-downloads data-repo="project-rts" data-app="red-skirmish"
// data-server="red-server"></div> is filled from the repository's latest GitHub release, whose
// files are named alike in every project:
//   <app>-windows-x64-setup.exe, <app>-linux-x64.AppImage, <app>-macos-arm64-setup.pkg  installers
//                                                                                      (they update)
//   <app>-windows-x64.exe|.zip, <app>-linux-x64.tar.gz, <app>-macos-arm64.tar.gz       plain builds
//   <server>-windows-x64.exe, <server>-linux-x64, <server>-macos-arm64                  game server
//   <app>-android.apk                                                                  Android
// The first button is the installer for the visitor's system. Elements with data-joko-version and
// data-joko-date get the release's version and date.
(function () {
  "use strict";
  var COOKIE = "locale";

  function pick(tag) {
    tag = String(tag || "").trim().toLowerCase();
    if (tag.indexOf("fr") === 0) return "fr";
    if (tag.indexOf("en") === 0) return "en";
    return null;
  }

  function chosen() {
    var m = document.cookie.match(/(?:^|;\s*)locale=([^;]+)/);
    return m ? pick(decodeURIComponent(m[1])) : null;
  }

  function browser() {
    var langs = navigator.languages && navigator.languages.length ? navigator.languages : [navigator.language];
    for (var i = 0; i < langs.length; i++) {
      var lang = pick(langs[i]);
      if (lang) return lang;
    }
    return null;
  }

  var root = document.documentElement;
  // On this site's own pages (data-joko-site) Rails has already picked the language, and its
  // header's FR/EN buttons carry `lang`: they are left alone.
  var site = root.hasAttribute("data-joko-site");
  var lang = site ? pick(root.lang) || "en" : chosen() || browser() || "en";
  root.lang = lang;

  // Only the visitor's language shows; set before the body is drawn, so nothing flickers.
  var style = document.createElement("style");
  style.textContent =
    (site ? "" : 'html[lang="fr"] body [lang="en"], html[lang="en"] body [lang="fr"] { display: none !important; }') +
    ".joko-downloads { width: 100%; border-collapse: collapse; margin: 1rem 0 .5rem; font-size: .92rem; }" +
    ".joko-downloads th { text-align: left; font-weight: 600; opacity: .7; padding: .35rem .5rem; }" +
    ".joko-downloads td { padding: .45rem .5rem; border-top: 1px solid rgba(127, 127, 127, .25); }" +
    ".joko-file small, .joko-primary small { opacity: .7; }" +
    ".joko-note { font-size: .85rem; opacity: .75; margin: .25rem 0 0; }" +
    "[data-joko-lang] { cursor: pointer; font: inherit; font-weight: 600; padding: .3rem .7rem;" +
    " border-radius: .5rem; border: 1px solid rgba(127, 127, 127, .45); background: none; color: inherit; }";
  document.head.appendChild(style);

  function t(en, fr) { return lang === "fr" ? fr : en; }

  function setLang(next) {
    document.cookie = COOKIE + "=" + next + "; path=/; max-age=31536000; samesite=lax; secure";
    lang = next;
    root.lang = next;
    window.Joko.lang = next;
    render();
  }

  // ---- Downloads -------------------------------------------------------------------------------

  var OS_NAMES = { windows: "Windows", linux: "Linux", macos: "macOS", android: "Android" };

  function system() {
    var ua = (navigator.userAgentData && navigator.userAgentData.platform) || navigator.userAgent || "";
    ua = ua.toLowerCase();
    if (/android/.test(ua)) return "android";
    if (/iphone|ipad|ipod/.test(ua)) return null;
    if (/win/.test(ua)) return "windows";
    if (/mac/.test(ua)) return "macos";
    if (/linux|x11|cros/.test(ua)) return "linux";
    return null;
  }

  function size(bytes) {
    var mb = bytes / 1048576;
    return (mb >= 10 ? Math.round(mb) : mb.toFixed(1)) + t(" MB", " Mo");
  }

  // One release file → { os, kind: installer | build | server | android }, or null when it is
  // Velopack's own (feeds, packages) or something else.
  function classify(name, app, server) {
    var m = name.match(/-(windows|linux|macos)-(x64|arm64)(-setup)?\.(exe|zip|tar\.gz|AppImage|pkg)$|-(windows|linux|macos)-(x64|arm64)$|-android\.apk$/);
    if (!m) return null;
    if (/-android\.apk$/.test(name)) return name.indexOf(app + "-") === 0 ? { os: "android", kind: "android" } : null;
    var os = m[1] || m[5];
    var prefix = name.slice(0, m.index);
    if (server && prefix === server) return { os: os, kind: "server" };
    if (prefix !== app) return null;
    var installer = m[3] || m[4] === "AppImage" || m[4] === "pkg";
    return { os: os, kind: installer ? "installer" : "build" };
  }

  var releases = {};

  function fetchRelease(repo, done) {
    var key = "joko-release-" + repo;
    try {
      var cached = JSON.parse(localStorage.getItem(key));
      if (cached && Date.now() - cached.at < 3600 * 1000) return done(cached.release);
    } catch (e) {}
    fetch("https://api.github.com/repos/jokogames/" + repo + "/releases/latest")
      .then(function (r) { return r.ok ? r.json() : null; })
      .then(function (json) {
        if (!json) return done(null);
        var release = {
          tag: json.tag_name,
          date: json.published_at,
          url: json.html_url,
          assets: (json.assets || []).map(function (a) {
            return { name: a.name, url: a.browser_download_url, size: a.size };
          }),
        };
        try { localStorage.setItem(key, JSON.stringify({ at: Date.now(), release: release })); } catch (e) {}
        done(release);
      })
      .catch(function () { done(null); });
  }

  function el(tag, attrs, text) {
    var node = document.createElement(tag);
    for (var k in attrs) node.setAttribute(k, attrs[k]);
    if (text != null) node.textContent = text;
    return node;
  }

  function link(asset, label, primary) {
    var a = el("a", { href: asset.url, class: primary ? "btn joko-primary" : "joko-file" });
    a.appendChild(document.createTextNode(label));
    a.appendChild(el("small", {}, " " + size(asset.size)));
    return a;
  }

  // What the visitor gets, by its extension: ".exe", ".tar.gz", ... or a bare binary.
  function kindOf(name) {
    var m = name.match(/(\.tar\.gz|\.(?:exe|zip|AppImage|pkg|apk))$/);
    return m ? m[1] : t("binary", "binaire");
  }

  function fillDownloads(box, release) {
    var repo = box.getAttribute("data-repo");
    box.textContent = "";
    if (!release) {
      var fallback = el("a", { href: "https://github.com/jokogames/" + repo + "/releases/latest", class: "btn" },
        t("Downloads on GitHub", "Téléchargements sur GitHub"));
      box.appendChild(fallback);
      return;
    }
    var day = new Date(release.date);
    document.querySelectorAll("[data-joko-version]").forEach(function (e) { e.textContent = release.tag.replace(/^v/, ""); });
    document.querySelectorAll("[data-joko-date]").forEach(function (e) {
      e.textContent = day.toLocaleDateString(lang === "fr" ? "fr-FR" : "en-GB", { year: "numeric", month: "long", day: "numeric" });
    });
    var app = box.getAttribute("data-app");
    var server = box.getAttribute("data-server");
    var byOs = {};
    release.assets.forEach(function (asset) {
      var c = classify(asset.name, app, server);
      if (!c) return;
      (byOs[c.os] = byOs[c.os] || {})[c.kind] = asset;
    });
    if (!Object.keys(byOs).length) {
      // A release made before the common file names: its own page lists the files.
      box.appendChild(el("a", { href: release.url, class: "btn" },
        t("Download version ", "Télécharger la version ") + release.tag.replace(/^v/, "") + t(" on GitHub", " sur GitHub")));
      return;
    }
    var mine = system();
    var first = mine && byOs[mine] && (byOs[mine].installer || byOs[mine].android || byOs[mine].build);
    if (first) {
      box.appendChild(link(first, t("Download for ", "Télécharger pour ") + OS_NAMES[mine], true));
    }
    var table = el("table", { class: "joko-downloads" });
    var head = el("tr");
    [t("System", "Système"), t("Installer (updates itself)", "Installeur (se met à jour)"),
     t("Plain build", "Exécutable seul"), t("Game server", "Serveur de jeu")].forEach(function (h) {
      head.appendChild(el("th", {}, h));
    });
    table.appendChild(head);
    ["windows", "linux", "macos", "android"].forEach(function (os) {
      var files = byOs[os];
      if (!files) return;
      var row = el("tr");
      row.appendChild(el("td", {}, OS_NAMES[os]));
      [files.installer || files.android, files.build, files.server].forEach(function (asset) {
        var cell = el("td");
        if (asset) cell.appendChild(link(asset, kindOf(asset.name), false));
        else cell.textContent = "–";
        row.appendChild(cell);
      });
      table.appendChild(row);
    });
    box.appendChild(table);
    var note = el("p", { class: "joko-note" });
    note.appendChild(document.createTextNode(t("Version ", "Version ") + release.tag.replace(/^v/, "") + " · "));
    note.appendChild(el("a", { href: release.url }, t("all files and notes on GitHub", "tous les fichiers et notes sur GitHub")));
    if (byOs.macos) note.appendChild(document.createTextNode(t(
      " · macOS: the app is not signed, open it with right-click, Open.",
      " · macOS : l'app n'est pas signée, ouvre-la par clic droit, Ouvrir.")));
    box.appendChild(note);
  }

  function render() {
    document.querySelectorAll("[data-joko-lang]").forEach(function (button) {
      button.textContent = lang === "fr" ? "EN" : "FR";
      button.title = t("Passer en français", "Switch to English");
    });
    document.querySelectorAll("[data-joko-downloads]").forEach(function (box) {
      var repo = box.getAttribute("data-repo");
      if (repo in releases) return fillDownloads(box, releases[repo]);
      fetchRelease(repo, function (release) {
        releases[repo] = release;
        fillDownloads(box, release);
      });
    });
  }

  document.addEventListener("click", function (event) {
    var button = event.target.closest && event.target.closest("[data-joko-lang]");
    if (button) setLang(lang === "fr" ? "en" : "fr");
  });

  window.Joko = { lang: lang, t: function (en, fr) { return t(en, fr); }, setLang: setLang,
    // For tests: fill the downloads from a given release instead of GitHub's.
    show: function (release) { document.querySelectorAll("[data-joko-downloads]").forEach(function (box) { fillDownloads(box, release); }); } };
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", render);
  else render();
})();
