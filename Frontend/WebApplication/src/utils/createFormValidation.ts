/**
 * Pure validation helpers for Create workflows, aligned with actual Backend DTOs
 * and Service rules in Backend/Services/*.
 */

export const EXAM_NAME_PATTERN = /^[\p{L} ]{5,32}$/u;
export const VIETNAMESE_NAME_PATTERN = /^[\p{L} ]{5,32}$/u;
export const SHORT_TEXT_PATTERN = /^[\p{L} ]{2,32}$/u;
export const VN_PHONE_PATTERN = /^0\d{9}$/;
export const VN_CCCD_PATTERN = /^0\d{11}$/;
export const NEWS_DESCRIPTION_MAX_LENGTH = 50;

export interface RegistrationValidationInput {
  username: string;
  fullName: string;
  phone: string;
  password: string;
  confirmPassword: string;
}

export function validateRegistrationInput(
  input: RegistrationValidationInput
): string | null {
  if (
    !input.username.trim() ||
    !input.fullName.trim() ||
    !input.phone.trim() ||
    !input.password ||
    !input.confirmPassword
  ) {
    return 'Vui lòng điền đầy đủ tất cả các trường bắt buộc có dấu *.';
  }
  if (
    !VIETNAMESE_NAME_PATTERN.test(input.fullName) ||
    !VIETNAMESE_NAME_PATTERN.test(input.fullName.trim())
  ) {
    return 'Họ và tên phải từ 5–32 ký tự, chỉ gồm chữ cái (hỗ trợ tiếng Việt) và khoảng trắng, không chứa số hoặc ký tự đặc biệt (ví dụ: Nguyễn Văn An).';
  }
  if (!VN_PHONE_PATTERN.test(input.phone.trim())) {
    return 'Số điện thoại phải gồm đúng 10 chữ số và bắt đầu bằng số 0 (ví dụ: 0901234567).';
  }
  if (input.password !== input.confirmPassword) {
    return 'Mật khẩu xác nhận không khớp với mật khẩu đã nhập. Vui lòng kiểm tra lại hai ô mật khẩu.';
  }
  return null;
}

export interface MemberVerificationValidationInput {
  courseId: string | number | null | undefined;
  userId: string | number | null | undefined;
  fullName: string;
  dob: string;
  phone: string;
  email: string;
  nationality: string;
  nation: string;
  temporaryAddress: string;
  residenceAddress: string;
  identityCardNumber: string;
  cardProvidedDate: string;
  cardProvidedLocation: string;
}

export function validateMemberVerificationInput(
  input: MemberVerificationValidationInput
): string | null {
  if (!input.userId) {
    return 'Phiên đăng nhập không hợp lệ. Vui lòng đăng xuất và đăng nhập lại bằng tài khoản Học viên.';
  }
  if (!input.courseId) {
    return 'Chưa xác định được khoá học cần đăng ký. Vui lòng quay lại danh sách khoá học và chọn lại khoá học muốn đăng ký.';
  }
  if (
    !input.fullName.trim() ||
    !input.dob.trim() ||
    !input.phone.trim() ||
    !input.email.trim() ||
    !input.nationality.trim() ||
    !input.nation.trim() ||
    !input.temporaryAddress.trim() ||
    !input.residenceAddress.trim() ||
    !input.identityCardNumber.trim() ||
    !input.cardProvidedDate.trim() ||
    !input.cardProvidedLocation.trim()
  ) {
    return 'Vui lòng điền đầy đủ tất cả các trường hồ sơ bắt buộc có dấu *.';
  }
  if (!VIETNAMESE_NAME_PATTERN.test(input.fullName.trim())) {
    return 'Họ và tên phải từ 5–32 ký tự, chỉ gồm chữ cái (hỗ trợ tiếng Việt) và khoảng trắng (ví dụ: Trần Minh Quân).';
  }
  const dobDate = new Date(input.dob);
  const currentDate = new Date();
  if (Number.isNaN(dobDate.getTime())) {
    return 'Ngày sinh không hợp lệ. Vui lòng chọn đúng ngày/tháng/năm sinh.';
  }
  const age = currentDate.getFullYear() - dobDate.getFullYear();
  if (age < 18) {
    return 'Học viên đăng ký thi bằng lái hạng B2 phải đủ 18 tuổi trở lên. Vui lòng kiểm tra lại ngày sinh.';
  }
  if (!VN_PHONE_PATTERN.test(input.phone.trim())) {
    return 'Số điện thoại phải gồm đúng 10 chữ số và bắt đầu bằng số 0 (ví dụ: 0901234567).';
  }
  if (!SHORT_TEXT_PATTERN.test(input.nationality.trim())) {
    return 'Quốc tịch phải từ 2–32 ký tự, chỉ gồm chữ cái và khoảng trắng (ví dụ: Việt Nam).';
  }
  if (!SHORT_TEXT_PATTERN.test(input.nation.trim())) {
    return 'Dân tộc phải từ 2–32 ký tự, chỉ gồm chữ cái và khoảng trắng (ví dụ: Kinh).';
  }
  if (!VN_CCCD_PATTERN.test(input.identityCardNumber.trim())) {
    return 'Số CCCD phải gồm đúng 12 chữ số và bắt đầu bằng số 0 (ví dụ: 079200012345).';
  }
  return null;
}

