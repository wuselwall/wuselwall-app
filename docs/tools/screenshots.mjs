// Takes the user documentation's screenshots from the Flutter web demo build
// (app/lib/main_demo.dart, in-memory data, no backend):
//   npm run docs:screenshots
// To take only some shots while debugging, pass their names (all languages and both themes):
//   node docs/tools/screenshots.mjs today meals-suggest
// Each shot is rendered in German, English, French and Spanish, in both the light
// (name.png) and dark (name-dark.png) theme. <Shot> follows the reader’s language/theme.
// To restrict the languages or export elsewhere (for the marketing website):
//   SHOT_LANGS=fr,es SHOT_OUT=/abs/dir node docs/tools/screenshots.mjs wall-board
// SHOT_LANGS is a comma-separated list of de, en, fr, es (default de,en,fr,es); SHOT_OUT is where the
// <lang>/ folders are written (default docs/public/screenshots); SHOT_ROOT is another demo
// build than app/build/web-demo. The demo takes its language,
// names and sample data from the browser's locale, which the script sets per language.
// Flutter draws to a canvas, so the script switches on the accessibility tree
// (Flutter's semantics) and drives the page by the same labels a screen reader gets.
import { chromium } from 'playwright';
import { execFileSync } from 'node:child_process';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(process.env.SHOT_ROOT || 'app/build/web-demo');
const out = path.resolve(process.env.SHOT_OUT || 'docs/public/screenshots');
const LOCALES = { de: 'de-DE', en: 'en-US', fr: 'fr-FR', es: 'es-ES' };
const langs = [...new Set((process.env.SHOT_LANGS || 'de,en,fr,es').split(',').map((l) => l.trim()).filter(Boolean))];
if (!langs.length || langs.some((lang) => !Object.hasOwn(LOCALES, lang))) {
  throw new Error('SHOT_LANGS must contain one or more of de,en,fr,es');
}

if (!fs.existsSync(root)) {
  console.log('Building the demo first …');
  execFileSync('flutter', ['build', 'web', '-t', 'lib/main_demo.dart', '--release', '-o', 'build/web-demo'], {
    cwd: 'app', stdio: 'inherit', env: { ...process.env, PATH: `${process.env.HOME}/flutter/bin:${process.env.PATH}` },
  });
}

const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.ttf': 'font/ttf', '.otf': 'font/otf', '.css': 'text/css', '.ico': 'image/x-icon' };
const server = http.createServer((req, res) => {
  let p = path.join(root, decodeURIComponent(new URL(req.url, 'http://x').pathname));
  if (!p.startsWith(root) || !fs.existsSync(p) || fs.statSync(p).isDirectory()) p = path.join(root, 'index.html');
  res.writeHead(200, { 'content-type': types[path.extname(p)] ?? 'application/octet-stream' });
  fs.createReadStream(p).pipe(res);
}).listen(0);
const base = `http://localhost:${server.address().port}`;

const PHONE = { width: 390, height: 844 };
const TABLET = { width: 1024, height: 768 };
const WALL = { width: 1280, height: 800 }; // the recommended wall resolution

/** Labels differ per language; the steps look them up here. */
const T = {
  de: { tomorrow: 'Morgen', drugstore: 'Drogerie', startShopping: 'Einkaufen gehen', addInStore: 'Hinzufügen', editList: 'Liste bearbeiten', grandma: 'Oma Ruth', newList: 'Neue Liste', name: 'Name', save: 'Speichern', search: 'Suchen oder hinzufügen', settings: 'Einstellungen', oldCode: 'Code für ein älteres Gerät erzeugen', deviceName: 'Gerätename', createCode: 'Code erzeugen', addMember: 'Mitglied hinzufügen', history: 'Verlauf', trolley: 'Im Wagen', household: 'Neue Familie anlegen', signIn: 'Anmelden oder Konto erstellen', enrol: 'Mit Code verbinden', papa: 'Thomas', daughter: 'Emma', wholemeal: /Vollkorn/, kitchenTablet: 'Küchen-Tablet', close: 'Schließen', shopping: 'Einkauf', kidShopping: 'Einkaufen', calendar: 'Kalender', week: 'Woche', newEvent: 'Neuer Termin', schedule: 'Stundenplan', scheduleNav: 'Schule', showMenu: 'Menü anzeigen', tasks: 'Aufgaben', meals: 'Essen', today: 'Heute', editSchool: 'Schule bearbeiten', region: 'Region', importHolidays: 'Ferien übernehmen', addMeal: 'Mahlzeit hinzufügen', pairFront: 'Gemeinsames Tablet verbinden', pairConnect: 'Gerät verbinden', pairCode: 'Code vom neuen Gerät', next: 'Weiter', inviteAdult: 'Erwachsene Person einladen', inviteName: 'Name', inviteCreate: 'Einladung erstellen', reminders: 'Erinnerungen', advanced: 'Erweitert', setPassword: 'Passwort festlegen', editTimetable: "Stundenplan bearbeiten", editorSchool: "Gemeinschaftsschule am Park", searchQuery: "mil", month: 'Monat' },
  en: { tomorrow: 'Tomorrow', drugstore: 'Pharmacy', startShopping: 'Go shopping', addInStore: 'Add', editList: 'Edit list', grandma: 'Grandma Ruth', newList: 'New list', name: 'Name', save: 'Save', search: 'Search or add', settings: 'Settings', oldCode: 'Create a code for an older device', deviceName: 'Device name', createCode: 'Create code', addMember: 'Add member', history: 'History', trolley: 'In the trolley', household: 'Start a new family', signIn: 'Sign in or create an account', enrol: 'Connect with a code', papa: 'David', daughter: 'Olivia', wholemeal: /Wholemeal/, kitchenTablet: 'Kitchen tablet', close: 'Close', shopping: 'Shopping', kidShopping: 'Shopping', calendar: 'Calendar', week: 'Week', newEvent: 'New event', schedule: 'Timetable', scheduleNav: 'School', showMenu: 'Show menu', tasks: 'Tasks', meals: 'Meals', today: 'Today', editSchool: 'Edit school', region: 'Region', importHolidays: 'Import school holidays', addMeal: 'Add meal', pairFront: 'Connect a shared tablet', pairConnect: 'Connect device', pairCode: 'Code from the new device', next: 'Next', inviteAdult: 'Invite an adult', inviteName: 'Name', inviteCreate: 'Create invitation', reminders: 'Reminders', advanced: 'Advanced', setPassword: 'Set password', editTimetable: "Edit timetable", editorSchool: "Parkside School", searchQuery: "mil", month: 'Month' },
  fr: { tomorrow: 'Demain', drugstore: 'Droguerie', startShopping: 'Aller faire les courses', addInStore: 'Ajouter', editList: 'Modifier la liste', grandma: "Mamie Ruth", newList: "Nouvelle liste", name: "Nom", save: "Enregistrer", search: "Rechercher ou ajouter", settings: "Paramètres", oldCode: "Créer un code pour un ancien appareil", deviceName: "Nom de l’appareil", createCode: "Créer un code", addMember: "Ajouter un membre", history: "Historique", trolley: "Dans le chariot", household: "Créer une nouvelle famille", signIn: "Se connecter ou créer un compte", papa: "Thomas", daughter: "Emma", wholemeal: /Complet/, kitchenTablet: "Tablette de cuisine", close: "Fermer", shopping: "Courses", kidShopping: "Courses", calendar: "Calendrier", week: "Semaine", newEvent: "Nouvel événement", schedule: "Emploi du temps", scheduleNav: 'École', showMenu: 'Afficher le menu', tasks: "Tâches", meals: "Repas", today: "Aujourd’hui", editSchool: "Modifier l’école", region: "Région", importHolidays: "Importer les vacances scolaires", addMeal: "Ajouter un repas", pairFront: "Connecter une tablette partagée", pairConnect: "Connecter un appareil", pairCode: "Code du nouvel appareil", next: "Suivant", inviteAdult: "Inviter un adulte", inviteName: "Prénom", inviteCreate: "Créer l’invitation", reminders: "Rappels", advanced: "Avancés", setPassword: "Définir un mot de passe" , enrol: "Connecter avec un code", editTimetable: "Modifier l’emploi du temps", editorSchool: "École du parc", searchQuery: "lai", month: 'Mois' },
  es: { tomorrow: 'Mañana', drugstore: 'Droguería', startShopping: 'Ir a comprar', addInStore: 'Añadir', editList: 'Editar lista', grandma: "Abuela Ruth", newList: "Nueva lista", name: "Nombre", save: "Guardar", search: "Buscar o añadir", settings: "Ajustes", oldCode: "Crear un código para un dispositivo antiguo", deviceName: "Nombre del dispositivo", createCode: "Crear código", addMember: "Añadir miembro", history: "Historial", trolley: "En el carrito", household: "Crear una familia nueva", signIn: "Iniciar sesión o crear una cuenta", papa: "David", daughter: "Olivia", wholemeal: /Integral/, kitchenTablet: "Tableta de la cocina", close: "Cerrar", shopping: "Compra", kidShopping: "Compra", calendar: "Calendario", week: "Semana", newEvent: "Nuevo evento", schedule: "Horario escolar", scheduleNav: 'Colegio', showMenu: 'Mostrar menú', tasks: "Tareas", meals: "Comidas", today: "Hoy", editSchool: "Editar colegio", region: "Región", importHolidays: "Importar vacaciones escolares", addMeal: "Añadir comida", pairFront: "Conecta una tableta compartida", pairConnect: "Conectar un dispositivo", pairCode: "Código del nuevo dispositivo", next: "Siguiente", inviteAdult: "Invitar a un adulto", inviteName: "Nombre", inviteCreate: "Crear invitación", reminders: "Recordatorios", advanced: "Avanzados", setPassword: "Establecer contraseña" , enrol: "Conectar con un código", editTimetable: "Editar horario", editorSchool: "Colegio del parque", searchQuery: "lec", month: 'Mes' },
};
// The timetable import (specs/24): the menu above the timetable and its scan sheet, and the
// names of the demo's kindergarten (the one the demo's stand-in sheet names, demo_scan.dart).
const SCHOOL_IMPORT = {
  de: { firstSchool: 'Grundschule Lindenhof', kindergarten: 'Kindergarten Sonnenblume', importAction: 'Einlesen…', importFromPhoto: 'Foto scannen' },
  en: { firstSchool: 'Hollybrook Primary', kindergarten: 'Sunflower Kindergarten', importAction: 'Read in…', importFromPhoto: 'Scan a photo' },
  fr: { firstSchool: 'École primaire du Linde', kindergarten: 'Maternelle des Tournesols', importAction: 'Importer…', importFromPhoto: 'Scanner une photo' },
  es: { firstSchool: 'Primaria del tilo', kindergarten: 'Escuela infantil Girasol', importAction: 'Importar…', importFromPhoto: 'Escanear una foto' },
};
for (const [lang, labels] of Object.entries(SCHOOL_IMPORT)) Object.assign(T[lang], labels);

