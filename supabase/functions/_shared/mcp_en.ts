// English wording of the MCP summaries (mcp_family.ts). Keys mirror mcp_de.ts; the McpMessages type
// makes a missing or extra key a compile error. Category names follow the app (app_en.arb).
import type { McpMessages } from "./mcp_family.ts";

const points = (n: number) => (n === 1 ? "1 point" : `${n} points`);

// "Thu, 15 Oct": the parts come from Intl, the pattern is ours. ICU's own en-GB pattern
// changed between releases (newer ICU drops the comma, as Deno 2.9 does), and an assistant's
// summary should not change with the runtime.
const dayParts = new Intl.DateTimeFormat("en-GB", {
  weekday: "short",
  day: "numeric",
  month: "short",
  timeZone: "UTC",
});

export const MCP_EN: McpMessages = {
  day: (date) => {
    const parts = dayParts.formatToParts(new Date(`${date}T12:00:00Z`));
    const part = (type: Intl.DateTimeFormatPartTypes) =>
      parts.find((p) => p.type === type)?.value ?? "";
    return `${part("weekday")}, ${part("day")} ${part("month")}`;
  },
  noAppointments: "nothing on",
  tasks: "Tasks",
  anyone: "anyone",
  taskStatus: {
    open: "open",
    done: "done",
    verified: "confirmed",
    skipped: "skipped",
    expired: "expired",
  },
  points,
  due: (date) => `due ${date}`,
  noTasks: "No tasks.",
  noMeals: "No meals planned.",
  guests: (n) => (n === 1 ? "+1 guest" : `+${n} guests`),
  shopping: (
    list,
    n,
  ) => (n === 0 ? `${list}: nothing open.` : `${list}: ${n} open`),
  noList: "No shopping list yet: it is made with the first item.",
  category: {
    produce: "Fruit & vegetables",
    bakery: "Bread & bakery",
    dairy: "Dairy & cheese",
    meat_fish: "Meat & fish",
    pantry: "Pantry",
    snacks: "Snacks",
    frozen: "Frozen",
    drinks: "Drinks",
    household: "Household",
    other: "Other",
    care: "Body care",
    baby: "Baby & kids",
    cleaning: "Cleaning",
    health: "Health",
    tools: "Tools",
    screws: "Screws & fixings",
    electrical: "Electrical",
    garden: "Garden",
  },
  balance: (name, n) => `${name} has ${points(n)}.`,
  ledgerReason: {
    task: "task",
    redemption: "reward",
    adjustment: "correction",
    badge: "badge",
    bonus: "bonus",
  },
  streak: (title, n) => `${title}: ${n} in a row`,
  recipes: (n) => (n === 1 ? "1 recipe:" : `${n} recipes:`),
  noRecipe: (query) => `No recipe matches “${query}”.`,
  lessonStatus: {
    cancelled: "cancelled",
    substituted: "substitute",
    room_change: "room change",
    extra: "extra",
  },
  weekend: "weekend",
  schoolFree: (holiday) => (holiday ? `no school (${holiday})` : "no school"),
  baseline: "usually",
  nobodyAway: "everyone as usual",
  week: (from) => `Week from ${from}`,
  switchedOff:
    "Siri and assistants are switched off for this family: WuselWall answers no assistant. A parent can switch them on again in WuselWall under Settings → Family → Functions.",
  windowInvalid:
    "Please give a range of at most 62 days, starting no more than 7 days ago, from not after to, as YYYY-MM-DD.",
  memberRequired: "Please name a child (member).",
  dateInvalid: (key, value) =>
    `${key} must be a date as YYYY-MM-DD, not ${value}.`,
  notText: (key) => `${key} must be text.`,
  statusInvalid: "status is open, done or all.",
  queryRequired: "Please say what to look for (query).",
  proposed: (name, n) =>
    `Proposal stored: ${name}'s timetable, ${
      n === 1 ? "1 lesson" : `${n} lessons`
    }. A parent reviews it in WuselWall under Timetable and applies or discards it.`,
  proposeInvalid:
    "The proposal has an invalid format: each entry of lessons needs day, period (or starts and ends) and subject, at most 200 entries.",
  proposeLimit:
    "Five proposals are already waiting. Please have them reviewed or discarded in WuselWall first.",
  proposeUnavailable: "This server does not take proposals yet.",
  lessonsRequired: "lessons is missing or empty.",
};
