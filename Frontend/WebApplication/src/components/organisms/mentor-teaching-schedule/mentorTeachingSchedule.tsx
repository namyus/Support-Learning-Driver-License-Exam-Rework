import { useCallback, useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAppDispatch } from '../../../app/store';
import {
  fetchClasses,
  fetchMentorTeachingSchedule,
} from '../../../features/classes/classesSlice';
import {
  extractCalendarYMD,
  filterActiveClassesForMentor,
  formatLocalDateYMD,
  formatShortDayMonth,
  getMondayFirstDayIndex,
  getWeekBounds,
  getWeekNumberForDate,
  isDateWithinWeek,
  resolveLessonRowBucket,
  type MentorClassSummary,
  type MentorScheduleLesson,
} from '../../../features/classes/mentorScheduleUtils';
import { fetchMentorByUserId } from '../../../features/mentors/mentorsSlice';
import { getApiErrorStatus } from '../../../features/shared/apiError';
import './mentor-teaching-schedule.scss';

interface DateOptionItem {
  label: string;
  value: number;
}

type MentorClassItem = MentorClassSummary;
type ScheduleLessonItem = MentorScheduleLesson;

function TeachingSchedule() {
  const dispatch = useAppDispatch();
  const [selectedYear, setSelectedYear] = useState(() => new Date().getFullYear());
  const [selectedWeek, setSelectedWeek] = useState(() =>
    getWeekNumberForDate(new Date())
  );
  const [dateOptions, setDateOptions] = useState<DateOptionItem[]>([]);
  const [weekStartDate, setWeekStartDate] = useState<Date | null>(null);
  const [weekEndDate, setWeekEndDate] = useState<Date | null>(null);
  const [activeMentorId, setActiveMentorId] = useState<number | string | null>(null);
  const [mentorClass, setMentorClass] = useState<MentorClassItem[] | null>(null);
  const [scheduleData, setScheduleData] = useState<ScheduleLessonItem[]>([]);
  const [isLoading, setIsLoading] = useState(false);
  const [loadError, setLoadError] = useState<string | null>(null);
  const navigate = useNavigate();

  const handleClassClick = (classId: number | string, date: string) => {
    const normalizedDate = extractCalendarYMD(date) ?? date;
    localStorage.setItem('selectedClassId', String(classId));
    localStorage.setItem('selectedDate', normalizedDate);
    navigate('diem-danh/' + classId);
  };

  const getClassByMentorID = useCallback(async () => {
    try {
      const rawMentor = sessionStorage.getItem('loginedMentor');
      let activeMentor = rawMentor ? JSON.parse(rawMentor) : null;
      if (!activeMentor || !activeMentor.mentorId) {
        const rawUser = sessionStorage.getItem('loginedUser');
        const parsedUser = rawUser ? JSON.parse(rawUser) : null;
        if (parsedUser?.userID != null) {
          activeMentor = await dispatch(
            fetchMentorByUserId(parsedUser.userID)
          ).unwrap();
          if (activeMentor) {
            sessionStorage.setItem('loginedMentor', JSON.stringify(activeMentor));
          }
        }
      }

      if (!activeMentor || !activeMentor.mentorId) {
        console.error('Mentor data or mentorId is missing');
        setActiveMentorId(null);
        setMentorClass([]);
        return;
      }

      setActiveMentorId(activeMentor.mentorId);

      // Fetch all classes and filter by mentorId so BOTH active theory and practice classes are counted
      const allClasses = await dispatch(fetchClasses()).unwrap();
      const assignedClasses = Array.isArray(allClasses)
        ? filterActiveClassesForMentor(allClasses, activeMentor.mentorId)
        : [];
      setMentorClass(assignedClasses);
    } catch (error) {
      console.error('Error fetching mentor class:', error);
      setMentorClass([]);
    }
  }, [dispatch]);

  useEffect(() => {
    void getClassByMentorID();
  }, [getClassByMentorID]);

  const renderScheduleData = () => {
    const todayYmd = formatLocalDateYMD(new Date());

    const morningSchedule: ScheduleLessonItem[][] = Array(7)
      .fill(null)
      .map(() => []);
    const afternoonSchedule: ScheduleLessonItem[][] = Array(7)
      .fill(null)
      .map(() => []);
    const theorySchedule: ScheduleLessonItem[][] = Array(7)
      .fill(null)
      .map(() => []);

    const weekStartYmd = weekStartDate ? formatLocalDateYMD(weekStartDate) : '';
    const weekEndYmd = weekEndDate ? formatLocalDateYMD(weekEndDate) : '';

    const filteredClasses = scheduleData.filter((classInfo) => {
      if (!weekStartYmd || !weekEndYmd) return false;
      return isDateWithinWeek(classInfo.date, weekStartYmd, weekEndYmd);
    });

    filteredClasses.forEach((classInfo) => {
      const ymd = extractCalendarYMD(classInfo.date);
      if (!ymd) return;
      const dayIndex = getMondayFirstDayIndex(ymd);
      const bucket = resolveLessonRowBucket(classInfo);

      const targetSchedule =
        bucket === 'morning'
          ? morningSchedule
          : bucket === 'theory'
          ? theorySchedule
          : afternoonSchedule;

      if (dayIndex >= 0 && targetSchedule[dayIndex]) {
        targetSchedule[dayIndex].push(classInfo);
      }
    });

    const hasTheoryRowItems = theorySchedule.some((dayItems) => dayItems.length > 0);

    const renderSlotCells = (
      rowDays: ScheduleLessonItem[][],
      cellClassName: string
    ) =>
      rowDays.map((dayLessons, dayIndex) => (
        <td key={dayIndex} className={`${cellClassName} schedule-day-cell`}>
          {dayLessons.length > 0 ? (
            <div className="schedule-slot-stack">
              {dayLessons.map((classInfo, classIndex) => {
                const lessonYmd = extractCalendarYMD(classInfo.date) ?? '';
                const isCompleted = Boolean(lessonYmd && lessonYmd <= todayYmd);
                return (
                  <div
                    key={classInfo.lessonId ?? classIndex}
                    className="schedule-lesson-card"
                    onClick={() =>
                      handleClassClick(classInfo.classId, classInfo.date)
                    }
                  >
                    <div className="schedule-lesson-card__top">
                      <strong className="schedule-lesson-card__title">
                        {classInfo.lessonContent ||
                          (classInfo.isTheory ? 'Lý thuyết' : 'Thực hành')}
                      </strong>
                      <span
                        className={`schedule-status-badge ${
                          isCompleted ? 'is-completed' : 'is-upcoming'
                        }`}
                      >
                        {isCompleted ? 'Đã diễn ra' : 'Chưa diễn ra'}
                      </span>
                    </div>
                    <a
                      href="/"
                      className="schedule-lesson-card__link"
                      onClick={(e) => {
                        e.preventDefault();
                        e.stopPropagation();
                        handleClassClick(classInfo.classId, classInfo.date);
                      }}
                    >
                      Lớp: #{classInfo.classId}
                      {classInfo.courseId ? ` • ${classInfo.courseId}` : ''} (Điểm danh)
                    </a>
                    <span className="schedule-lesson-card__meta">
                      {classInfo.isTheory ? 'Lý thuyết • ' : 'Thực hành • '}
                      Địa điểm: {classInfo.location || 'Trung tâm đào tạo'}
                    </span>
                  </div>
                );
              })}
            </div>
          ) : (
            <span className="schedule-empty-slot">—</span>
          )}
        </td>
      ));

    return (
      <>
        {hasTheoryRowItems && (
          <tr className="study-slot">
            <td className="shift-cell">
              <span className="shift-badge shift-badge--theory">Lý thuyết</span>
              <small className="shift-time">Theo lịch buổi học</small>
            </td>
            {renderSlotCells(theorySchedule, 'theory-slot')}
          </tr>
        )}
        <tr className="study-slot">
          <td className="shift-cell">
            <span className="shift-badge shift-badge--morning">Ca sáng</span>
            <small className="shift-time">07:30 – 11:30</small>
          </td>
          {renderSlotCells(morningSchedule, 'morning-slot')}
        </tr>
        <tr className="study-slot">
          <td className="shift-cell">
            <span className="shift-badge shift-badge--afternoon">Ca chiều</span>
            <small className="shift-time">13:30 – 17:30</small>
          </td>
          {renderSlotCells(afternoonSchedule, 'afternoon-slot')}
        </tr>
      </>
    );
  };

  const fetchScheduleData = useCallback(async () => {
    try {
      if (!activeMentorId || !weekStartDate || !weekEndDate) {
        setScheduleData([]);
        return;
      }

      setIsLoading(true);
      setLoadError(null);

      const scheduleRes = await dispatch(
        fetchMentorTeachingSchedule({
          mentorId: activeMentorId,
          startDate: formatLocalDateYMD(weekStartDate),
          endDate: formatLocalDateYMD(weekEndDate),
        })
      ).unwrap();

      setScheduleData(
        Array.isArray(scheduleRes)
          ? (scheduleRes as ScheduleLessonItem[])
          : []
      );
    } catch (error) {
      if (getApiErrorStatus(error) === 404) {
        setScheduleData([]);
        setLoadError(null);
      } else {
        console.error('Error fetching schedule data:', error);
        setScheduleData([]);
        setLoadError('Không thể tải dữ liệu lịch dạy cho tuần đã chọn.');
      }
    } finally {
      setIsLoading(false);
    }
  }, [dispatch, activeMentorId, weekStartDate, weekEndDate]);

  useEffect(() => {
    void fetchScheduleData();
  }, [fetchScheduleData]);

  const generateDateOptions = useCallback((year: number) => {
    const options: DateOptionItem[] = [];
    for (let week = 1; week <= 52; week++) {
      const { startDate, endDate } = getWeekBounds(year, week);
      options.push({
        label: `${formatShortDayMonth(startDate)} - ${formatShortDayMonth(endDate)}`,
        value: week,
      });
    }
    setDateOptions(options);
  }, []);

  const handleYearChange = async (year: number) => {
    setSelectedYear(year);
    setSelectedWeek(1);
    generateDateOptions(year);
  };

  useEffect(() => {
    generateDateOptions(selectedYear);
  }, [selectedYear, generateDateOptions]);

  useEffect(() => {
    const { startDate, endDate } = getWeekBounds(selectedYear, selectedWeek);
    setWeekStartDate(startDate);
    setWeekEndDate(endDate);
  }, [selectedWeek, selectedYear]);

  const updateSelectedTime = () => {
    const currentDate = new Date();
    setSelectedYear(currentDate.getFullYear());
    setSelectedWeek(getWeekNumberForDate(currentDate));
  };

  useEffect(() => {
    updateSelectedTime();
  }, []);

  const currentYearOption = new Date().getFullYear();
  const availableYears = Array.from(
    new Set([2023, 2024, 2025, 2026, 2027, currentYearOption, selectedYear])
  ).sort((a, b) => a - b);

  return (
    <div className="teaching-schedule-container">
      <header className="mentor-page-header">
        <div>
          <span className="mentor-page-eyebrow">Quản lý giảng dạy</span>
          <h1>Lịch dạy trong tuần</h1>
          <p>
            Theo dõi lịch dạy theo từng ca trong tuần và chọn lớp để điểm danh học viên.
          </p>
        </div>
        <div className="mentor-schedule-summary">
          <span className="mentor-count-pill">
            Lớp phụ trách: <strong>{mentorClass ? mentorClass.length : '…'}</strong>
          </span>
          <span className="mentor-count-pill">
            Buổi dạy trong tuần: <strong>{isLoading ? '…' : scheduleData.length}</strong>
          </span>
        </div>
      </header>

      <div className="teaching-schedule">
        <form onSubmit={(e) => e.preventDefault()}>
          <section className="mentor-table-card" aria-label="Bảng lịch dạy trong tuần">
            <div className="mentor-schedule-toolbar">
              <div className="mentor-schedule-filters">
                <div className="mentor-filter-group">
                  <label htmlFor="mentor-schedule-year">Năm</label>
                  <select
                    id="mentor-schedule-year"
                    value={selectedYear}
                    onChange={(e) => void handleYearChange(parseInt(e.target.value, 10))}
                  >
                    {availableYears.map((yr) => (
                      <option key={yr} value={yr}>
                        Năm {yr}
                      </option>
                    ))}
                  </select>
                </div>

                <div className="mentor-filter-group">
                  <label htmlFor="mentor-schedule-week">Tuần</label>
                  <select
                    id="mentor-schedule-week"
                    value={selectedWeek}
                    onChange={(e) => setSelectedWeek(parseInt(e.target.value, 10))}
                  >
                    {dateOptions.map((option, index) => (
                      <option key={index} value={option.value}>
                        Tuần {option.value} ({option.label})
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              {weekStartDate && weekEndDate && (
                <div className="mentor-week-range-badge">
                  Khung tuần: <strong>{formatShortDayMonth(weekStartDate)} – {formatShortDayMonth(weekEndDate)}/{selectedYear}</strong>
                </div>
              )}
            </div>

            <div
              className="mentor-schedule-scroll"
              role="region"
              aria-label="Lịch dạy chi tiết trong tuần"
              tabIndex={0}
            >
              <table className="schedule-table">
                <thead className="schedule-header-container">
                  <tr>
                    <th rowSpan={2} className="mini-title shift-column-header">
                      Ca học / Thứ
                    </th>
                    <th>Thứ hai</th>
                    <th>Thứ ba</th>
                    <th>Thứ tư</th>
                    <th>Thứ năm</th>
                    <th>Thứ sáu</th>
                    <th>Thứ bảy</th>
                    <th>Chủ nhật</th>
                  </tr>
                  <tr className="schedule-dates-row">
                    {weekStartDate && weekEndDate
                      ? [...Array(7)].map((_, dayIndex) => {
                          const currentDate = new Date(weekStartDate);
                          currentDate.setDate(currentDate.getDate() + dayIndex);
                          return <th key={dayIndex}>{formatShortDayMonth(currentDate)}</th>;
                        })
                      : [...Array(7)].map((_, dayIndex) => (
                          <th key={dayIndex}>—</th>
                        ))}
                  </tr>
                </thead>
                <tbody className="schedule-body-container">
                  {isLoading ? (
                    <tr>
                      <td colSpan={8}>
                        <div className="mentor-schedule-state" role="status">
                          Đang tải lịch dạy trong tuần…
                        </div>
                      </td>
                    </tr>
                  ) : loadError ? (
                    <tr>
                      <td colSpan={8}>
                        <div
                          className="mentor-schedule-state mentor-schedule-state--error"
                          role="alert"
                        >
                          <span>{loadError}</span>
                          <button
                            type="button"
                            className="mentor-retry-btn"
                            onClick={() => void fetchScheduleData()}
                          >
                            Thử lại
                          </button>
                        </div>
                      </td>
                    </tr>
                  ) : scheduleData.length > 0 ? (
                    renderScheduleData()
                  ) : (
                    <tr>
                      <td colSpan={8}>
                        <div className="mentor-schedule-state" role="status">
                          Hiện không có lịch dạy trong tuần đã chọn.
                        </div>
                      </td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
          </section>
        </form>
      </div>
    </div>
  );
}

export default TeachingSchedule;