// The groups of Einstellungen (the top page) and the rows inside them.
const SETTINGS_GROUPS = {
  de: { gPersonal: 'Persönlich', gNotifications: 'Benachrichtigungen', gFamily: 'Familie', gTasks: 'Aufgaben & Belohnungen', gRituals: 'Rituale', gDevices: 'Geräte', gAccount: 'Konto & Sicherheit', gHelp: 'Hilfe & Info', members: 'Mitglieder', familyProfile: 'Familienprofil', functions: 'Funktionen' },
  en: { gPersonal: 'Personal', gNotifications: 'Notifications', gFamily: 'Family', gTasks: 'Tasks & rewards', gRituals: 'Rituals', gDevices: 'Devices', gAccount: 'Account & security', gHelp: 'Help & about', members: 'Members', familyProfile: 'Family profile', functions: 'Functions' },
  fr: { gPersonal: 'Personnel', gNotifications: 'Notifications', gFamily: 'Famille', gTasks: 'Tâches et récompenses', gRituals: 'Rituels', gDevices: 'Appareils', gAccount: 'Compte et sécurité', gHelp: 'Aide et infos', members: 'Membres', familyProfile: 'Profil de la famille', functions: 'Fonctions' },
  es: { gPersonal: 'Personal', gNotifications: 'Notificaciones', gFamily: 'Familia', gTasks: 'Tareas y recompensas', gRituals: 'Rituales', gDevices: 'Dispositivos', gAccount: 'Cuenta y seguridad', gHelp: 'Ayuda e información', members: 'Miembros', familyProfile: 'Perfil de la familia', functions: 'Funciones' },
};
for (const [lang, labels] of Object.entries(SETTINGS_GROUPS)) Object.assign(T[lang], labels);
// The calendar bar's view menu (its tooltip), where the bar has no room for the view buttons.
const CALENDAR_VIEW = { de: 'Kalenderansicht', en: 'Calendar view', fr: 'Vue du calendrier', es: 'Vista del calendario' };
for (const [lang, chooseView] of Object.entries(CALENDAR_VIEW)) T[lang].chooseView = chooseView;
// The search page (/search): its field's hint, and a word the demo's data answers in each language
// (the pasta recipe and the shopping list's pasta).
const SEARCH = {
  de: { searchHint: 'Wonach suchst du?', searchWord: 'nudel' },
  en: { searchHint: 'What are you looking for?', searchWord: 'pasta' },
  fr: { searchHint: 'Que cherches-tu ?', searchWord: 'pâtes' },
  es: { searchHint: '¿Qué buscas?', searchWord: 'pasta' },
};
for (const [lang, labels] of Object.entries(SEARCH)) Object.assign(T[lang], labels);
// The warm meals of the meal plan: their editor shows the country's dishes (specs/07 "Starter meals").
const WARM_MEAL = { de: /Mittagessen|Abendessen/, en: /Lunch|Dinner/, fr: /Déjeuner|Dîner/, es: /Almuerzo|Cena/ };
for (const [lang, warmMeal] of Object.entries(WARM_MEAL)) T[lang].warmMeal = warmMeal;

