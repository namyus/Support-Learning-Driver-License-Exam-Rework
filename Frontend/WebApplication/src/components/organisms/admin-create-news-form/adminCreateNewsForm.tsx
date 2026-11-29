import React, { useCallback, useEffect, useState } from 'react';
import './admin-create-news-form.scss';
import { Link, useNavigate } from 'react-router-dom';
import { toast } from 'react-toastify';
import { useAppDispatch } from '../../../app/store';
import { createNews, fetchNewsList } from '../../../features/news/newsSlice';
import type { ApiRejectedPayload } from '../../../features/shared/apiError';
import { fetchStaffByUserId } from '../../../features/staff/staffSlice';
import CreatePrerequisitePanel from '../../molecules/create-prerequisite-panel/CreatePrerequisitePanel';
import {
    formatActionableApiError,
    NEWS_DESCRIPTION_MAX_LENGTH,
    validateCreateNewsInput,
} from '../../../utils/createFormValidation';

function CreateNewsForm() {
    const dispatch = useAppDispatch();
    const user = sessionStorage.getItem('loginedUser') ? JSON.parse(sessionStorage.getItem('loginedUser')!) : null;
    const userID = Number(user?.userID ?? 0);

    const [error, setError] = useState<string | null>(null);
    const [staff, setStaff] = useState<{ staffId?: number | string } | null>(null);
    const [isLoadingStaff, setIsLoadingStaff] = useState(true);
    const [isSubmitting, setIsSubmitting] = useState(false);
    const [inputData, setInputData] = useState({
        title: '',
        description: '',
        content: '',
        staffId: 0,
        status: true,
    });

    const getStaffByUserID = useCallback(async () => {
        if (!userID) {
            setIsLoadingStaff(false);
            return;
        }
        try {
            const staffData = await dispatch(fetchStaffByUserId(userID)).unwrap();
            setStaff(staffData);
        } catch (err) {
            console.log(err);
            setStaff(null);
        } finally {
            setIsLoadingStaff(false);
        }
    }, [dispatch, userID]);

    const getAllNews = useCallback(async () => {
        try {
            const res = await dispatch(fetchNewsList()).unwrap();

            setInputData((prevInputData) => ({
                ...prevInputData,
                newsId: Number(res.length + 1),
            }));

        } catch (err) {
            console.log(err);
        }
    }, [dispatch]);

    useEffect(() => {
        void getAllNews();
    }, [getAllNews]);

    useEffect(() => {
        void getStaffByUserID();
    }, [getStaffByUserID]);

    useEffect(() => {
        if (staff?.staffId) {
            setInputData((prevInputData) => ({
                ...prevInputData,
                staffId: Number(staff.staffId),
            }));
        }
    }, [staff]);

    const navigate = useNavigate();

    const createNewCourse = async () => {
        if (isSubmitting) return;
        const validationError = validateCreateNewsInput({
            staffId: inputData.staffId,
            title: inputData.title,
            description: inputData.description,
            content: inputData.content,
        });
        if (validationError) {
            setError(validationError);
            return;
        }

        try {
            setIsSubmitting(true);
            setError(null);
            await dispatch(createNews(inputData)).unwrap();
            toast.success('Tạo tin tức thành công');
            navigate('/quan-ly-tin-tuc');
        } catch (err) {
            const apiErr = (err as ApiRejectedPayload | null)?.error;
            setError(
                formatActionableApiError(
                    apiErr,
                    'Không thể đăng tin tức. Vui lòng sử dụng tài khoản Nhân viên (Staff) và kiểm tra lại tiêu đề, nội dung bài viết.'
                )
            );
        } finally {
            setIsSubmitting(false);
        }
    };

    const handleSubmit = (event: React.FormEvent<HTMLFormElement>) => {
        event.preventDefault();
        void createNewCourse();
    };

    const hasStaffProfile = inputData.staffId > 0;
    const canSubmit = !isLoadingStaff && hasStaffProfile && !isSubmitting;

    return (
        <div className='create-news-container'>
            <Link className="create-news-back-link" to="/quan-ly-tin-tuc">
                <span aria-hidden="true">←</span> Quay lại danh sách tin tức
            </Link>
            <header className='create-news-title'>
                <h1>Tạo tin tức mới</h1>
                <p>Soạn thảo và đăng tải thông tin mới của trung tâm.</p>
            </header>
            <section className="create-news-card" aria-labelledby="create-news-heading">
                <div className="create-news-card-heading">
                    <h2 id="create-news-heading">Thông tin tin tức</h2>
                    <p>Các trường có dấu <span className="required-asterisk">*</span> là bắt buộc.</p>
                </div>

                <CreatePrerequisitePanel
                    title="Điều kiện đăng tin tức"
                    items={[
                        {
                            id: 'staff-profile',
                            label: 'Tài khoản phải có hồ sơ Nhân viên (Staff) liên kết trong bảng dbo.Staff',
                            status: isLoadingStaff ? 'info' : hasStaffProfile ? 'ready' : 'missing',
                            detail: hasStaffProfile
                                ? `Đã xác nhận hồ sơ nhân viên #${inputData.staffId}.`
                                : 'Tài khoản Quản trị viên (Admin) không có bản ghi Staff tương ứng nên Backend sẽ từ chối khóa ngoại News.staffID. Vui lòng đăng nhập bằng tài khoản Nhân viên (ví dụ: demo_staff_1) để tạo tin tức.',
                        },
                        {
                            id: 'news-fields',
                            label: 'Yêu cầu dữ liệu bài viết',
                            status: 'info',
                            detail: `Tiêu đề và Nội dung là bắt buộc. Mô tả ngắn tối đa ${NEWS_DESCRIPTION_MAX_LENGTH} ký tự.`,
                        },
                    ]}
                />

                {error && <p className="create-news-error" role="alert">{error}</p>}
                <form onSubmit={handleSubmit} noValidate>
                    <div className="create-news-field">
                        <label htmlFor="title">Tiêu đề <span className="required-asterisk" aria-hidden="true">*</span></label>
                        <input
                            type="text"
                            className="form-control"
                            id="title"
                            placeholder="Nhập tiêu đề tin tức"
                            name='title'
                            value={inputData.title}
                            disabled={isSubmitting}
                            required
                            onChange={e => {
                                setInputData({ ...inputData, title: e.target.value });
                                if (error) setError(null);
                            }}
                        />
                    </div>
                    <div className="create-news-field">
                        <label htmlFor="description">
                            Mô tả ngắn ({inputData.description.length}/{NEWS_DESCRIPTION_MAX_LENGTH})
                        </label>
                        <input
                            type="text"
                            className="form-control"
                            id="description"
                            placeholder={`Mô tả ngắn (tối đa ${NEWS_DESCRIPTION_MAX_LENGTH} ký tự)`}
                            name='description'
                            maxLength={NEWS_DESCRIPTION_MAX_LENGTH}
                            value={inputData.description}
                            disabled={isSubmitting}
                            onChange={e => {
                                setInputData({ ...inputData, description: e.target.value });
                                if (error) setError(null);
                            }}
                        />
                    </div>
                    <div className="create-news-field create-news-field--content">
                        <label htmlFor="content">Nội dung <span className="required-asterisk" aria-hidden="true">*</span></label>
                        <textarea
                            className="form-control create-news-textarea"
                            id="content"
                            placeholder="Nhập nội dung chi tiết bài viết"
                            name='content'
                            value={inputData.content}
                            disabled={isSubmitting}
                            required
                            onChange={e => {
                                setInputData({ ...inputData, content: e.target.value });
                                if (error) setError(null);
                            }}
                        />
                    </div>
                    <div className="create-news-actions">
                        <Link className="create-news-cancel-button" to="/quan-ly-tin-tuc">Hủy</Link>
                        <button
                            className="create-news-submit-button"
                            type='submit'
                            disabled={!canSubmit}
                        >
                            {isSubmitting ? 'Đang tạo...' : 'Tạo tin tức'}
                        </button>
                    </div>
                </form>
            </section>
        </div>
    );
}


export default CreateNewsForm;
