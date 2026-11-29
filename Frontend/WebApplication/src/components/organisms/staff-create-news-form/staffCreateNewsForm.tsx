import React, { useCallback, useEffect, useState } from 'react';
import './staff-create-news-form.scss';
import { Link, useNavigate } from 'react-router-dom';
import { toast } from 'react-toastify';
import { FontAwesomeIcon } from '@fortawesome/react-fontawesome';
import { faArrowLeft } from '@fortawesome/free-solid-svg-icons';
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
                    'Không thể đăng tin tức lúc này. Vui lòng kiểm tra lại tiêu đề, mô tả tối đa 50 ký tự và nội dung bài viết rồi thử lại.'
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
                <FontAwesomeIcon icon={faArrowLeft} aria-hidden="true" />
                <span>Quay lại danh sách tin tức</span>
            </Link>
            <header className='create-news-title'>
                <h1>Tạo tin tức mới</h1>
                <p>Soạn thảo và đăng tải thông tin mới của trung tâm.</p>
            </header>
            <div className='create-news-form'>
                <section className="news-form-card" aria-labelledby="create-news-heading">
                    <div className="news-form-card-heading">
                        <h2 id="create-news-heading">Thông tin tin tức</h2>
                        <p>Các trường có dấu <span className="required-asterisk">*</span> là bắt buộc.</p>
                    </div>

                    <CreatePrerequisitePanel
                        title="Điều kiện đăng tin tức"
                        items={[
                            {
                                id: 'staff-profile',
                                label: 'Tài khoản Nhân viên (Staff) hợp lệ',
                                status: isLoadingStaff ? 'info' : hasStaffProfile ? 'ready' : 'missing',
                                detail: hasStaffProfile
                                    ? `Đã liên kết hồ sơ nhân viên #${inputData.staffId}.`
                                    : 'Không tìm thấy hồ sơ Staff cho tài khoản hiện tại.',
                            },
                            {
                                id: 'news-fields',
                                label: 'Yêu cầu dữ liệu bài viết',
                                status: 'info',
                                detail: `Tiêu đề và Nội dung là bắt buộc. Mô tả ngắn tối đa ${NEWS_DESCRIPTION_MAX_LENGTH} ký tự.`,
                            },
                        ]}
                    />

                    {error && <p className="error-message" role="alert">{error}</p>}
                    <form onSubmit={handleSubmit} noValidate>
                        <div className='news-form-field'>
                            <label htmlFor="title" className="news-form-label">Tiêu đề <span className="required-asterisk" aria-hidden="true">*</span></label>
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
                        <div className='news-form-field'>
                            <label htmlFor="description" className="news-form-label">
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
                        <div className='news-form-field news-form-field--content'>
                            <label htmlFor="content" className="news-form-label">Nội dung <span className="required-asterisk" aria-hidden="true">*</span></label>
                            <textarea
                                className="form-control news-form-textarea"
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
                        <div className="news-form-actions">
                            <button
                                className="news-cancel-button"
                                type="button"
                                disabled={isSubmitting}
                                onClick={() => navigate('/quan-ly-tin-tuc')}
                            >
                                Hủy
                            </button>
                            <button
                                className="news-submit-button"
                                type="submit"
                                disabled={!canSubmit}
                            >
                                {isSubmitting ? 'Đang tạo...' : 'Tạo tin tức'}
                            </button>
                        </div>
                    </form>
                </section>
            </div>
        </div>
    );
}


export default CreateNewsForm;