async function open(page, scenario, route = '', query = '') {
  // still=1: nothing moves and Wusel's words are fixed, so every run gives the same picture.
  // A hash-only navigation can leave the previous modal open. Recreate the document
  // before reopening for dark mode, so its actions start from the underlying page.
  if (page.url() !== 'about:blank') await page.goto('about:blank');
  await page.goto(`${base}/?scenario=${scenario}&still=1${query ? `&${query}` : ''}${route ? `#${route}` : ''}`);
  await page.waitForSelector('flt-glass-pane', { state: 'attached', timeout: 90000 });
  await page.locator('flt-semantics-placeholder').evaluate((e) => e.click()).catch(() => {});
  await page.waitForSelector('flt-semantics', { state: 'attached', timeout: 30000 });
  await page.waitForTimeout(1500);
}
const settle = (page, ms = 700) => page.waitForTimeout(ms);
const press = async (page, name, opts = {}) => {
  await page.getByRole(opts.role ?? 'button', { name, exact: opts.exact ?? true }).first().click();
  await settle(page);
};
// A click on the semantics node itself: works for widgets scrolled out of view (Flutter
// performs the tap action), where a pointer click would miss.
const tapNode = async (page, role, name) => {
  await page.getByRole(role, { name, exact: true }).first().dispatchEvent('click');
  await settle(page);
};
// Adult navigation uses a bottom bar or wide-screen rail (the role depends on the
// Flutter version), and list tiles may have no button role: match by name in both roles,
// and by aria-label when the role is missing. A substring match tolerates a suffix such as "Tab 2 of 6",
// but it also matches cards that mention the name (the Today card "Warmes Essen … Einkaufsliste"),
// so an exact match always wins and the substring is only the fallback, on buttons and tabs.
const anyNamed = (page, name, exact) => page.getByRole('button', { name, exact }).or(page.getByRole('tab', { name, exact }))
  .or(page.locator(`flt-semantics[aria-label${exact ? '=' : '*='}"${name}"]`));
const tapAny = async (page, name, { exact = false } = {}) => {
  const target = (await anyNamed(page, name, true).count()) ? anyNamed(page, name, true) : anyNamed(page, name, exact);
  await target.first().dispatchEvent('click');
  await settle(page);
};
// A list chip of the shopping tab ("Drogerie · 2"): a ChoiceChip, whose role differs between Flutter versions.
const tapList = async (page, name) => {
  await page.getByRole('checkbox', { name }).or(page.getByRole('radio', { name })).or(page.getByRole('button', { name }))
    .or(page.locator(`flt-semantics[aria-label*="${name}"]`)).first().dispatchEvent('click');
  await settle(page);
};
// Settings open in the Basic view; shots of an Advanced row switch first. The segment's
// role differs between Flutter versions, so match it by name in each.
const showAdvanced = async (page, t) => {
  const name = t.advanced;
  await page.getByRole('button', { name, exact: true }).or(page.getByRole('radio', { name, exact: true }))
    .or(page.locator(`flt-semantics[aria-label="${name}"]`)).first().dispatchEvent('click');
  await settle(page);
};
// The timetable in the bar or rail: full name where it fits, short name ("Schule") on a phone.
const openSchedule = async (page, t) => {
  await tapAny(page, (await anyNamed(page, t.schedule, false).count()) ? t.schedule : t.scheduleNav);
};
// A school action: a button where the bar has room, an item of the ⋮ menu on a phone.
const schoolAction = async (page, t, name) => {
  const button = anyNamed(page, name, false);
  if (await button.count()) {
    await button.first().dispatchEvent('click');
  } else {
    await page.getByRole('button', { name: t.showMenu, exact: true }).first().dispatchEvent('click');
    await settle(page);
    await page.getByRole('menuitem', { name }).first().click();
  }
  await settle(page);
};
// Reading a timetable in: "Einlesen…" and its menu where the bar has room, the ⋮ menu on a phone.
const importVia = async (page, t, item) => {
  if (await anyNamed(page, t.importAction, true).count()) {
    await tapAny(page, t.importAction);
  } else {
    await page.getByRole('button', { name: t.showMenu, exact: true }).first().dispatchEvent('click');
    await settle(page);
  }
  await page.getByRole('menuitem', { name: item }).first().click();
  await settle(page, 1200);
};
// Opens a group of the Einstellungen top page by its title (a tile with a subtitle, so a substring).
const openGroup = (page, name) => tapAny(page, name, { exact: false });
// The calendar bar (CalendarToolbar) shows the views as buttons where it has room and
// in a menu where it has not, which depends on the viewport and the language. Choose the
// view in whichever the bar shows, then check that it is the selected one: a segment
// reports aria-current, a menu item aria-checked (read by opening the menu once more).
const chooseView = async (page, t, name) => {
  const segment = page.getByRole('banner').getByRole('button', { name, exact: true });
  const menu = page.getByRole('button', { name: t.chooseView, exact: true });
  await segment.or(menu).first().waitFor();
  if (await segment.count()) {
    await segment.first().dispatchEvent('click');
    await settle(page);
    const current = await segment.first().getAttribute('aria-current');
    if (current !== 'true') throw new Error(`calendar view "${name}" is not selected (aria-current=${current})`);
    return;
  }
  const item = page.getByRole('menuitemcheckbox', { name, exact: true });
  await menu.first().dispatchEvent('click');
  await settle(page);
  // A menu item's semantics node is not tappable on the web (no flt-tappable), so it
  // takes a real pointer click; the menu is on screen, unlike a scrolled-away widget.
  await item.first().click();
  await settle(page);
  await menu.first().dispatchEvent('click');
  await settle(page);
  const checked = await item.first().getAttribute('aria-checked');
  // Close it by choosing the view again, not with Escape: a key press switches Flutter to
  // keyboard focus highlights, which would ring the menu button in the picture.
  await item.first().click();
  await page.mouse.move(0, 0);
  await settle(page);
  if (checked !== 'true') throw new Error(`calendar view "${name}" is not selected (aria-checked=${checked})`);
  if (await item.count()) throw new Error('the calendar view menu is still open');
};
const scrollDown = async (page, px = 600) => {
  const vp = page.viewportSize();
  await page.mouse.move(vp.width / 2, vp.height * 0.6);
  await page.mouse.wheel(0, px);
  await settle(page);
};
// Scrolls until a control (a button, or any labelled node when `name` is a RegExp) is fully on screen.
// The semantics tree keeps nodes that are scrolled away, so the test is the box, not the presence.
// The wheel turns at `x` (the left edge by default); a page whose list is narrower than the
// window, such as the children's home on a tablet, needs it inside the list.
const scrollToButton = async (page, name, { exact = true, x = 4 } = {}) => {
  const vp = page.viewportSize();
  const target = page.getByRole('button', { name, exact }).first();
  const box = async () => target.boundingBox({ timeout: 2000 }).catch(() => null);
  for (let i = 0; i < 60; i++) {
    const b = await box();
    if (b && b.y >= 80 && b.y + b.height < vp.height * 0.85) break;
    await page.mouse.move(x, vp.height * 0.6);
    await page.mouse.wheel(0, b && b.y < 80 ? -300 : 500);
    await settle(page);
  }
};
// The kid home's tile is named by its whole text (title, balance, goal): match the start of it.
// The kid home's list is a centred column on a tablet: the wheel turns in its middle.
const scrollToTile = (page, title) => scrollToButton(page, new RegExp(`^${title.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}`), { exact: false, x: page.viewportSize().width / 2 });
// Scrolls until a heading is on screen, then brings it near the top. The semantics tree
// keeps nodes that are scrolled away, so the test is the heading's box, not its presence.
// The wheel turns at the left edge, where no control (a stepper, a time field) takes it,
// and the pointer stays there, so no control shows a hover.
const scrollToHeading = async (page, text, top = 90) => {
  const vp = page.viewportSize();
  const heading = page.getByText(text, { exact: true }).first();
  const box = async () => heading.boundingBox({ timeout: 2000 }).catch(() => null);
  const wheel = async (px) => { await page.mouse.move(4, vp.height * 0.6); await page.mouse.wheel(0, px); await settle(page); };
  for (let i = 0; i < 60; i++) {
    const b = await box();
    if (b && b.y >= 0 && b.y < vp.height * 0.8) break;
    await wheel(b && b.y < 0 ? -300 : 600);
  }
  // The wheel does not move the list by exactly its delta, so align in a few steps.
  for (let i = 0; i < 10; i++) {
    const b = await box();
    if (!b || Math.abs(b.y - top) < 30) break;
    await wheel(b.y - top);
  }
};
// Long lists build their semantics lazily: scroll in steps until the control is in the tree.
// `any` looks the way tapAny does (buttons, tabs and plain labels, as a substring), for a
// list tile without a button role.
const scrollUntil = async (page, name, { role = 'button', any = false } = {}) => {
  const loc = any ? anyNamed(page, name, false) : page.getByRole(role, { name, exact: true });
  for (let i = 0; i < 30 && !(await loc.count()); i++) await scrollDown(page, 600);
};
// The semantics layer turns any pointer press into a tap, so for a long press the
// pointer goes straight to Flutter's canvas.
const longPress = async (page, locator) => {
  const box = await locator.boundingBox();
  await page.addStyleTag({ content: 'flt-semantics, flt-semantics-container, flt-semantics-host { pointer-events: none !important; }' });
  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
  await page.mouse.down();
  await page.waitForTimeout(700);
  await page.mouse.up();
  await settle(page);
};

// The guided timetable setup (issue #388, specs/24 "The preview"): one step per screen. The demo's
// stand-in sheet (demo_scan.dart) is a kindergarten's week: arrival and pick-up as named rows, a
// snack break, two blocks marked "X", music (which the family has) and crafts (which it has not).
// Labels come from the ARB files (the loop above `only`, below), so the steps read the same in every language.
const SETUP_ROUTE = '/school/timetable-setup?child=p-son';
const typeInto = async (page, locator, text) => {
  // Focus the real editing element before inserting (see the setup-claim shot).
  await locator.click();
  await settle(page);
  await page.keyboard.insertText(text);
  await settle(page);
};
// The pointer off the buttons, so none of them is drawn as hovered.
const calm = async (page) => {
  await page.mouse.move(2, 2);
  await settle(page, 500);
};
// Step 1 for a kindergarten: "another school", named; the child comes from the route.
const setupWho = async (p, t) => {
  await tapAny(p, t.setupOtherSchool);
  await typeInto(p, p.getByRole('textbox', { name: t.setupNewSchoolName }), t.kindergarten);
};
// Step 2: the way in. Photo or PDF, then the sheet's file: the demo answers with its stand-in sheet.
const setupHow = async (p, t) => {
  await setupWho(p, t);
  await tapAny(p, t.next, { exact: true });
  await settle(p, 1000);
};
// Step 3: the proposed slots, read from the sheet.
const setupSlots = async (p, t) => {
  await setupHow(p, t);
  await tapAny(p, t.setupHowPhoto);
  await tapAny(p, t.scanFile);
  await settle(p, 1500);
};
// The first slot of the day, one screen: the named time "Ankunft".
const setupNamedSlot = async (p, t) => {
  await setupSlots(p, t);
  await tapAny(p, t.setupSlotsWalk);
  await settle(p, 1000);
};
// "Passt so": the whole day, every slot with its times.
const setupDay = async (p, t) => {
  await setupSlots(p, t);
  await tapAny(p, t.setupSlotsFine, { exact: true });
  await settle(p, 1000);
  await calm(p);
};
// The new subjects, one per screen: the sheet's "X" comes first.
const setupSubjectX = async (p, t) => {
  await setupDay(p, t);
  await tapAny(p, t.next, { exact: true });
  await settle(p, 1000);
  await calm(p);
};
// "Alle übernehmen" skips the remaining subject screens: the overview, the last step.
const setupOverview = async (p, t) => {
  await setupSubjectX(p, t);
  await tapAny(p, t.setupSubjectsAll);
  await settle(p, 1200);
  await calm(p);
};

/**
 * name: file name · scenario · viewport · steps(page, t)
 * Steps that fail log a warning and the shot is still taken, so one fragile step does
 * not lose the others.
 */
const shots = [
  { name: 'setup-server', scenario: 'server', viewport: PHONE },
  { name: 'setup-start', scenario: 'setup', viewport: PHONE },
  { name: 'setup-claim', scenario: 'setup', viewport: PHONE, route: '/setup/claim', steps: async (p, t) => {
    await p.getByRole('textbox', { name: t.claimKeyLabel, exact: true }).fill('example-setup-key');
    await p.getByRole('textbox', { name: t.fieldEmail, exact: true }).click();
    await settle(p);
    await p.keyboard.insertText('alex@example.org');
    await settle(p);
    await p.getByRole('textbox', { name: t.fieldEmail, exact: true }).blur();
    await p.mouse.move(0, 0);
    await settle(p);
  } },
  { name: 'setup-sign-in', scenario: 'setup', viewport: PHONE, steps: async (p, t) => press(p, t.signIn) },
  // The adult home opens on the calendar, so the shopping shots first press its nav destination.
  // The list opens in planning (the demo's mode store starts there, though the list has a
  // ticked item); the store shots press "Einkaufen gehen", which opens the trip page.
  { name: 'shopping-phone', scenario: 'adult', viewport: PHONE, steps: async (p, t) => tapAny(p, t.shopping, { exact: false }) },
  { name: 'shopping-store', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await tapAny(p, t.startShopping); } },
  { name: 'shopping-store-add', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await tapAny(p, t.startShopping); await press(p, t.addInStore); await p.mouse.move(0, 0); await settle(p); } },
  // The Drogerie list has no purchases yet in the demo, so the starter catalogue's tiles show.
  { name: 'shopping-starter', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await tapList(p, t.drugstore); } },
  { name: 'shopping-search', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await p.getByRole('textbox', { name: t.search }).fill(t.searchQuery); await settle(p); } },
  { name: 'shopping-new-list', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await tapNode(p, 'checkbox', t.newList); } },
  { name: 'shopping-laptop', scenario: 'adult', viewport: TABLET, steps: async (p, t) => tapAny(p, t.shopping, { exact: false }) },
  { name: 'shopping-edit-list', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await press(p, t.editList); await showAdvanced(p, t); } },
  // The item sheet: a tap on a plain row in planning; a long press on a tick row opens it in the trip.
  { name: 'shopping-item-sheet', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await tapAny(p, t.wholemeal, { exact: false }); } },
  // The tick rows (and so the long press on one) are the trip's.
  { name: 'shopping-edit-item', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await tapAny(p, t.startShopping); await longPress(p, p.getByRole('checkbox', { name: t.wholemeal }).first()); } },
  { name: 'shopping-trolley', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await tapAny(p, t.startShopping); await scrollDown(p, 1500); await tapAny(p, t.trolley, { exact: false }); await scrollDown(p, 3000); } },
  { name: 'shopping-history', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.shopping, { exact: false }); await press(p, t.history); await p.getByRole('button', { name: /14/ }).first().click().catch(() => {}); await settle(p); } },
  // Calendar, timetable, tasks, meals and household settings.
  { name: 'calendar-week', scenario: 'adult', viewport: TABLET, steps: async (p, t) => { await tapAny(p, t.calendar); await chooseView(p, t, t.week); } },
  { name: 'calendar-phone', scenario: 'adult', viewport: PHONE, steps: async (p, t) => tapAny(p, t.calendar) },
  // The month view (specs/05 "Views"): wide enough for the bar's view buttons. The demo has
  // the month's public holidays, a birthday and one stretch of Ferien (lib/demo/demo_holidays.dart).
  { name: 'calendar-month', scenario: 'adult', viewport: WALL, steps: async (p, t) => { await tapAny(p, t.calendar); await chooseView(p, t, t.month); } },
  { name: 'usual-week', scenario: 'adult', viewport: PHONE, route: '/settings/baselines', steps: async (p) => {
    // The last card is the adult's populated week; the first cards are the children.
    for (let i = 0; i < 3; i++) await scrollDown(p, 3000);
    await p.mouse.move(0, 0);
    await settle(p);
  } },
  // Neuer Termin opens its tiles first (specs/28); Ohne Vorlage opens the empty editor.
  { name: 'calendar-templates', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.calendar); await tapAny(p, t.newEvent); } },
  { name: 'calendar-editor', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.calendar); await tapAny(p, t.newEvent); await tapAny(p, t.blankEvent, { exact: false }); } },
  { name: 'school-week', scenario: 'adult', viewport: TABLET, steps: async (p, t) => tapAny(p, t.schedule, { exact: false }) },
  { name: 'school-editor', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await openSchedule(p, t); await schoolAction(p, t, t.editTimetable); await press(p, t.editorSchool); await p.mouse.move(2, 2); await settle(p, 1200); } },
  // The adult home opens on Today, the first destination.
  { name: 'today', scenario: 'adult', viewport: PHONE, steps: async (p, t) => tapAny(p, t.today) },
  { name: 'adult-navigation', scenario: 'adult', viewport: TABLET },
  // The school page's settings icon opens the school form; the region field opens the picker.
  { name: 'region-picker', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await openSchedule(p, t); await schoolAction(p, t, t.editSchool); await tapAny(p, t.region, { exact: false }); } },
  { name: 'holiday-import', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await openSchedule(p, t); await schoolAction(p, t, t.editSchool); await scrollUntil(p, t.importHolidays); await tapNode(p, 'button', t.importHolidays); } },
  // A family without a school (scenario noschool): the guided setup starts with the child and a school
  // that is new and still to be named (a kindergarten is a school of its own).
  { name: 'school-first', scenario: 'noschool', viewport: PHONE, route: SETUP_ROUTE, steps: async (p, t) => { await typeInto(p, p.getByRole('textbox', { name: t.setupNewSchoolName }), t.kindergarten); await p.mouse.move(2, 2); await settle(p); } },
  // Step 2, the way in, for a kindergarten that is not among the household's schools.
  { name: 'timetable-setup-how', scenario: 'adult', viewport: PHONE, route: SETUP_ROUTE, steps: setupHow },
  // "Read in…" above the timetable, then "Scan a photo": the sheet with its three choices.
  { name: 'timetable-scan', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await openSchedule(p, t); await importVia(p, t, t.importFromPhoto); } },
  // The photo's way through the guided setup, with the demo's stand-in sheet: the proposed slots, one
  // named time on its own screen, the whole day, a new subject (the sheet's "X"), the overview.
  { name: 'timetable-setup-slots', scenario: 'adult', viewport: PHONE, route: SETUP_ROUTE, steps: setupSlots },
  { name: 'timetable-setup-slot-named', scenario: 'adult', viewport: PHONE, route: SETUP_ROUTE, steps: setupNamedSlot },
  { name: 'timetable-setup-day', scenario: 'adult', viewport: PHONE, route: SETUP_ROUTE, steps: setupDay },
  { name: 'timetable-setup-subject-x', scenario: 'adult', viewport: PHONE, route: SETUP_ROUTE, steps: setupSubjectX },
  // The tablet is wide enough for each subject's name under its short name in the grid.
  { name: 'timetable-setup-overview', scenario: 'adult', viewport: TABLET, route: SETUP_ROUTE, steps: setupOverview },
  // The add action is a popup on each day: its name doubles the tooltip, so match it loosely,
  // then pick the first free warm meal, which opens the meal editor with the suggestions and
  // the country's dishes.
  { name: 'meals-suggest', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.meals); await press(p, t.addMeal, { exact: false }); await p.getByRole('menuitem', { name: t.warmMeal }).first().click(); await settle(p, 1200); } },
  { name: 'tasks-today', scenario: 'adult', viewport: TABLET, steps: async (p, t) => tapAny(p, t.tasks, { exact: false }) },
  { name: 'meals-week', scenario: 'adult', viewport: TABLET, steps: async (p, t) => tapAny(p, t.meals, { exact: false }) },
  { name: 'meals-shopping-preview', scenario: 'adult', viewport: PHONE, reopenForDark: true, steps: async (p, t) => {
    await tapAny(p, t.meals);
    await press(p, t.mealsFillShopping);
    await p.getByText(t.mealsPreviewTitle, { exact: true }).waitFor();
    await p.mouse.move(0, 0);
    await settle(p);
  } },
  { name: 'settings-tasks', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await press(p, t.settings); await openGroup(p, t.gTasks); } },
  { name: 'kid-who', scenario: 'kid', viewport: TABLET },
  // The daughter is under twelve: her simple view, where the list is the card at the end.
  { name: 'kid-shopping', scenario: 'kidshopping', viewport: TABLET, steps: async (p, t) => {
    await press(p, t.daughter);
    // The card ends a long page and enters the semantics tree only near the view: scroll
    // until it exists and on to the end, then press it where it is drawn (a click on the
    // node the moment it appears lands on the card above it).
    const card = p.getByRole('button', { name: t.kidShopping, exact: true });
    for (let i = 0; i < 20 && !(await card.count()); i++) await scrollDown(p, 600);
    await scrollDown(p, 1200);
    await settle(p, 1000);
    await card.first().click();
    await p.mouse.move(0, 0);
    await settle(p);
  } },
  // Her day after tomorrow's button: school, what to pack, her appointments, the meal.
  { name: 'kid-days', scenario: 'kid', viewport: TABLET, steps: async (p, t) => { await press(p, t.daughter); await press(p, new RegExp(`^${t.tomorrow},`)); await p.mouse.move(0, 0); await settle(p); } },
  // The tablet for everyone with nobody chosen: no Shopping tab while it is off for children.
  { name: 'tablet-nobody', scenario: 'tablet', viewport: TABLET },
  { name: 'wall-board', scenario: 'kiosk', viewport: WALL },
  // A tap on a young child's name: her simple view takes the wall.
  { name: 'wall-child', scenario: 'kiosk', viewport: WALL, steps: async (p, t) => { await press(p, new RegExp(`^${t.daughter},`)); await p.mouse.move(0, 0); await settle(p); } },
  // An older child's name opens the timetable: the daughter turns thirteen here.
  { name: 'wall-child-week', scenario: 'kiosk', viewport: WALL, query: 'daughterturns=13', steps: async (p, t) => press(p, new RegExp(`^${t.daughter},`)) },
  { name: 'wall-day', scenario: 'kiosk', viewport: WALL, steps: async (p) => { await p.getByRole('button', { name: /^(Mittwoch|Wednesday|mercredi|miércoles)/i }).first().click(); await settle(p); } },
  // The board has no avatars: open the footer's shopping list first, then tap the name in its bar.
  { name: 'wall-shopping', scenario: 'kiosk', viewport: WALL, steps: async (p, t) => { await p.getByRole('button', { name: t.shopping }).first().click(); await settle(p); await p.getByRole('button', { name: t.papa, exact: true }).last().click(); await settle(p); } },
  { name: 'search', scenario: 'adult', viewport: PHONE, route: '/search', steps: async (p, t) => { await p.getByLabel(t.searchHint, { exact: true }).fill(t.searchWord); await settle(p, 1500); } },
  { name: 'settings-phone', scenario: 'adult', viewport: PHONE, steps: async (p, t) => press(p, t.settings) },
  // The colours a personal phone is offered once on its first arrival at home (specs/20 "The first look"):
  // the sheet opens by itself, and it follows the browser's scheme like the page behind it.
  { name: 'first-look', scenario: 'adult', viewport: PHONE, query: 'firstlook=1' },
  // A member's page (Family, Members, the daughter's row) and the family profile, the latter in the Advanced view.
  { name: 'settings-member', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await press(p, t.settings); await openGroup(p, t.gFamily); await tapAny(p, t.members, { exact: false }); await scrollUntil(p, t.daughter, { any: true }); await tapAny(p, t.daughter, { exact: false }); } },
  { name: 'settings-family', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await press(p, t.settings); await showAdvanced(p, t); await openGroup(p, t.gFamily); await tapAny(p, t.familyProfile, { exact: false }); } },
  // The Familie group, scrolled to its Funktionen section (ADR-024): one switch per function.
  { name: 'settings-functions', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await press(p, t.settings); await openGroup(p, t.gFamily); await scrollToHeading(p, t.functions, 110); await p.mouse.move(0, 0); await settle(p); } },
  { name: 'settings-sign-in', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await press(p, t.settings); await showAdvanced(p, t); await openGroup(p, t.gAccount); await scrollUntil(p, t.setPassword); } },
  // A guardian's phone approves new devices (pair-approve); the code is the way for an older device.
  { name: 'settings-code', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await press(p, t.settings); await showAdvanced(p, t); await openGroup(p, t.gDevices); await scrollUntil(p, t.oldCode); await tapAny(p, t.oldCode); await p.getByRole('textbox', { name: t.deviceName }).fill(t.kitchenTablet); await press(p, t.createCode); } },
  { name: 'totp-recovery-warning', scenario: 'soloparent', viewport: PHONE, route: '/settings/account', reopenForDark: true, steps: async (p, t) => {
    const label = { de: 'Einschalten', en: 'Turn on', fr: 'Activer', es: 'Activar' };
    const lang = Object.keys(T).find((lang) => T[lang] === t);
    await scrollUntil(p, label[lang]);
    await press(p, label[lang]);
    const warning = { de: /Du hast als einziger Elternteil/, en: /You are the only parent/, fr: /Tu es le seul parent/, es: /Eres el único padre o madre/ };
    await p.getByText(warning[lang]).waitFor({ state: 'visible' });
  } },
  { name: 'new-family', scenario: 'newfamily', viewport: PHONE },
  // The choice of functions after H2, once on the phone that created the family (specs/20 "Choosing the functions").
  { name: 'functions-choice', scenario: 'adult', viewport: PHONE, query: 'functions=1' },
  // The new device's pairing screen, reached from the front door.
  { name: 'pair-device', scenario: 'setup', viewport: PHONE, steps: async (p, t) => press(p, t.pairFront) },
  // A guardian's phone: enter the code the new device shows, then review it before approving.
    // Opened at the pairing route (the Settings → Devices button is far down the list in English).
  { name: 'pair-approve', scenario: 'adult', viewport: PHONE, route: '/settings/devices/pair', steps: async (p, t) => { await p.getByRole('textbox', { name: t.pairCode }).fill('K7QM3XRP'); await press(p, t.next); } },
  // Inviting an adult: the name, then the result sheet with the code, QR code and share action.
  { name: 'invite-sheet', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await press(p, t.settings); await openGroup(p, t.gFamily); await tapAny(p, t.members, { exact: false }); await scrollUntil(p, t.inviteAdult); await tapAny(p, t.inviteAdult, { exact: false }); await p.getByRole('textbox', { name: t.inviteName }).fill(t.grandma); await press(p, t.inviteCreate); } },
  // Notifications have a group of their own on a person's phone (issue #390): this device's status row,
  // then one section per subject.
  { name: 'reminders', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await press(p, t.settings); await openGroup(p, t.gNotifications); } },
  // The offer a personal phone gets once on arrival at home while it has not been asked (&notifications=ask).
  { name: 'notifications-ask', scenario: 'adult', viewport: PHONE, query: 'notifications=ask', reopenForDark: true },
  // Siri and Shortcuts: the keys of the family, one in use and one not yet.
  { name: 'shortcuts', scenario: 'adult', viewport: PHONE, route: '/settings/shortcuts' },
  // A lighter day (specs/25–27). still=1 fixes Wusel's words. The Tischfrage and the
  // Wochenrückblick depend on the time of day, so no shot waits for them.
  // The daughter's day on the kid tablet: Wusel's greeting, her countdowns and her meal wish.
  { name: 'kid-today', scenario: 'kid', viewport: TABLET, steps: async (p, t) => press(p, t.daughter) },
  // The meal plan with the children's wishes above the week.
  { name: 'meals-wishes', scenario: 'adult', viewport: PHONE, steps: async (p, t) => tapAny(p, t.meals) },
  // The event editor's last fields: the picture, "looking forward" and the family tradition.
  { name: 'calendar-rituals', scenario: 'adult', viewport: PHONE, steps: async (p, t) => {
    await tapAny(p, t.calendar); await tapAny(p, t.newEvent); await tapAny(p, t.blankEvent, { exact: false });
    await scrollUntil(p, t.tradition, { any: true }); await tapAny(p, t.tradition, { exact: false });
    await scrollDown(p, 3000); await p.mouse.move(386, 840); await settle(p);
  } },
  // The full-screen picture chooser behind the row's "Mehr" (issue #318): the family's own
  // pictures, then every picture by group. The tile is tapped through its semantics node (by its
  // tooltip, "Alle Bilder"), so it need not be scrolled into view.
  { name: 'calendar-pictures', scenario: 'adult', viewport: PHONE, steps: async (p, t) => {
    await tapAny(p, t.calendar); await tapAny(p, t.newEvent); await tapAny(p, t.blankEvent, { exact: false });
    // The row sits below the editor's first screen: scroll until its More tile is in the tree.
    await scrollUntil(p, t.allPictures, { any: true });
    await tapAny(p, t.allPictures); await p.mouse.move(0, 0); await settle(p);
  } },
  // Kalender → Neue Tradition: the six starters and the family's own.
  { name: 'calendar-tradition', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.calendar); await tapAny(p, t.newEvent); await tapAny(p, t.newTradition, { exact: false }); } },
  // Further down the kid's day: her meal wish card.
  { name: 'kid-wish', scenario: 'kid', viewport: TABLET, steps: async (p, t) => {
    await press(p, t.daughter);
    // The wish is near the end of the day. Scroll inside the tablet's content;
    // the card merges its title into its semantics and has no separate text heading.
    for (let i = 0; i < 3; i++) await scrollDown(p, 3000);
    await p.mouse.move(0, 0);
    await settle(p);
  } },
  // The Rituals group of the Einstellungen, Advanced: the table question and its times.
  { name: 'settings-rituals', scenario: 'adult', viewport: PHONE, steps: async (p, t) => {
    await press(p, t.settings); await showAdvanced(p, t); await openGroup(p, t.gRituals);
  } },
  // The Personal group: Wusel and the outfit picker.
  { name: 'settings-wusel', scenario: 'adult', viewport: PHONE, steps: async (p, t) => {
    await press(p, t.settings); await showAdvanced(p, t); await openGroup(p, t.gPersonal);
  } },
  // Trips (specs/30): the demo family's Sardinia holiday is fixed and starts in twelve days; the Skiwoche
  // is planned, three ideas wait. Pushed pages open by their route, like the settings pages above.
  { name: 'trips-list', scenario: 'adult', viewport: PHONE, route: '/trips' },
  // The trip page opens on its Plan tab; the packing list is the second tab.
  { name: 'trip-plan', scenario: 'adult', viewport: PHONE, route: '/trips/trip-sardinia' },
  { name: 'trip-packing', scenario: 'adult', viewport: PHONE, route: '/trips/trip-sardinia', steps: async (p, t) => { await tapAny(p, t.tripTabPack); await p.mouse.move(0, 0); await settle(p); } },
  // The comparison scrolls to the section of the kind in the route: the stays, with a tick bar underneath.
  { name: 'trip-compare', scenario: 'adult', viewport: PHONE, route: '/trips/trip-sardinia/compare?kind=stay', steps: async (p) => { await p.mouse.move(0, 0); await settle(p, 1200); } },
  { name: 'trip-compare-wide', scenario: 'adult', viewport: TABLET, route: '/trips/trip-sardinia/compare?kind=stay', steps: async (p) => { await p.mouse.move(0, 0); await settle(p, 1200); } },
  // Without a kind the page starts at the top: the kept combinations come first.
  { name: 'trip-combinations', scenario: 'adult', viewport: PHONE, route: '/trips/trip-sardinia/compare', steps: async (p) => { await p.mouse.move(0, 0); await settle(p, 1200); } },
  { name: 'trip-windows', scenario: 'adult', viewport: PHONE, route: '/trips/windows' },
  // Wohin? asks for the window itself: the next school holidays the demo proposes.
  { name: 'trip-discover', scenario: 'adult', viewport: PHONE, route: '/trips/discover', steps: async (p) => { await settle(p, 2500); } },
  // Today: the adult home's first destination, with the card of the fixed trip.
  // The card sits below the first steps card: scroll until its "still to do" label is near the top.
  { name: 'today-trip', scenario: 'adult', viewport: PHONE, steps: async (p, t) => { await tapAny(p, t.today); await scrollToHeading(p, t.tripTodayTodos, 200); await p.mouse.move(0, 0); await settle(p); } },
  { name: 'settings-services', scenario: 'adult', viewport: PHONE, route: '/settings/services' },
  // Pocket money (specs/31): the demo switches the module on with `pocketmoney=on`. The daughter (nine, so
  // her simple view) has asked for 12 and saves for a Lego set; the son saves for a football.
  { name: 'pocket-money-list', scenario: 'adult', viewport: PHONE, query: 'pocketmoney=on', route: '/pocket-money' },
  { name: 'pocket-money-account', scenario: 'adult', viewport: PHONE, query: 'pocketmoney=on', route: '/pocket-money/child/p-daughter' },
  // The regular amount's form opens from its button further down the account.
  { name: 'pocket-money-rule', scenario: 'adult', viewport: PHONE, query: 'pocketmoney=on', route: '/pocket-money/child/p-daughter', steps: async (p, t) => { await tapAny(p, t.moneyRuleChange, { exact: true }); await p.mouse.move(0, 0); await settle(p); } },
  { name: 'pocket-money-book', scenario: 'adult', viewport: PHONE, query: 'pocketmoney=on', route: '/pocket-money/child/p-daughter', steps: async (p, t) => { await tapAny(p, t.moneyBook, { exact: true }); await p.mouse.move(0, 0); await settle(p); } },
  { name: 'pocket-money-goal', scenario: 'adult', viewport: PHONE, query: 'pocketmoney=on', route: '/pocket-money/child/p-daughter', steps: async (p, t) => { await tapAny(p, t.moneyGoalChange, { exact: true }); await p.mouse.move(0, 0); await settle(p); } },
  // Today holds the card of the daughter's request; Decide opens the request with Pay out and Decline.
  { name: 'pocket-money-request', scenario: 'adult', viewport: PHONE, query: 'pocketmoney=on', steps: async (p, t) => { await tapAny(p, t.today); await scrollToButton(p, t.moneyDecide); await p.mouse.move(0, 0); await settle(p); } },
  { name: 'pocket-money-decide', scenario: 'adult', viewport: PHONE, query: 'pocketmoney=on', steps: async (p, t) => { await tapAny(p, t.today); await scrollToButton(p, t.moneyDecide); await tapAny(p, t.moneyDecide, { exact: true }); await p.mouse.move(0, 0); await settle(p); } },
  // The children's shared tablet: the daughter taps her name; her tile sits at the end of the simple view.
  { name: 'pocket-money-kid-simple', scenario: 'kid', viewport: TABLET, query: 'pocketmoney=on', steps: async (p, t) => { await press(p, t.daughter); await scrollToTile(p, t.moneyMine); await p.mouse.move(0, 0); await settle(p); } },
  // Thirteen, she has the regular children's home ("Mein Tag") with the same tile.
  { name: 'pocket-money-kid', scenario: 'kid', viewport: TABLET, query: 'pocketmoney=on&daughterturns=13', steps: async (p, t) => { await press(p, t.daughter); await scrollToTile(p, t.moneyMine); await p.mouse.move(0, 0); await settle(p); } },
  { name: 'pocket-money-settings', scenario: 'adult', viewport: PHONE, query: 'pocketmoney=on', route: '/settings/pocket-money' },
  // Photos (specs/32): the demo switches the module on with `photos=on`, with a painted library, memories
  // for today and a trip the family is just back from (Ticino). The wall's slideshow is up at once with `slideshow=1`.
  { name: 'photos-settings', scenario: 'adult', viewport: PHONE, query: 'photos=on', route: '/settings/photos' },
  // The memories card sits on Today, below the first cards: scroll until its title is near the top.
  { name: 'photos-memories', scenario: 'adult', viewport: PHONE, query: 'photos=on', steps: async (p, t) => { await tapAny(p, t.today); await scrollToHeading(p, t.photosMemories, 200); await p.mouse.move(0, 0); await settle(p); } },
  // The trip page's Photos section sits below the plan: scroll until its heading is near the top.
  { name: 'photos-trip', scenario: 'adult', viewport: PHONE, query: 'photos=on', route: '/trips/trip-ticino', steps: async (p, t) => { await scrollToHeading(p, t.photosName, 200); await p.mouse.move(0, 0); await settle(p, 1200); } },
  { name: 'photos-wall', scenario: 'kiosk', viewport: WALL, query: 'photos=on&slideshow=1', steps: async (p) => { await settle(p, 1500); } },
];

