import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";
import vm from "node:vm";

const root = dirname(fileURLToPath(import.meta.url));
const read = (name) => readFileSync(join(root, name), "utf8");

const dockerfile = read("Dockerfile");
const dockerignore = read(".dockerignore");
const nginx = read("nginx.conf");
const inviteHtml = read("invite.html");
const inviteJs = read("invite.js");
const privacyHtml = read("privacy.html");
const supportHtml = read("support.html");
const termsHtml = read("terms.html");
const publicCss = read("public.css");
const assetLinks = JSON.parse(read("assetlinks.json"));
const rsvpHtml = read("rsvp.html");
const rsvpJs = read("rsvp.js");

assert.match(
  dockerfile,
  /^FROM nginx:1\.31\.3-alpine@sha256:[a-f0-9]{64}$/m,
  "The Nginx base image must be immutable.",
);
assert.doesNotMatch(dockerfile, /\bCOPY\s+\.\s+/i, "COPY . is forbidden.");
assert.match(dockerfile, /^HEALTHCHECK /m, "The image must expose a runtime health check.");

for (const asset of [
  "invite.html",
  "invite.js",
  "invite.css",
  "invite-preview.png",
  "rsvp-preview.png",
  "privacy.html",
  "terms.html",
  "support.html",
  "public.css",
  "assetlinks.json",
  "rsvp.html",
  "rsvp.js",
  "rsvp.css",
]) {
  const escaped = asset.replaceAll(".", "\\.");
  assert.match(dockerfile, new RegExp(escaped), `${asset} must be copied explicitly.`);
  assert.match(dockerignore, new RegExp(`^!${escaped}$`, "m"), `${asset} must be allowlisted.`);
}