/**
 * Translates raw/technical/English backend error strings into clear, actionable
 * Vietnamese messages explaining what happened, why, and what the user should do next.
 * Never exposes stack traces or SQL/exception internals.
 */
export function formatActionableApiError(
  rawError: string | null | undefined,
  fallbackActionMessage: string
): string {
  const cleaned = (rawError || '').trim();
  if (!cleaned) {
    return fallbackActionMessage;
  }

  const normalized = cleaned.normalize('NFC').toLowerCase();

  // Never leak raw SQL/stack trace/internal exception text to end users
  if (
    normalized.includes('exception') ||
    normalized.includes('sql') ||
    normalized.includes('fk_') ||
    normalized.includes('pk_') ||
    normalized.includes('reference constraint') ||
    normalized.includes('duplicate key') ||
    normalized.includes('stack trace') ||
    normalized.includes('inner exception')
  ) {
    return fallbackActionMessage;
  }

  if (normalized.includes('đã đủ số lượng học viên')) {
    return cleaned;
  }
  if (normalized.includes('chưa có lớp học lý thuyết')) {
    return 'Khoá học này chưa có lớp học lý thuyết đang hoạt động nên hiện chưa thể đăng ký. Vui lòng chọn khoá học khác hoặc liên hệ trung tâm.';
  }
  if (normalized.includes('không có học viên')) {
    return 'Chưa thể tạo lịch học vì lớp học này chưa có học viên nào. Vui lòng đăng nhập tài khoản Nhân viên (Staff) để xác nhận thanh toán học phí cho ít nhất 1 học viên tại mục Quản lý thành viên, sau đó quay lại tạo lịch.';
  }
  if (normalized.includes('không tìm thấy lớp học lý thuyết')) {
    return 'Khoá học này chưa có lớp lý thuyết đang hoạt động nên không thể hoàn tất thao tác. Vui lòng kiểm tra lại cấu hình lớp lý thuyết của khoá học trong cổng Quản trị viên.';
  }
  if (normalized.includes('không tìm thấy khóa học') || normalized.includes('không tìm thấy khoá học')) {
    return 'Không tìm thấy khoá học tương ứng trong hệ thống. Vui lòng tải lại trang và chọn một khoá học đang hoạt động.';
  }
  if (normalized.includes('tài khoản đã tồn tại') || normalized.includes('username')) {
    return 'Tên đăng nhập này đã được sử dụng. Vui lòng chọn một tên đăng nhập khác (ví dụ: thêm số ở cuối) rồi thử lại.';
  }
  if (normalized.includes('số điện thoại đã tồn tại') || normalized.includes('số điện thọai đã tồn tại')) {
    return 'Số điện thoại này đã được đăng ký cho một tài khoản hoặc hồ sơ khác. Vui lòng kiểm tra lại hoặc sử dụng số điện thoại khác.';
  }
  if (normalized.includes('cccd') || normalized.includes('cmnd')) {
    return 'Số CCCD/CMND này đã tồn tại trong hồ sơ học viên khác. Vui lòng kiểm tra lại 12 chữ số CCCD của bạn.';
  }
  if (normalized.includes('đã tạo hồ sơ đăng ký thi')) {
    return 'Tài khoản của bạn đã có hồ sơ đăng ký khoá học trước đó nên không thể tạo thêm hồ sơ mới. Vui lòng mở mục "Khoá học của bạn" để xem trạng thái hồ sơ hiện tại.';
  }
  if (normalized.includes('buổi học đã có')) {
    return 'Các ngày học bạn chọn đã có lịch trước đó nên không có buổi mới nào được tạo. Vui lòng chọn ngày khác nằm trong khung thời gian đào tạo.';
  }
  if (normalized.includes('thời gian kì thi phải lớn hơn')) {
    return `${cleaned}. Vui lòng chọn ngày tổ chức kỳ thi sau ngày thi gần nhất của khoá học này.`;
  }
  if (normalized.includes('network error') || normalized.includes('failed to fetch')) {
    return 'Không thể kết nối tới máy chủ hệ thống. Vui lòng kiểm tra kết nối mạng hoặc trạng thái Backend API rồi thử lại.';
  }

  return cleaned;
}