// Capture these additional phone views only when explicitly requested.
const storeShots = [
  // Pin weekdays with a pictured event and the child's school day in the sample family.
  { name: 'today-event', scenario: 'adult', viewport: PHONE, fixedTime: '2026-11-27T09:00:00+01:00', steps: async (p, t) => {
    await tapAny(p, t.today);
    await scrollToHeading(p, t.todayAgendaTitle, 76);
    await p.getByText(t.todayAgendaTitle, { exact: true }).first().waitFor({ state: 'visible' });
    await p.mouse.move(0, 0);
    await settle(p);
  } },
  { name: 'calendar-picture', scenario: 'adult', viewport: PHONE, steps: async (p, t) => {
    await tapAny(p, t.calendar);
    await tapAny(p, t.newEvent);
    await tapAny(p, t.blankEvent, { exact: false });
    const title = p.getByRole('textbox', { name: t.eventTitleLabel });
    await title.fill(t.pictureTitle);
    await title.press('Tab');
    await p.mouse.move(0, 0);
    await settle(p);
  } },
  { name: 'kid-school-day-phone', scenario: 'kid', viewport: PHONE, fixedTime: '2026-11-25T09:00:00+01:00', steps: async (p, t) => {
    await press(p, t.daughter);
    await press(p, new RegExp(`^${t.kidSimpleTomorrow},`));
    await p.mouse.move(0, 0);
    await settle(p);
  } },
];
// Use the app’s localized labels when driving the trip and store captures.
for (const lang of Object.keys(T)) {
  const arb = JSON.parse(fs.readFileSync(`app/l10n/app_${lang}.arb`, 'utf8'));
  T[lang].tripTabPack = arb.tripPageTabPack;
  T[lang].tripTodayTodos = arb.tripTodayTodos;
  T[lang].todayAgendaTitle = arb.todayAgendaTitle;
  T[lang].eventTitleLabel = arb.eventTitleLabel;
  T[lang].allPictures = arb.eventIconMoreTooltip;
  T[lang].kidSimpleTomorrow = arb.kidSimpleTomorrow;
  T[lang].pictureTitle = { de: 'Kino mit Emma', en: 'Cinema with Olivia', fr: 'Cinéma avec Emma', es: 'Cine con Olivia' }[lang];
}
// The pocket money shots tap the app's own words.
for (const lang of Object.keys(T)) {
  const arb = JSON.parse(fs.readFileSync(`app/l10n/app_${lang}.arb`, 'utf8'));
  T[lang].moneyBook = arb.pocketMoneyBook;
  T[lang].moneyRuleChange = arb.pocketMoneyRuleChange;
  T[lang].moneyGoalChange = arb.pocketMoneyGoalChange;
  T[lang].moneyDecide = arb.pocketMoneyNoticeDecide;
  T[lang].moneyMine = arb.pocketMoneyMine;
}
// The photos shots look for the app's own words.
for (const lang of Object.keys(T)) {
  const arb = JSON.parse(fs.readFileSync(`app/l10n/app_${lang}.arb`, 'utf8'));
  T[lang].photosMemories = arb.photosMemories;
  T[lang].photosName = arb.modulePhotosName;
}
const RITUALS = {
  de: { tradition: 'Familientradition', newTradition: 'Neue Tradition', wishTitle: 'Dein Wunschessen', blankEvent: 'Ohne Vorlage' },
  en: { tradition: 'Family tradition', newTradition: 'New tradition', wishTitle: 'Your meal wish', blankEvent: 'Start blank' },
  fr: { tradition: 'Tradition familiale', newTradition: 'Nouvelle tradition', wishTitle: 'Ton repas préféré', blankEvent: 'Sans modèle' },
  es: { tradition: 'Tradición familiar', newTradition: 'Nueva tradición', wishTitle: 'Tu comida favorita', blankEvent: 'Sin plantilla' },
};
for (const [lang, labels] of Object.entries(RITUALS)) Object.assign(T[lang], labels);

