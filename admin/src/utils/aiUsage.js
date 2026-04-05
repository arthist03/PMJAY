const USER_DAILY_LIMIT = 100000;
const ADMIN_DAILY_LIMIT = 100000;
const USAGE_TIMEZONE = "Asia/Kolkata";

export const getTodayKey = () => {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: USAGE_TIMEZONE,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(new Date());

  const read = (type) => parts.find((p) => p.type === type)?.value ?? "00";
  return `${read("year")}-${read("month")}-${read("day")}`;
};

const asSafeNumber = (...values) => {
  for (const value of values) {
    const num = Number(value);
    if (Number.isFinite(num) && num >= 0) return num;
  }
  return 0;
};

const getPathValue = (obj, path) => {
  if (!obj || !path) return undefined;

  // Supports flattened Firestore keys like "aiUsage.daily.2026-03-22.requests".
  if (Object.prototype.hasOwnProperty.call(obj, path)) {
    return obj[path];
  }

  const segments = path.split(".");
  let current = obj;
  for (const segment of segments) {
    if (current == null || typeof current !== "object") return undefined;
    if (!Object.prototype.hasOwnProperty.call(current, segment))
      return undefined;
    current = current[segment];
  }
  return current;
};

const getDailyMetric = (user, dayKey, metric) => {
  return asSafeNumber(
    getPathValue(user, `aiUsage.daily.${dayKey}.${metric}`),
    user?.[`aiUsage.daily.${dayKey}.${metric}`],
  );
};

const getAvailableDayKeys = (user) => {
  const keys = new Set();

  const nestedDaily = getPathValue(user, "aiUsage.daily");
  if (nestedDaily && typeof nestedDaily === "object") {
    Object.keys(nestedDaily).forEach((k) => keys.add(k));
  }

  Object.keys(user || {}).forEach((field) => {
    const m = field.match(/^aiUsage\.daily\.(\d{4}-\d{2}-\d{2})\./);
    if (m?.[1]) keys.add(m[1]);
  });

  return [...keys].sort();
};

export const getAiDailyLimit = (user) => {
  const role = user?.role;
  let base;
  if (user?.aiLimit !== undefined && typeof user?.aiLimit === 'number' && user.aiLimit >= 0) {
    base = user.aiLimit;
    if (base < 1000) base = 100000;
  } else {
    base = role === "admin" || role === "super_admin"
      ? ADMIN_DAILY_LIMIT
      : USER_DAILY_LIMIT;
  }

  const todayKey = getTodayKey();
  const bonus = asSafeNumber(
    getPathValue(user, `aiUsage.daily.${todayKey}.bonusRequests`),
    user?.[`aiUsage.daily.${todayKey}.bonusRequests`],
  );
  return base + bonus;
};

export const getAiUsedForDate = (user, dateKey = getTodayKey()) => {
  return getDailyMetric(user, dateKey, "requests");
};

export const getAiTotalTokensUsed = (user) => {
  const raw = getPathValue(user, "aiUsage.totalTokens") ?? user?.aiTokensTotal;
  const aggregate = asSafeNumber(raw);

  // Prefer the aggregate counter when the field actually exists in Firestore.
  if (raw !== undefined && raw !== null && aggregate >= 0) {
    // Cross‑check with daily sum – return the larger to avoid under‑reporting.
    const keys = getAvailableDayKeys(user);
    const dailySum = keys.reduce(
      (acc, key) => acc + getDailyMetric(user, key, "tokens"),
      0,
    );
    return Math.max(aggregate, dailySum);
  }

  const keys = getAvailableDayKeys(user);
  return keys.reduce(
    (acc, key) => acc + getDailyMetric(user, key, "tokens"),
    0,
  );
};

export const getAiTotalRequestsUsed = (user) => {
  const raw = getPathValue(user, "aiUsage.totalRequests") ?? user?.aiRequestCount;
  const aggregate = asSafeNumber(raw);

  if (raw !== undefined && raw !== null && aggregate >= 0) {
    const keys = getAvailableDayKeys(user);
    const dailySum = keys.reduce(
      (acc, key) => acc + getDailyMetric(user, key, "requests"),
      0,
    );
    return Math.max(aggregate, dailySum);
  }

  const keys = getAvailableDayKeys(user);
  return keys.reduce(
    (acc, key) => acc + getDailyMetric(user, key, "requests"),
    0,
  );
};

export const getAiUsageSummary = (user, dateKey = getTodayKey()) => {
  const todayUsed = getDailyMetric(user, dateKey, "requests");
  const todayTokensUsed = getDailyMetric(user, dateKey, "tokens");

  const totalTokensUsed = getAiTotalTokensUsed(user);
  const totalRequestsUsed = getAiTotalRequestsUsed(user);
  const promptTokensUsed = asSafeNumber(
    getPathValue(user, "aiUsage.promptTokens"),
    user?.aiPromptTokens,
  );
  const completionTokensUsed = asSafeNumber(
    getPathValue(user, "aiUsage.completionTokens"),
    user?.aiCompletionTokens,
  );
  const smartSearchRequests = asSafeNumber(
    getPathValue(user, "aiUsage.smartSearchRequests"),
    user?.aiSmartSearchCount,
  );
  const ocrRequests = asSafeNumber(
    getPathValue(user, "aiUsage.ocrRequests"),
    user?.aiOcrCount,
  );
  const lastUsedAt =
    getPathValue(user, "aiUsage.lastUsedAt") ?? user?.aiLastUsedAt ?? null;
  const dailyLimit = getAiDailyLimit(user);
  const remaining = Math.max(0, dailyLimit - todayTokensUsed);
  const resetCount = asSafeNumber(
    getPathValue(user, "aiUsage.resetCount"),
    user?.aiResetCount,
  );

  return {
    todayUsed,
    todayTokensUsed,
    totalTokensUsed,
    totalRequestsUsed,
    promptTokensUsed,
    completionTokensUsed,
    smartSearchRequests,
    ocrRequests,
    lastUsedAt,
    dailyLimit,
    remaining,
    resetCount,
  };
};