export interface ExamCreateValidationInput {
  staffId: number | string;
  courseId: string;
  examName: string;
  examTime: string;
  latestExistingExamTime?: string | null;
}

export function validateCreateExamInput(
  input: ExamCreateValidationInput
): string | null {
  const numericStaffId = Number(input.staffId);
  if (!numericStaffId || numericStaffId <= 0) {
    return 'Không tìm thấy hồ sơ nhân viên (Staff) cho tài khoản hiện tại. Vui lòng đăng nhập bằng tài khoản Nhân viên.';
  }
  if (!input.courseId.trim()) {
    return 'Vui lòng chọn mã khoá học cho kỳ thi.';
  }
  const trimmedName = input.examName.trim();
  if (!EXAM_NAME_PATTERN.test(trimmedName)) {
    return 'Tên kỳ thi phải từ 5–32 ký tự, chỉ gồm chữ cái (hỗ trợ tiếng Việt) và khoảng trắng (không chứa chữ số hoặc ký tự đặc biệt).';
  }
  if (!input.examTime.trim()) {
    return 'Vui lòng chọn ngày tổ chức kỳ thi.';
  }
  if (input.latestExistingExamTime) {
    const newDate = new Date(input.examTime);
    const existingDate = new Date(input.latestExistingExamTime);
    if (
      !Number.isNaN(newDate.getTime()) &&
      !Number.isNaN(existingDate.getTime()) &&
      newDate.getTime() <= existingDate.getTime()
    ) {
      return `Thời gian kỳ thi phải lớn hơn kỳ thi gần nhất của khoá học (${existingDate.toLocaleDateString('vi-VN')}).`;
    }
  }
  return null;
}

export interface NewsCreateValidationInput {
  staffId: number;
  title: string;
  description: string;
  content: string;
}

export function validateCreateNewsInput(
  input: NewsCreateValidationInput
): string | null {
  if (!input.staffId || input.staffId <= 0) {
    return 'Tài khoản hiện tại không có hồ sơ Nhân viên (Staff) liên kết trong hệ thống nên không thể đăng tin. Vui lòng sử dụng tài khoản Staff.';
  }
  if (!input.title.trim()) {
    return 'Vui lòng nhập tiêu đề tin tức.';
  }
  if (input.description.trim().length > NEWS_DESCRIPTION_MAX_LENGTH) {
    return `Mô tả ngắn không được vượt quá ${NEWS_DESCRIPTION_MAX_LENGTH} ký tự.`;
  }
  if (!input.content.trim()) {
    return 'Vui lòng nhập nội dung chi tiết cho tin tức.';
  }
  return null;
}

export interface TheoryLessonValidationRow {
  lessonContent?: string;
  location?: string;
  date?: string;
}

export interface TheoryLessonValidationInput {
  courseId: string;
  periodStart?: string | null;
  periodEnd?: string | null;
  lessons: TheoryLessonValidationRow[];
}