assert.match(nginx, /location \^~ \/invites\//);
assert.match(nginx, /location = \/healthz/);
assert.match(nginx, /location = \/invite\.css/);
assert.match(nginx, /location = \/invite\.js/);
assert.match(nginx, /location = \/privacy/);
assert.match(nginx, /location = \/support/);
assert.match(nginx, /try_files \/privacy\.html =404;/);
assert.match(nginx, /try_files \/support\.html =404;/);
assert.match(nginx, /location = \/terms/);
assert.match(nginx, /try_files \/terms\.html =404;/);
assert.match(nginx, /location = \/public\.css/);
assert.match(nginx, /add_header_inherit merge;/);
assert.match(nginx, /location \/\s*\{\s*return 404;/);
for (const header of [
  "X-Content-Type-Options",
  "X-Frame-Options",
  "Referrer-Policy",
  "Permissions-Policy",
  "Strict-Transport-Security",
  "Content-Security-Policy",
]) {
  assert.equal(
    (nginx.match(new RegExp(`add_header ${header} `, "g")) ?? []).length,
    1,
    `${header} should be declared once and inherited by every location.`,
  );
}
assert.match(nginx, /access_log off;/);
assert.match(nginx, /Cache-Control "no-store"/);
assert.match(nginx, /X-Robots-Tag "noindex, nofollow, noarchive"/);
assert.match(nginx, /try_files \/invite\.html =404;/);
assert.match(nginx, /location ~ \/\\\.\(\?!well-known/);
assert.match(nginx, /Dockerfile\|docker-compose/);
assert.match(nginx, /location = \/\.well-known\/assetlinks\.json/);
assert.match(nginx, /try_files \/assetlinks\.json =404;/);
// RA-MO-337: valid, and naming no app (fail-closed until a real Apple Team ID).
const appleAssociation =
  /location = \/\.well-known\/apple-app-site-association\s*\{([\s\S]*?)\n    \}/.exec(nginx)?.[1] ?? "";
assert.match(appleAssociation, /default_type application\/json;/);
assert.match(appleAssociation, /return 200 '\{"applinks":\{"details":\[\]\}\}';/);
assert.doesNotMatch(appleAssociation, /return 404/);
assert.doesNotMatch(appleAssociation, /appIDs|"apps"|paths|components/);
// RA-MO-337: the invite page offers the store to a participant with no app.
assert.match(inviteHtml, /id="get-app"/);
// RA-OP-31: the invite page speaks the app's dialect and addresses no gender
// (no masculine imperative), and says nothing about the plan to the public.
assert.match(inviteHtml, /الدعوة تنفتح في تطبيق اعّرست/);
assert.match(inviteHtml, /الرابط ما يعرض اسم الخطة ولا بيانات المشاركين لأي أحد/);
assert.doesNotMatch(inviteHtml, /افتح الدعوة في تطبيق|ثم تحقق من|حمّله ثم ارجع افتح|لا يعرض هذا الرابط|متوفر حاليًا/);
assert.doesNotMatch(inviteJs, /اطلب من صاحب الخطة/);
// Batch 5 (Q-35 (أ)): its title, its link previews and its error speak the
// app's Sana'ani too, to no gender («عبر», «تحقق من رقم هاتفك», «للاطلاع»,
// «غير صالح» were formal and «افتح … وتحقق» a masculine imperative).
assert.doesNotMatch(inviteHtml, /عبر اعّرست|تحقق من رقم|رقم هاتفك|للاطلاع|افتح الدعوة|خطة زفاف/);
assert.doesNotMatch(inviteJs, /غير صالح/);
assert.match(inviteHtml, /<title>دعوة في اعّرست<\/title>/);
assert.match(inviteHtml, /href="https:\/\/play\.google\.com\/store\/apps\/details\?id=com\.aarast\.aarast_mobile"/);
// UX critique: the invite landing kept the old maroon and gold and spoke
// English («Google Play», «Android»). It wears «فيروز» (D0) as the guest's
// page does, names the store in Arabic, and says the link opens after.
const inviteCss = read("invite.css");
assert.doesNotMatch(inviteCss, /#8f0029|#520019|#d5ad3d|#f7e9b8|burgundy|gold/i);
assert.match(inviteCss, /--primary: #0b6e69;/);
assert.match(inviteCss, /--canvas: #f2f4f3;/);
const inviteVisibleText = inviteHtml
  .replace(/<head>[\s\S]*<\/head>/, "")
  .replace(/<!--[\s\S]*?-->/g, "")
  .replace(/<[^>]+>/g, " ");
assert.doesNotMatch(inviteVisibleText, /[A-Za-z]/);
assert.match(inviteHtml, /تنزيل اعّرست من متجر جوجل/);
assert.match(inviteHtml, /الرابط نفسه في واتساب يفتح الدعوة/);
assert.doesNotMatch(inviteHtml, /class="ring|♥/);
// Q-69 (D127): an iPhone visitor reached «لأجهزة أندرويد فقط» and a store
// button that does nothing on his phone. The page tells him plainly, in its
// voice of no gender (RA-OP-31), that the app is on Android now and the
// iPhone's is coming: no waiting list, no date. invite.js run against the
// page's ids, as a browser would.
{
  const ids = [...inviteHtml.matchAll(/\sid="([^"]+)"/g)].map((match) => match[1]);
  for (const id of ["open-invite", "invite-status", "get-app", "after-download", "iphone-note"]) {
    assert.ok(ids.includes(id), `invite.html has #${id}`);
  }
  const iphoneNote = /<p[^>]*id="iphone-note"[^>]*>([\s\S]*?)<\/p>/.exec(inviteHtml);
  assert.ok(iphoneNote, "the iPhone note is in the page");
  assert.match(iphoneNote[0], /\shidden[\s>]/, "the iPhone note starts hidden");
  const noteText = iphoneNote[1].replace(/\s+/g, " ").trim();
  assert.match(noteText, /أندرويد/);
  assert.match(noteText, /الآيفون/);
  assert.match(noteText, /جاية/);
  // No promise of a date, no list to join, no masculine imperative.
  assert.doesNotMatch(noteText, /قريبًا جدًا|خلال|شهر|اكتب رقمك|سجّل|نرسل لك|انتظر|تقدر|حمّل/);

  const runInvite = (userAgent, platform = "iPhone", maxTouchPoints = 5) => {
    const elements = Object.fromEntries(
      ids.map((id) => [
        id,
        {
          id,
          hidden: id === "iphone-note",
          textContent: "",
          href: "#",
          attributes: {},
          setAttribute(name, value) { this.attributes[name] = String(value); },
          removeAttribute(name) { delete this.attributes[name]; },
        },
      ]),
    );
    const context = {
      document: { getElementById: (id) => elements[id] ?? null },
      navigator: { userAgent, platform, maxTouchPoints },
      window: { location: { pathname: `/invites/${"A".repeat(43)}` } },
      encodeURIComponent,
    };
    context.window.navigator = context.navigator;
    vm.runInNewContext(inviteJs, context);
    return elements;
  };

  const iphone = runInvite(
    "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1",
  );
  assert.equal(iphone["iphone-note"].hidden, false, "an iPhone is told");
  assert.equal(iphone["get-app"].hidden, true, "no Google store button on an iPhone");
  assert.equal(iphone["open-invite"].hidden, true, "no app to open on an iPhone");
  assert.equal(iphone["after-download"].hidden, true);
  assert.equal(iphone["invite-status"].hidden, true);
  // iPadOS asks as a Mac with a touch screen.
  const ipad = runInvite(
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15",
    "MacIntel",
    5,
  );
  assert.equal(ipad["iphone-note"].hidden, false, "an iPad is told too");

  const android = runInvite(
    "Mozilla/5.0 (Linux; Android 14; SM-A546E) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Mobile Safari/537.36",
    "Linux armv8l",
  );
  assert.equal(android["iphone-note"].hidden, true, "an Android phone is not");
  assert.notEqual(android["get-app"].hidden, true);
  assert.match(android["open-invite"].href, /^aarast:\/\/open\/invites\//);
  const mac = runInvite(
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15",
    "MacIntel",
    0,
  );
  assert.equal(mac["iphone-note"].hidden, true, "a Mac computer is not an iPhone");
}
// RA-OP-29: the RSVP preview's mark is a real, served file.
assert.match(nginx, /location = \/rsvp-preview\.png[\s\S]*?max-age=86400/);
assert.match(nginx, /invite-preview\.png[\s\S]*?max-age=86400/);
assert.doesNotMatch(nginx, /invite-preview\.png[\s\S]*?immutable/);
assert.equal(assetLinks[0].target.namespace, "android_app");
assert.equal(assetLinks[0].target.package_name, "com.aarast.aarast_mobile");
for (const fingerprint of assetLinks[0].target.sha256_cert_fingerprints) {
  assert.match(fingerprint, /^(?:[A-F0-9]{2}:){31}[A-F0-9]{2}$/);
}
// Play App Signing re-signs store installs with Google's key; without it
// links open the browser instead of the app installed from Play.
assert.ok(
  assetLinks[0].target.sha256_cert_fingerprints.includes(
    "BD:E2:9F:ED:43:44:89:98:BE:C3:B5:6D:EB:F5:64:E5:BC:B9:3C:17:29:B5:08:19:2B:F2:C5:CE:A0:34:B8:9A",
  ),
  "assetlinks.json must carry the Play app signing key.",
);

assert.match(inviteHtml, /<html lang="ar" dir="rtl">/);
assert.match(inviteHtml, /noindex,nofollow,noarchive/);
assert.match(inviteHtml, /property="og:image"/);
assert.match(inviteHtml, /id="open-invite"/);
assert.doesNotMatch(
  inviteHtml,
  /<script(?![^>]*\bsrc=)[^>]*>[\s\S]*<\/script>/i,
  "Inline scripts are forbidden by CSP.",
);

// 6c: the invite page's preview names the host it is served on (the IP until
// the domain exists), not a domain that does not resolve. The file keeps the
// canonical origin, which the staging build rewrites; nginx swaps it per
// request for a plain host name only, and never caches the answer.
const invitesLocation = /location \^~ \/invites\/ \{([^}]*)\}/.exec(nginx)?.[1] ?? "";
assert.match(invitesLocation, /sub_filter 'https:\/\/aarast\.shadowgardn\.com' \$invite_origin;/);
assert.match(invitesLocation, /sub_filter_once off;/);
assert.match(invitesLocation, /Cache-Control "no-store"/);
assert.match(
  nginx,
  /map \$host \$invite_origin \{\s*"~\^\(\?<invite_host>\[a-z0-9\.-\]\{1,253\}\)\$" https:\/\/\$invite_host;\s*default https:\/\/aarast\.shadowgardn\.com;\s*\}/,
);
for (const tag of ["og:url", "og:image", "og:image:secure_url", "twitter:image"]) {
  assert.match(inviteHtml, new RegExp(`"${tag}"\\s+content="https://aarast\\.shadowgardn\\.com/`), tag);
}
assert.match(inviteHtml, /<link rel="canonical" href="https:\/\/aarast\.shadowgardn\.com\/invites\/">/);

assert.match(inviteJs, /segments\.length === 2 && segments\[0\] === "invites"/);
assert.match(inviteJs, /\^\[A-Za-z0-9_-\]\{43\}\$/);
assert.match(inviteJs, /aarast:\/\/open\/invites\/\$\{encodeURIComponent\(token\)\}/);
for (const forbidden of [
  "localStorage",
  "sessionStorage",
  "document.cookie",
  "console.",
]) {
  assert.doesNotMatch(inviteJs, new RegExp(forbidden.replace(".", "\\.")));
}

for (const [name, html] of [
  ["privacy", privacyHtml],
  ["support", supportHtml],
  ["terms", termsHtml],
]) {
  assert.match(html, /<html lang="ar" dir="rtl">/, `${name} must be Arabic RTL.`);
  assert.match(html, /<link rel="stylesheet" href="\/public\.css">/);
  assert.doesNotMatch(html, /<script/i, `${name} must not execute JavaScript.`);
  assert.doesNotMatch(html, /<form/i, `${name} must not collect user data.`);
}

assert.match(privacyHtml, /href="\/support"/);
assert.match(privacyHtml, /لا نعالج مدفوعات داخل التطبيق/);
assert.match(privacyHtml, /لا نتتبع موقعك الجغرافي/);
assert.match(privacyHtml, /لا نستخدم إعلانات/);
assert.match(privacyHtml, /معرّف\s+تثبيت Firebase/);
assert.match(privacyHtml, /بعد منح إذن الإشعارات/);
assert.match(privacyHtml, /سجلات الأعطال والتشخيص/);
assert.match(privacyHtml, /تُرسل تلقائيًا إلى Sentry/);
assert.match(privacyHtml, /تقرير الدعم التشخيصي/);
assert.match(privacyHtml, /موافقة جديدة/);
assert.match(privacyHtml, /سجل مساهمات محدود/);
assert.match(privacyHtml, /إيصال حذف مجهول/);
assert.match(privacyHtml, /هوية تطبيق الأعراس وبياناتها/);
assert.match(privacyHtml, /لا يحذف حساب الإدارة/);
assert.match(privacyHtml, /تُجدول الوسائط المرفوعة\s+للحذف/);
assert.match(privacyHtml, /الأطفال/);
assert.match(privacyHtml, /دون 13 عاماً/);
// RA-ST-01: aarast.app belongs to another company (no mail on it), so no page
// may send people, or their deletion requests, there.
for (const [name, html] of [['privacy', privacyHtml], ['terms', termsHtml], ['support', supportHtml]]) {
  assert.doesNotMatch(html, /aarast\.app/, `${name} must not publish an address on aarast.app`);
}
assert.match(supportHtml, /حذف الحساب/);
// RA-ST-02: the pages say what the server does (D63): a 30-day grace that a
// sign-in cancels, then the erasure.
assert.match(privacyHtml, /30 يومًا/);
assert.match(supportHtml, /30 يومًا/);
// RA-BE-179 (Q-45, D124): every kind of data the servers clean up has its
// period on the page, and a deleted plan its 30 days.
assert.match(privacyHtml, /<h2>كم نحتفظ ببياناتك<\/h2>/);
assert.match(privacyHtml, /الدعوات التي انتهت ولم تُقبل: 90 يومًا بعد انتهائها/);
assert.match(privacyHtml, /التنبيهات المقروءة: 180 يومًا بعد قراءتها/);
assert.match(privacyHtml, /سجل تدقيق الإدارة: سنتان/);
assert.match(privacyHtml, /الرسائل التي فشل إرسالها من الخادم: 30 يومًا/);
// RA-BE-179: chat messages and their photos go two years after the last
// activity in the conversation.
assert.match(privacyHtml, /رسائل المحادثات مع المزوّدين وصورها: سنتان بعد آخر نشاط/);
assert.match(privacyHtml, /حذف خطة العرس[\s\S]*?30 يومًا[\s\S]*?ترجعها/);
// RA-BE-178 (D112): what a deleted account recorded in another person's
// plan stays there, without its name.
assert.match(privacyHtml, /«عضو سابق»/);
assert.match(privacyHtml, /«مزود محذوف»/);
// RA-OP-32: the backups keep deleted data up to 90 days, and a restore
// erases again what was deleted.
assert.match(privacyHtml, /النسخ الاحتياطية[\s\S]*?حتى 90 يومًا/);
assert.match(privacyHtml, /نعيد حذف كل حساب حُذف/);
// RA-OP-32: a plan deleted after the backup is erased again too.
assert.match(privacyHtml, /نعيد حذف كل حساب حُذف وكل خطة حُذفت/);
assert.match(privacyHtml, /120 يومًا/);
assert.match(publicCss, /font-family:/);

// Guest RSVP (V1 checklist 4.7): a private, uncached, unindexed page whose
// script talks only to its own origin and keeps nothing on the device.
assert.match(nginx, /location \^~ \/rsvp\/[\s\S]*?no-store[\s\S]*?noindex[\s\S]*?try_files \/rsvp\.html =404;/);
assert.match(nginx, /location = \/rsvp\.js/);
assert.match(nginx, /location = \/rsvp\.css/);
assert.match(rsvpHtml, /<html lang="ar" dir="rtl">/);
assert.match(rsvpHtml, /noindex,nofollow,noarchive/);
assert.doesNotMatch(rsvpHtml, /<form/i, "RSVP answers by fetch; CSP forbids form posts.");
assert.doesNotMatch(
  rsvpHtml,
  /<script(?![^>]*\bsrc=)[^>]*>[\s\S]*<\/script>/i,
  "Inline scripts are forbidden by CSP.",
);
assert.match(rsvpJs, /segments\.length === 2 && segments\[0\] === "rsvp"/);
assert.match(rsvpJs, /\^\[A-Za-z0-9_-\]\{43\}\$/);
assert.match(rsvpJs, /`\/api\/v1\/public\/rsvp\/\$\{encodeURIComponent\(token\)\}`/);
assert.doesNotMatch(rsvpJs, /https?:\/\//, "The RSVP page calls only its own origin.");
for (const forbidden of ["localStorage", "sessionStorage", "document.cookie", "console."]) {
  assert.doesNotMatch(rsvpJs, new RegExp(forbidden.replace(".", "\\.")));
}
// D83: the card (photo, host line, free text, map or address) and the events
// beyond the wedding, each answered on its own through the same endpoint.
for (const id of ["rsvp-photo", "rsvp-free-text", "rsvp-map", "rsvp-address", "rsvp-events", "rsvp-events-list"]) {
  assert.match(rsvpHtml, new RegExp(`id="${id}"`));
}
assert.match(rsvpHtml, /rel="noopener noreferrer"/);
assert.match(rsvpJs, /body\.planEventId = options\.planEventId/);
assert.match(rsvpJs, /\/\^https:\/\.test\(value\)/, "Only HTTPS links from the server are opened or shown.");
assert.match(rsvpJs, /hostPhrase \|\| "يسعدنا حضورك"/);
// The card photo comes from the public media bucket and nowhere else.
// 6a: through the link's own route, which redirects to a signed read there.
assert.match(
  nginx,
  /img-src 'self' https:\/\/\*\.s3\.eu-central-1\.amazonaws\.com https:\/\/aarast-media\.shadowgardn\.com;/,
);
// 6a: a link crawler reads the invitation's own tags without the script:
// the page includes the API's preview of its token through SSI, and every
// failure of that include leaves the page's generic tags (an empty 204).
assert.match(nginx, /location \^~ \/rsvp\/ \{[^}]*\bssi on;[^}]*try_files \/rsvp\.html =404;/);
assert.equal((nginx.match(/\bssi on;/g) ?? []).length, 1, "SSI runs on the RSVP page only.");
assert.match(
  nginx,
  /map \$request_uri \$rsvp_token \{\s*"~\^\/rsvp\/\(\?<rsvp_link>\[A-Za-z0-9_-\]\{43\}\)\(\?:\\\?\.\*\)\?\$" \$rsvp_link;\s*default none;\s*\}/,
);
const preview = /location ~ "\^\/__rsvp_preview\/\(\[A-Za-z0-9_-\]\{43\}\)\$" \{([^}]*)\}/.exec(nginx)?.[1] ?? "";
assert.match(preview, /\binternal;/);
assert.match(preview, /proxy_pass http:\/\/backend:3000\/api\/v1\/public\/rsvp\/\$1\/preview;/);
assert.match(preview, /resolver 127\.0\.0\.11 /, "The API's address is looked up at request time.");
assert.match(preview, /proxy_set_header Accept-Encoding "";/, "A compressed answer would land raw in the head.");
assert.match(preview, /proxy_set_header X-Forwarded-For \$http_x_forwarded_for;/, "The API limits the guest, not the site.");
assert.match(preview, /proxy_intercept_errors on;/);
assert.match(preview, /error_page [0-9 ]*\b502\b[0-9 ]* = @rsvp_preview_none;/);
// RA-BE-175: no error body of the API (401, 403, 409, 426 included) lands
// in the page's head; every one leaves the generic tags.
const previewErrors = /error_page ([0-9 ]+) = @rsvp_preview_none;/.exec(preview)?.[1].trim().split(/\s+/) ?? [];
for (const status of ["400", "401", "403", "404", "409", "426", "429", "500", "502", "503", "504"]) {
  assert.ok(previewErrors.includes(status), `the preview include swallows ${status}`);
}
assert.match(nginx, /location = \/__rsvp_preview\/none \{\s*internal;\s*return 204;\s*\}/);
assert.match(nginx, /location @rsvp_preview_none \{\s*return 204;\s*\}/);

// V1 checklist 6.3: the terms say plainly that no money moves through the
// app and that providers are independent parties.
assert.match(termsHtml, /لا يستلم أموالًا ولا يحوّلها ولا يقرض/);
assert.match(termsHtml, /أطراف مستقلة/);
assert.match(termsHtml, /href="\/privacy"/);
assert.match(supportHtml, /href="\/terms"/);
// The privacy policy covers the V1 additions.
assert.match(privacyHtml, /صور الإيصالات/);
assert.match(privacyHtml, /رد الضيف على دعوتك/);
assert.match(privacyHtml, /تكلفة خاصة لا يراها الآخر/);
assert.match(privacyHtml, /قفل التطبيق برمز/);
// V1 checklist 4.12: what the assistant sends, to whom, and what it keeps.
assert.match(privacyHtml, /المساعد الذكي/);
assert.match(privacyHtml, /Claude من شركة Anthropic/);
// RA-ST-04 (D95): a reported answer is the one thing the assistant keeps.
assert.match(privacyHtml, /إذا بلّغت عن إجابة، نحفظ تلك الإجابة مع سؤالك وسبب البلاغ/);
// Item 8 (RA-BE-160): the budget items' names go as written, so «no name
// at all» was not true; the page says what goes and what does not.
assert.match(privacyHtml, /لا نرسل أسماء الأشخاص ولا أرقام هواتفهم/);
assert.match(privacyHtml, /أما أسماء بنود الميزانية فتُرسل كما كتبتها أنت/);
assert.doesNotMatch(privacyHtml, /أي اسم آخر/);
// RA-BE-166: a reviewed report leaves after 90 days.
assert.match(privacyHtml, /وتُحذف مع حسابك أو بعد 90 يومًا من مراجعتها/);
assert.match(privacyHtml, /لا نحفظ أسئلتك ولا الإجابات/);
// RA-BE-160, RA-BE-161 (Q-41, D124): exactly what is sent, the consent's
// stored date, the owner's consent for a partner's money, and Anthropic's
// own retention.
assert.match(privacyHtml, /المدينة وموعد العرس، والميزانية وبنودها بمبالغها المتفق عليها والمدفوعة، والمهر بمبلغه الإجمالي/);
assert.match(privacyHtml, /لا ضيوفك ولا أهلك ولا المشاركين؛ ولا اسم الخطة ولا عناوين المهام، ولا السلف والقروض/);
assert.match(privacyHtml, /لا تُرسل أرقام مال الخطة مع سؤال الشريك إلا إذا وافق صاحب الخطة/);
assert.match(privacyHtml, /نحفظ تاريخ موافقتك فقط/);
assert.match(privacyHtml, /وتحتفظ Anthropic بما يصلها وفق سياسة خدمتها للمطورين \(API\)/);
assert.doesNotMatch(privacyHtml, /عروض الأسعار التي وصلتك،\s*ونطاقات/);

// V1 checklist 6.4: the download page draws the QR code of its own origin
// with the vendored qrcode-generator 1.4.4 (MIT, npm integrity
// sha512-HM7yY8O2…guuw==), kept byte-for-byte as published.
const downloadHtml = read("download.html");
const downloadJs = read("download.js");
const qrLibrary = read("qrcode-generator.js").replaceAll("\r\n", "\n");
for (const asset of ["download.html", "download.js", "qrcode-generator.js"]) {
  const escaped = asset.replaceAll(".", "\\.");
  assert.match(dockerfile, new RegExp(escaped), `${asset} must be copied explicitly.`);
  assert.match(dockerignore, new RegExp(`^!${escaped}$`, "m"), `${asset} must be allowlisted.`);
}
assert.match(nginx, /location = \/download \{[\s\S]*?try_files \/download\.html =404;/);
assert.match(nginx, /location = \/download\.js/);
assert.match(nginx, /location = \/qrcode-generator\.js/);
assert.equal(
  createHash("sha256").update(qrLibrary).digest("hex"),
  "18ae399f81182bc9de916e9c77b195df20cc58d6f2d55a62b085a299f1bf1780",
  "qrcode-generator.js must stay the published 1.4.4 file.",
);
assert.match(downloadHtml, /<html lang="ar" dir="rtl">/);
assert.doesNotMatch(downloadHtml, /<form/i);
assert.doesNotMatch(
  downloadHtml,
  /<script(?![^>]*\bsrc=)[^>]*>[\s\S]*<\/script>/i,
  "Inline scripts are forbidden by CSP.",
);
assert.match(downloadHtml, /<script src="\/qrcode-generator\.js" defer><\/script>\s*<script src="\/download\.js" defer><\/script>/);
assert.match(downloadHtml, /play\.google\.com\/store\/apps\/details\?id=com\.aarast\.aarast_mobile/);
assert.match(downloadHtml, /href="\/privacy"/);
assert.match(downloadHtml, /href="\/terms"/);
assert.match(downloadJs, /window\.location\.origin \+ "\/download"/);
assert.doesNotMatch(downloadJs, /innerHTML|style=|setAttribute\("style"/, "CSP forbids inline styles.");
for (const forbidden of ["localStorage", "sessionStorage", "document.cookie", "console.", "fetch("]) {
  assert.doesNotMatch(downloadJs, new RegExp(forbidden.replace(/[.(]/g, "\\$&")));
}

// Q-52 (أ, D124), RA-OP-21, D134: request account deletion on the site using
// the verified sign-in email or a WhatsApp code to the registered number.
// The page sends the proof to the API on its own origin. No <form> (the CSP forbids
// a form post), no inline script or style, and nothing kept on the device.
const deleteHtml = read("delete-account.html");
const deleteJs = read("delete-account.js");
for (const asset of ["delete-account.html", "delete-account.js"]) {
  const escaped = asset.replaceAll(".", "\\.");
  assert.match(dockerfile, new RegExp(escaped), `${asset} must be copied explicitly.`);
  assert.match(dockerignore, new RegExp(`^!${escaped}$`, "m"), `${asset} must be allowlisted.`);
}
assert.match(nginx, /location = \/delete-account \{[\s\S]*?try_files \/delete-account\.html =404;/);
assert.match(nginx, /location = \/delete-account\/ \{[\s\S]*?try_files \/delete-account\.html =404;/);
assert.match(nginx, /location = \/delete-account\.js/);
// The page talks only to its own origin, the API's route on it.
assert.match(nginx, /connect-src 'self';/);
assert.match(deleteHtml, /<html lang="ar" dir="rtl">/);
assert.match(deleteHtml, /<link rel="stylesheet" href="\/public\.css">/);
assert.match(deleteHtml, /<script src="\/delete-account\.js" defer><\/script>/);
assert.doesNotMatch(deleteHtml, /<form/i, "The page asks by fetch; CSP forbids form posts.");
assert.doesNotMatch(deleteHtml, /<script(?![^>]*\bsrc=)[^>]*>[\s\S]*<\/script>/i, "Inline scripts are forbidden by CSP.");
assert.doesNotMatch(deleteHtml, /style=/i, "CSP forbids inline styles.");
assert.match(deleteHtml, /30 يومًا/);
assert.match(deleteHtml, /البريد الموثّق في طرق الدخول أو إلى واتساب الرقم المسجّل/);
assert.match(deleteHtml, /يعود الحساب كما كان بالدخول إليه من التطبيق/);
// D139: an account by Google or Apple alone has neither a verified email nor
// a number to receive the code, so the page names its way (Google Play).
assert.match(deleteHtml, /حسابك بـGoogle أو Apple وحدهما/);
assert.match(deleteHtml, /href="\/privacy"/);
// The reader's gender is not known here: no masculine imperative.
const masculineImperative = /(?:^|[\s«"'(>])(?:اكتب|أدخل|ادخل|اضغط|أرسل|حاول|تأكد|جرّب)(?=[\s.،؛»"')<]|$)/m;
assert.match("ثم اكتب الرقم", masculineImperative, "the check sees an imperative");
assert.doesNotMatch(deleteHtml + deleteJs, masculineImperative);
assert.match(deleteJs, /"\/api\/v1\/public\/account-deletion\/code"/);
assert.match(deleteJs, /"\/api\/v1\/public\/account-deletion\/confirm"/);
assert.match(deleteJs, /credentials: "omit"/);
assert.doesNotMatch(deleteJs, /https?:\/\//, "The deletion page calls only its own origin.");
for (const forbidden of ["localStorage", "sessionStorage", "document.cookie", "console.", "innerHTML", "style="]) {
  assert.doesNotMatch(deleteJs, new RegExp(forbidden.replace(/[.(]/g, "\\$&")));
}
// The support page sends whoever cannot use the app to it.
assert.match(supportHtml, /href="\/delete-account"/);
assert.match(privacyHtml, /href="\/delete-account"/);
assert.doesNotMatch(supportHtml, /نراجع الطلب ونتأكد منه قبل التنفيذ/);

process.stdout.write("public-site source checks: PASS\n");
