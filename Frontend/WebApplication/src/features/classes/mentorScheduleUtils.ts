export interface MentorScheduleLesson {
  lessonId?: number | string;
  classId: number | string;
  courseId?: string;
  lessonContent?: string;
  date: string;
  location?: string;
  shift?: string | null;
  isTheory?: boolean;
  isNight?: boolean;
}

export interface MentorClassSummary {
  classId?: number | string;
  mentorId?: number | string;
  courseId?: string;
  isTheoryClass?: boolean;
  status?: boolean;
}

export type ScheduleRowBucket = 'morning' | 'afternoon' | 'theory';

const ISO_DATE_PREFIX_REGEX = /^(\d{4})-(\d{2})-(\d{2})/;

/**
 * Formats a Date object as local calendar YYYY-MM-DD without UTC conversion,
 * preventing off-by-one shifts in UTC+07:00 (Asia/Ho_Chi_Minh).
 */
export function formatLocalDateYMD(date: Date): string {
  const year = date.getFullYear().toString().padStart(4, '0');
  const month = (date.getMonth() + 1).toString().padStart(2, '0');
  const day = date.getDate().toString().padStart(2, '0');
  return `${year}-${month}-${day}`;
}

/**
 * Formats a Date object as DD/MM for calendar column headers.
 */
export function formatShortDayMonth(date: Date): string {
  const day = date.getDate().toString().padStart(2, '0');
  const month = (date.getMonth() + 1).toString().padStart(2, '0');
  return `${day}/${month}`;
}

/**
 * Extracts a strict calendar YYYY-MM-DD prefix from an API date string
 * (e.g. "2026-11-29T00:00:00" -> "2026-11-29") without UTC drift.
 */
export function extractCalendarYMD(rawDate?: string | null): string | null {
  if (typeof rawDate !== 'string') return null;
  const match = ISO_DATE_PREFIX_REGEX.exec(rawDate.trim());
  if (!match) return null;

  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  const check = new Date(Date.UTC(year, month - 1, day));
  if (
    check.getUTCFullYear() !== year ||
    check.getUTCMonth() !== month - 1 ||
    check.getUTCDate() !== day
  ) {
    return null;
  }

  return `${match[1]}-${match[2]}-${match[3]}`;
}

/**
 * Computes Monday (00:00 local) of Week 1 for a given year.
 */
export function getWeek1Monday(year: number): Date {
  const jan1 = new Date(year, 0, 1);
  const offsetToMonday = (jan1.getDay() + 6) % 7;
  return new Date(year, 0, 1 - offsetToMonday);
}

/**
 * Computes Monday..Sunday bounds for a 1-based week number in a given year.
 */
export function getWeekBounds(
  year: number,
  weekNumber: number
): {
  startDate: Date;
  endDate: Date;
  startYmd: string;
  endYmd: string;
} {
  const week1Monday = getWeek1Monday(year);
  const startDate = new Date(
    week1Monday.getFullYear(),
    week1Monday.getMonth(),
    week1Monday.getDate() + (weekNumber - 1) * 7
  );
  const endDate = new Date(
    startDate.getFullYear(),
    startDate.getMonth(),
    startDate.getDate() + 6
  );

  return {
    startDate,
    endDate,
    startYmd: formatLocalDateYMD(startDate),
    endYmd: formatLocalDateYMD(endDate),
  };
}

/**
 * Returns the 1-based week number for a given local date, aligned with getWeekBounds.
 */
export function getWeekNumberForDate(date: Date): number {
  const year = date.getFullYear();
  const week1Monday = getWeek1Monday(year);
  const localMidnight = new Date(year, date.getMonth(), date.getDate());
  const diffDays = Math.round(
    (localMidnight.getTime() - week1Monday.getTime()) / 86_400_000
  );
  return Math.max(1, Math.min(53, Math.floor(diffDays / 7) + 1));
}

/**
 * Returns true if `lessonDateRaw` falls within [weekStartYmd, weekEndYmd] inclusive.
 */
export function isDateWithinWeek(
  lessonDateRaw: string,
  weekStartYmd: string,
  weekEndYmd: string
): boolean {
  const ymd = extractCalendarYMD(lessonDateRaw);
  if (!ymd) return false;
  return ymd >= weekStartYmd && ymd <= weekEndYmd;
}

/**
 * Returns 0 for Monday .. 5 for Saturday, 6 for Sunday, independent of local timezone.
 */
export function getMondayFirstDayIndex(ymd: string): number {
  const match = ISO_DATE_PREFIX_REGEX.exec(ymd);
  if (!match) return -1;
  const utcDay = new Date(
    Date.UTC(Number(match[1]), Number(match[2]) - 1, Number(match[3]))
  ).getUTCDay();
  return (utcDay + 6) % 7;
}

/**
 * Determines which calendar row a lesson belongs to without fabricating shifts
 * for theory classes whose Class.Shift is null:
 * - Practice classes use Class.Shift ('Sáng'/'Sáng' -> morning, else afternoon).
 * - Theory classes with an explicit morning/afternoon shift use that shift;
 *   theory classes with null/empty shift render in the dedicated 'theory' row.
 */
export function resolveLessonRowBucket(
  lesson: Pick<MentorScheduleLesson, 'isTheory' | 'shift'>
): ScheduleRowBucket {
  const normalizedShift = (lesson.shift ?? '').normalize('NFC').trim().toLowerCase();
  if (normalizedShift === 'sáng') {
    return 'morning';
  }
  if (normalizedShift === 'chiều') {
    return 'afternoon';
  }
  if (lesson.isTheory) {
    return 'theory';
  }
  return 'afternoon';
}

/**
 * Filters all classes down to active classes (both theory and practice) owned by mentorId.
 */
export function filterActiveClassesForMentor<T extends MentorClassSummary>(
  classes: T[],
  mentorId: number | string
): T[] {
  const targetId = String(mentorId);
  return classes.filter(
    (cls) => String(cls.mentorId ?? '') === targetId && cls.status !== false
  );
}
