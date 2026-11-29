import React, { useCallback, useEffect, useMemo, useState } from 'react'
import { useNavigate } from 'react-router-dom';
import { toast } from 'react-toastify';
import { useAppDispatch } from '../../../app/store';
import { fetchCourseList } from '../../../features/courses/coursesSlice';
import { createExam, fetchExams } from '../../../features/exams/examsSlice';
import type { ExamRecord } from '../../../features/exams/examsTypes';
import type { ApiRejectedPayload } from '../../../features/shared/apiError';
import { fetchStaffByUserId } from '../../../features/staff/staffSlice';
import CreatePrerequisitePanel from '../../molecules/create-prerequisite-panel/CreatePrerequisitePanel';
import {
    formatActionableApiError,
    validateCreateExamInput,
} from '../../../utils/createFormValidation';
import './staff-create-exam-form.scss'

function CreateExam() {
    const dispatch = useAppDispatch();
    const user = JSON.parse(sessionStorage.getItem('loginedUser')) ? JSON.parse(sessionStorage.getItem('loginedUser')) : null;
    const userId = user?.userID;
    const [courseId, setCourseId] = useState<string[]>([]);
    const [existingExams, setExistingExams] = useState<ExamRecord[]>([]);
    const [isLoadingPrereqs, setIsLoadingPrereqs] = useState(true);
    const [isSubmitting, setIsSubmitting] = useState(false);
    const [error, setError] = useState<string | null>(null);
    const [staff, setStaff] = useState<{ staffId?: number | string } | null>(null);
    const [inputData, setInputData] = useState({
        staffId: "",
        courseId: "",
        examName: "",
        examTime: "",
        description: "",
        duration: 22,
        limitQuestion: 35,
        limitKeyQuestion: 3,
        minimumCorrectAnswer: 32,
        status: true
    });
    const navigate = useNavigate();

    const getStaffByUID = useCallback(async () => {
        if (userId == null) return;
        try {
            const staffData = await dispatch(fetchStaffByUserId(userId)).unwrap();
            setStaff(staffData);
        } catch (err) {
            console.log(err);
        }
    }, [dispatch, userId]);

    const latestExistingExamTime = useMemo(() => {
        if (!inputData.courseId) return null;
        const matching = existingExams
            .filter((exam) => exam.courseId === inputData.courseId && exam.examTime)
            .sort((a, b) => new Date(b.examTime ?? 0).getTime() - new Date(a.examTime ?? 0).getTime());
        return matching[0]?.examTime ?? null;
    }, [existingExams, inputData.courseId]);

    const createNewExam = async () => {
        if (isSubmitting) return;
        const validationError = validateCreateExamInput({
            staffId: inputData.staffId,
            courseId: inputData.courseId,
            examName: inputData.examName,
            examTime: inputData.examTime,
            latestExistingExamTime,
        });
        if (validationError) {
            setError(validationError);
            window.scroll({ top: 0, behavior: 'instant' });
            return;
        }

        try {
            setIsSubmitting(true);
            setError(null);
            await dispatch(createExam(inputData)).unwrap();
            toast.success("Tạo kỳ thi thành công");
            navigate('/quan-ly-ky-thi');
        } catch (err) {
            const apiErr = (err as ApiRejectedPayload | null)?.error;
            setError(
                formatActionableApiError(
                    apiErr,
                    'Không thể tạo kỳ thi lúc này. Vui lòng kiểm tra mã khoá học, tên kỳ thi và ngày thi phải sau kỳ thi gần nhất của khoá.'
                )
            );
            window.scroll({ top: 0, behavior: 'instant' });
        } finally {
            setIsSubmitting(false);
        }
    }

    const getCourseList = useCallback(async () => {
        try {
            const res = await dispatch(fetchCourseList()).unwrap();
            const ids = res.map(course => course.courseId);
            setCourseId(ids);
        } catch (err) {
            console.log(err);
        }
    }, [dispatch]);

    const getExistingExams = useCallback(async () => {
        try {
            const res = await dispatch(fetchExams()).unwrap();
            setExistingExams(Array.isArray(res) ? res : []);
        } catch {
            // ExamController.GetAll returns 404 when no exams exist yet; treat as empty list.
            setExistingExams([]);
        }
    }, [dispatch]);

    const handleSubmit = (event: React.FormEvent<HTMLFormElement>) => {
        event.preventDefault();
        void createNewExam();
    }

    useEffect(() => {
        setIsLoadingPrereqs(true);
        Promise.all([getCourseList(), getStaffByUID(), getExistingExams()]).finally(() => {
            setIsLoadingPrereqs(false);
        });
    }, [getCourseList, getStaffByUID, getExistingExams])

    // Update staffId in inputData when staff state is updated
    useEffect(() => {
        if (staff?.staffId) {
            setInputData((prevInputData) => ({
                ...prevInputData,
                staffId: String(staff.staffId),
            }));
        }
    }, [staff]);

    const hasStaff = Number(inputData.staffId) > 0;
    const hasCourses = courseId.length > 0;
    const canSubmit = !isLoadingPrereqs && hasStaff && hasCourses && !isSubmitting;

    return (
        <div className='create-exam-container'>
            <div className='create-exam-title'>
                <h1 className='text-center text-uppercase'>Tạo kỳ thi</h1>
            </div>
            <div className='create-exam-form'>
                <CreatePrerequisitePanel
                    title="Điều kiện cần trước khi tạo kỳ thi lý thuyết"
                    items={[
                        {
                            id: 'staff',
                            label: 'Tài khoản Nhân viên (Staff) hợp lệ',
                            status: isLoadingPrereqs ? 'info' : hasStaff ? 'ready' : 'missing',
                            detail: hasStaff
                                ? `Đã liên kết hồ sơ nhân viên #${inputData.staffId}.`
                                : 'Không tìm thấy hồ sơ Staff cho tài khoản hiện tại.',
                        },
                        {
                            id: 'courses',
                            label: 'Có ít nhất 1 khoá học đang hoạt động trong hệ thống',
                            status: isLoadingPrereqs ? 'info' : hasCourses ? 'ready' : 'missing',
                            detail: hasCourses
                                ? `Hiện có ${courseId.length} khoá học khả dụng để gắn kỳ thi.`
                                : 'Chưa có khoá học nào. Admin cần tạo khoá học trước khi Staff tạo kỳ thi.',
                        },
                        {
                            id: 'rules',
                            label: 'Quy tắc thời gian & cấu trúc đề B2 cố định',
                            status: 'info',
                            detail: 'Ngày thi phải lớn hơn kỳ thi trước đó (nếu khoá học đã có kỳ thi). Đề thi B2 cố định: 22 phút, 35 câu, 3 câu liệt, đạt tối thiểu 32/35 câu.',
                        },
                    ]}
                />

                {error && <div className="app-modal__alert" role="alert">{error}</div>}
                <form onSubmit={handleSubmit} noValidate>
                    <div className='form-group row'>
                        <label htmlFor="courseId" className="col-sm-3 col-form-label">
                            Mã khoá học <span className="required-asterisk">*</span>
                        </label>
                        <div className="col-sm-9">
                            <select
                                className="form-control"
                                id="courseId"
                                name='courseId'
                                value={inputData.courseId || ''}
                                disabled={!hasCourses || isSubmitting}
                                required
                                onChange={e => {
                                    setInputData({ ...inputData, courseId: e.target.value });
                                    if (error) setError(null);
                                }}
                            >
                                <option value="" disabled>
                                    {hasCourses ? 'Chọn mã khoá học' : 'Không có khoá học khả dụng'}
                                </option>
                                {
                                    courseId.map((course, index) => (
                                        <option key={index} value={course}>{course}</option>
                                    ))
                                }
                            </select>
                        </div>
                    </div>
                    <div className='form-group row'>
                        <label htmlFor="name" className="col-sm-3 col-form-label">
                            Tên kỳ thi <span className="required-asterisk">*</span>
                        </label>
                        <div className="col-sm-9">
                            <input type="text" className="form-control" id="name" placeholder="Ví dụ: Kỳ thi lý thuyết tháng mười hai"
                                name='name'
                                aria-describedby="examNameHint"
                                value={inputData.examName}
                                disabled={isSubmitting}
                                required
                                onChange={e => {
                                    setInputData({ ...inputData, examName: e.target.value });
                                    if (error) setError(null);
                                }} />
                            <small id="examNameHint" className="form-text text-muted">
                                5–32 ký tự, chỉ gồm chữ cái (hỗ trợ tiếng Việt) và khoảng trắng; không chứa chữ số hoặc ký tự đặc biệt.
                            </small>
                        </div>
                    </div>
                    <div className='form-group row'>
                        <label htmlFor="startDate" className="col-sm-3 col-form-label">
                            Ngày tổ chức thi <span className="required-asterisk">*</span>
                        </label>
                        <div className="col-sm-9">
                            <input type="date" className="form-control" id="startDate"
                                name='startDate'
                                value={inputData.examTime}
                                disabled={isSubmitting}
                                required
                                onChange={e => {
                                    setInputData({ ...inputData, examTime: e.target.value });
                                    if (error) setError(null);
                                }} />
                            {latestExistingExamTime && (
                                <small className="form-text text-muted">
                                    Kỳ thi gần nhất của khoá {inputData.courseId}:{' '}
                                    <strong>{new Date(latestExistingExamTime).toLocaleDateString('vi-VN')}</strong>.
                                    Ngày thi mới phải sau ngày này.
                                </small>
                            )}
                        </div>
                    </div>
                    <div className='form-group row'>
                        <label htmlFor="description" className="col-sm-3 col-form-label">Mô tả: </label>
                        <div className="col-sm-9">
                            <textarea className="form-control tw-h-28" id="description" placeholder="Nhập mô tả hoặc ghi chú cho kỳ thi (không bắt buộc)"
                                name='description'
                                value={inputData.description}
                                disabled={isSubmitting}
                                onChange={e => setInputData({ ...inputData, description: e.target.value })} />
                        </div>
                    </div>
                    <div className='form-group row'>
                        <label htmlFor="examDuration" className="col-sm-3 col-form-label">Thời gian thi (phút): </label>
                        <div className="col-sm-9">
                            <input type="number" className="form-control" id="examDuration"
                                name='examDuration' value={inputData.duration} disabled />
                        </div>
                    </div>
                    <div className='form-group row'>
                        <label htmlFor="limitQuestion" className="col-sm-3 col-form-label">Số lượng câu hỏi: </label>
                        <div className="col-sm-9">
                            <input type="text" className="form-control" id="limitQuestion"
                                name='limitQuestion' value={inputData.limitQuestion} disabled />
                        </div>
                    </div>
                    <div className='form-group row'>
                        <label htmlFor="limitKeyQuestion" className="col-sm-3 col-form-label">Số lượng câu hỏi liệt: </label>
                        <div className="col-sm-9">
                            <input type="text" className="form-control" id="limitKeyQuestion"
                                name='limitKeyQuestion' value={inputData.limitKeyQuestion} disabled />
                        </div>
                    </div>
                    <div className='form-group row'>
                        <label htmlFor="minimumCorrectAnswer" className="col-sm-3 col-form-label">Số lượng câu đúng tối thiểu: </label>
                        <div className="col-sm-9">
                            <input type="text" className="form-control" id="minimumCorrectAnswer"
                                name='minimumCorrectAnswer' value={inputData.minimumCorrectAnswer} disabled />
                        </div>
                    </div>
                    <div className="d-flex justify-content-end gap-2 mt-3">
                        <button
                            className="btn btn-secondary"
                            type="button"
                            disabled={isSubmitting}
                            onClick={() => navigate('/quan-ly-ky-thi')}
                        >
                            Huỷ bỏ
                        </button>
                        <button className='btn btn-primary' type='submit' disabled={!canSubmit}>
                            {isSubmitting ? 'Đang tạo...' : 'Tạo kỳ thi'}
                        </button>
                    </div>
                </form>
            </div>
        </div>
    )
}

export default CreateExam