// Labels the steps look up in the ARB files, per language: the guided timetable setup's buttons and
// titles (no placeholders), and the one with a placeholder ("Auf dem Blatt: „X“") filled in.
for (const lang of langs) {
  const l10n = JSON.parse(fs.readFileSync(`app/l10n/app_${lang}.arb`, 'utf8'));
  Object.assign(T[lang], {
    claimKeyLabel: l10n.claimKeyLabel,
    fieldEmail: l10n.fieldEmail,
    mealsFillShopping: l10n.mealsFillShopping,
    mealsPreviewTitle: l10n.mealsPreviewTitle,
    setupOtherSchool: l10n.schoolSetupOtherSchool,
    setupNewSchoolName: l10n.schoolSetupNewSchoolName,
    setupHowPhoto: l10n.schoolSetupHowPhoto,
    scanFile: l10n.schoolScanFile,
    setupSlotsWalk: l10n.schoolSetupSlotsWalk,
    setupSlotsFine: l10n.schoolSetupSlotsFine,
    setupSubjectsAll: l10n.schoolSetupSubjectsAll,
  });
}

const only = process.argv.slice(2);
const SHOT_TIMEOUT = 120_000;
// Software GL: headless Chromium has no GPU here, and CanvasKit needs WebGL.
const browser = await chromium.launch({
  args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
let failed = 0;
for (const lang of langs) {
  fs.mkdirSync(path.join(out, lang), { recursive: true });
  for (const shot of only.length ? [...shots, ...storeShots] : shots) {
    if (only.length && !only.includes(shot.name)) continue;
    const ctx = await browser.newContext({
      viewport: shot.viewport, deviceScaleFactor: 2, locale: LOCALES[lang],
      colorScheme: 'light', timezoneId: 'Europe/Berlin',
    });
    const page = await ctx.newPage();
    if (shot.fixedTime) await page.clock.setFixedTime(new Date(shot.fixedTime));
    try {
      await open(page, shot.scenario, shot.route, shot.query);
      if (shot.steps) await shot.steps(page, T[lang]);
    } catch (e) {
      failed++;
      console.warn(`! ${lang}/${shot.name}: ${e.message}`);
    }
    // Software-rendered wall shots (2x, SwiftShader) can exceed Playwright's 30 s default
    // on a busy shared runner; the capture itself is not a failure signal.
    await page.screenshot({ path: path.join(out, lang, `${shot.name}.png`), timeout: SHOT_TIMEOUT });
    // The app follows the browser's scheme live, so the same state is shot again in dark.
    await page.emulateMedia({ colorScheme: 'dark' });
    // Modal sheets capture their opening theme. Reopen these after the scheme change.
    if (shot.reopenForDark) {
      await open(page, shot.scenario, shot.route, shot.query);
      if (shot.steps) await shot.steps(page, T[lang]);
    }
    await settle(page, 1000);
    await page.screenshot({ path: path.join(out, lang, `${shot.name}-dark.png`), timeout: SHOT_TIMEOUT });
    console.log(`${lang}/${shot.name}`);
    await ctx.close();
  }
}
await browser.close();
server.close();
if (failed) {
  console.warn(`${failed} step(s) failed — check the images above.`);
  // A failed step must never look like a successful screenshot export.
  process.exitCode = 1;
}