function toDayTimestamp(dateValue: string): number | null {
  const dateOnly = dateValue.slice(0, 10);
  const parts = dateOnly.split('-').map(Number);
  if (parts.length !== 3 || parts.some((n) => Number.isNaN(n))) {
    return null;
  }
  return Date.UTC(parts[0], parts[1] - 1, parts[2]);
}

export function validateTheoryLessonsInput(
  input: TheoryLessonValidationInput
): string | null {
  if (!input.courseId.trim()) {
    return 'Chưa chọn khoá học. Vui lòng quay lại danh sách lớp lý thuyết và chọn khoá học trước.';
  }
  if (!input.lessons.length) {
    return 'Vui lòng thêm ít nhất 1 buổi học lý thuyết.';
  }

  const startTs = input.periodStart ? toDayTimestamp(input.periodStart) : null;
  const endTs = input.periodEnd ? toDayTimestamp(input.periodEnd) : null;
  const seenDates = new Set<number>();

  for (let i = 0; i < input.lessons.length; i += 1) {
    const row = input.lessons[i];
    const indexLabel = i + 1;
    if (!row.lessonContent || !row.lessonContent.trim()) {
      return `Buổi học ${indexLabel}: Vui lòng chọn nội dung giảng dạy.`;
    }
    if (!row.location || !row.location.trim()) {
      return `Buổi học ${indexLabel}: Vui lòng nhập địa điểm / phòng học.`;
    }
    if (!row.date || !row.date.trim()) {
      return `Buổi học ${indexLabel}: Vui lòng chọn ngày học.`;
    }
    const rowTs = toDayTimestamp(row.date);
    if (rowTs === null) {
      return `Buổi học ${indexLabel}: Ngày học không hợp lệ.`;
    }
    if (startTs !== null && rowTs < startTs) {
      return `Buổi học ${indexLabel}: Ngày học phải nằm từ ngày bắt đầu học phần lý thuyết trở đi.`;
    }
    if (endTs !== null && rowTs > endTs) {
      return `Buổi học ${indexLabel}: Ngày học phải nằm trước hoặc bằng ngày kết thúc học phần lý thuyết.`;
    }
    if (seenDates.has(rowTs)) {
      return `Buổi học ${indexLabel}: Ngày học bị trùng với buổi học khác trong cùng danh sách.`;
    }
    seenDates.add(rowTs);
  }

  return null;
}

export interface PracticeLessonValidationRow {
  courseDetailsId?: string;
  location?: string;
  date?: string;
}

export interface PracticeLessonValidationInput {
  classId: string;
  courseId: string;
  availableDatesCount: number;
  lessons: PracticeLessonValidationRow[];
}

export function validatePracticeLessonsInput(
  input: PracticeLessonValidationInput
): string | null {
  if (!input.classId.trim() || !input.courseId.trim()) {
    return 'Chưa xác định được lớp thực hành hoặc khoá học. Vui lòng quay lại danh sách lớp thực hành để chọn lớp.';
  }
  if (input.availableDatesCount === 0) {
    return 'Lớp thực hành này chưa có danh sách ngày học khả dụng theo thứ trong tuần.';
  }
  if (!input.lessons.length) {
    return 'Vui lòng thêm ít nhất 1 buổi học thực hành.';
  }

  const seenDates = new Set<string>();
  for (let i = 0; i < input.lessons.length; i += 1) {
    const row = input.lessons[i];
    const indexLabel = i + 1;
    if (!row.courseDetailsId || !String(row.courseDetailsId).trim()) {
      return `Buổi thực hành ${indexLabel}: Vui lòng chọn học phần thực hành.`;
    }
    if (!row.location || !row.location.trim()) {
      return `Buổi thực hành ${indexLabel}: Vui lòng nhập địa điểm / sân tập.`;
    }
    if (!row.date || !row.date.trim()) {
      return `Buổi thực hành ${indexLabel}: Vui lòng chọn ngày học.`;
    }
    if (seenDates.has(row.date)) {
      return `Buổi thực hành ${indexLabel}: Ngày học bị trùng với buổi khác trong cùng danh sách.`;
    }
    seenDates.add(row.date);
  }

  return null;
}
