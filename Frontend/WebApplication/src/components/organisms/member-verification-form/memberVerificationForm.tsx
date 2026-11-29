import React, { useEffect, useState } from 'react';
import './member-verification-form.scss';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { toast } from 'react-toastify';
import { useAppDispatch } from '../../../app/store';
import {
  createMember as createMemberThunk,
  fetchMemberByUserIdQuery,
} from '../../../features/members/membersSlice';
import type { CreateMemberPayload } from '../../../features/members/membersTypes';
import type { ApiRejectedPayload } from '../../../features/shared/apiError';
import CreatePrerequisitePanel from '../../molecules/create-prerequisite-panel/CreatePrerequisitePanel';
import {
  formatActionableApiError,
  validateMemberVerificationInput,
} from '../../../utils/createFormValidation';

interface StoredUser {
  userID?: number | string;
  fullName?: string;
  phone?: string;
  email?: string;
}

type VerificationInputData = CreateMemberPayload;

function readStoredUser(): StoredUser | null {
  const raw = sessionStorage.getItem('loginedUser');
  if (!raw) {
    return null;
  }
  try {
    return JSON.parse(raw) as StoredUser;
  } catch {
    return null;
  }
}

function readStoredCourseId(): string | number | null {
  const raw = localStorage.getItem('courseID');
  if (!raw) {
    return null;
  }
  try {
    return JSON.parse(raw) as string | number | null;
  } catch {
    return null;
  }
}

function VerificationForm() {
  const dispatch = useAppDispatch();
  const user = readStoredUser();
  const userId = user?.userID ?? null;
  const [member, setMember] = useState<unknown>();
  const [hasExistingMember, setHasExistingMember] = useState(false);
  const [isCheckingMember, setIsCheckingMember] = useState(true);
  const { courseName } = useParams();
  const courseID = readStoredCourseId();
  const [error, setError] = useState('');
  const [isSubmitting, setIsSubmitting] = useState(false);

  const [inputData, setInputData] = useState<VerificationInputData>({
    dob: '',
    gender: '',
    nationality: '',
    nation: '',
    temporaryAddress: '',
    residenceAddress: '',
    identityCardNumber: '',
    cardProvidedDate: '',
    cardProvidedLocation: '',
    isPaid: false,
    courseId: courseID,
    userId: userId,
    fullName: '',
    phone: '',
    email: '',
  });

  const navigate = useNavigate();

  const createMember = async () => {
    if (isSubmitting) return;
    setError('');
    if (hasExistingMember) {
      setError(
        'Tài khoản của bạn đã có hồ sơ đăng ký khoá học trước đó. Vui lòng kiểm tra trạng thái tại mục "Khoá học của bạn".'
      );
      return;
    }

    const validationError = validateMemberVerificationInput({
      courseId: inputData.courseId,
      userId: inputData.userId,
      fullName: inputData.fullName,
      dob: inputData.dob,
      phone: inputData.phone,
      email: inputData.email,
      nationality: inputData.nationality,
      nation: inputData.nation,
      temporaryAddress: inputData.temporaryAddress,
      residenceAddress: inputData.residenceAddress,
      identityCardNumber: inputData.identityCardNumber,
      cardProvidedDate: inputData.cardProvidedDate,
      cardProvidedLocation: inputData.cardProvidedLocation,
    });
    if (validationError) {
      setError(validationError);
      return;
    }

    try {
      setIsSubmitting(true);
      const createdMember = await dispatch(createMemberThunk(inputData)).unwrap();
      setMember(createdMember);
      sessionStorage.setItem('loginedMember', JSON.stringify(createdMember));
      toast.success(
        `Đăng ký khoá học ${courseName ?? ''} thành công! Vui lòng hoàn tất học phí tại trung tâm để Nhân viên xác nhận nhập học.`
      );
      localStorage.removeItem('courseID');
      navigate('/khoa-hoc-cua-ban');
      window.scroll({
        top: 0,
        behavior: 'instant',
      });
    } catch (err) {
      const rejected = err as ApiRejectedPayload | undefined;
      setError(
        formatActionableApiError(
          rejected?.error || rejected?.message,
          'Không thể gửi hồ sơ đăng ký khoá học lúc này. Vui lòng kiểm tra lại số điện thoại, CCCD và thử lại.'
        )
      );
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleSubmit = (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    window.scroll({
      top: 0,
      behavior: 'instant',
    });
    void createMember();
  };

  useEffect(() => {
    if (userId == null) {
      setIsCheckingMember(false);
      return;
    }
    const fetchData = async () => {
      try {
        const data = await dispatch(fetchMemberByUserIdQuery(userId)).unwrap();
        if (data) {
          setHasExistingMember(true);
          sessionStorage.setItem('loginedMember', JSON.stringify(data));
        }
      } catch {
        setHasExistingMember(false);
      } finally {
        setIsCheckingMember(false);
      }
    };
    void fetchData();
  }, [dispatch, member, userId]);

  useEffect(() => {
    window.scroll({
      top: 0,
      behavior: 'instant',
    });
  }, []);

  useEffect(() => {
    if (user) {
      setInputData((prevInputData) => ({
        ...prevInputData,
        fullName: user.fullName ?? '',
        phone: user.phone ?? '',
        email: user.email ?? '',
      }));
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  return (
    <section
      className="verification-form-container mh-verification-section"
      aria-labelledby="mh-verification-heading"
    >
      <div className="mh-verification-header">
        <div className="mh-verification-breadcrumb">
          <Link to="/#course-section" className="mh-verification-back-link">
            ← Quay lại danh sách khóa học
          </Link>
        </div>
        <h1 id="mh-verification-heading" className="mh-verification-title">
          Xác nhận đăng ký khoá học
        </h1>
        {courseName && (
          <div className="mh-verification-course-badge">
            Khoá học đang đăng ký: <strong>{courseName}</strong>
          </div>
        )}
        <p className="form-title mh-verification-subtitle">
          Các thông tin sau được dùng để hoàn tất hồ sơ thi. Học viên vui lòng
          điền đầy đủ và chính xác!
        </p>
      </div>

      <CreatePrerequisitePanel
        title="Điều kiện hoàn tất hồ sơ đăng ký khoá học B2"
        items={[
          {
            id: 'mv-course',
            label: 'Đã chọn khoá học cần đăng ký',
            status: courseID ? 'ready' : 'missing',
            detail: courseID
              ? `Khoá học đang chọn: ${courseName || courseID} (Mã: ${courseID}).`
              : 'Chưa có khoá học nào được chọn trong phiên làm việc. Vui lòng quay lại danh sách khoá học.',
          },
          {
            id: 'mv-existing',
            label: 'Mỗi tài khoản chỉ tạo 1 hồ sơ đăng ký khoá học',
            status: isCheckingMember ? 'info' : hasExistingMember ? 'missing' : 'ready',
            detail: hasExistingMember
              ? 'Tài khoản này đã có hồ sơ đăng ký trước đó nên không thể đăng ký thêm.'
              : 'Tài khoản chưa có hồ sơ đăng ký và đủ điều kiện nộp hồ sơ mới.',
          },
          {
            id: 'mv-rules',
            label: 'Yêu cầu độ tuổi, CCCD & bước xác nhận học phí',
            status: 'info',
            detail:
              'Học viên phải đủ 18 tuổi trở lên, nhập CCCD 12 chữ số bắt đầu bằng 0 và số điện thoại 10 chữ số chưa trùng lặp. Sau khi gửi hồ sơ, Nhân viên (Staff) sẽ xác nhận thanh toán học phí trực tiếp tại trung tâm.',
          },
        ]}
        nextStepLink={
          hasExistingMember
            ? { to: '/khoa-hoc-cua-ban', label: 'Xem hồ sơ tại Khoá học của bạn' }
            : !courseID
              ? { to: '/#course-section', label: 'Quay lại danh sách khoá học để chọn khoá học' }
              : undefined
        }
      />

      {error && (
        <div className="mh-verification-alert" role="alert" aria-live="assertive">
          {error}
        </div>
      )}

      <div className="form-container mh-verification-card">
        <div className="form-content">
          <form
            className="verification-form"
            onSubmit={handleSubmit}
            noValidate
          >
            <fieldset className="mh-form-group-section">
              <legend className="mh-form-section-title">
                1. Thông tin cá nhân
              </legend>
              <div className="mh-form-grid">
                <div className="mh-field mh-field--full">
                  <label htmlFor="vf-fullName">
                    Họ và tên <span className="mh-required">*</span>
                  </label>
                  <input
                    type="text"
                    name="name"
                    id="vf-fullName"
                    value={inputData.fullName}
                    onChange={(e) =>
                      setInputData({ ...inputData, fullName: e.target.value })
                    }
                    className="name-input mh-input"
                    placeholder="Nhập họ và tên đầy đủ"
                  />
                </div>

                <div className="mh-field dob-container">
                  <label htmlFor="vf-dob">
                    Ngày sinh <span className="mh-required">*</span>
                  </label>
                  <input
                    type="date"
                    name="dob"
                    id="vf-dob"
                    value={inputData.dob}
                    onChange={(e) =>
                      setInputData({ ...inputData, dob: e.target.value })
                    }
                    className="date-input mh-input"
                  />
                </div>

                <div className="mh-field gender-container">
                  <span className="mh-field-label">Giới tính</span>
                  <div className="mh-radio-group" role="radiogroup" aria-label="Giới tính">
                    <label className="mh-radio-option male" htmlFor="vf-gender-nam">
                      <input
                        id="vf-gender-nam"
                        type="radio"
                        name="gender"
                        value="nam"
                        checked={inputData.gender === 'nam'}
                        onChange={() =>
                          setInputData((prevData) => ({
                            ...prevData,
                            gender: 'nam',
                          }))
                        }
                      />
                      <span>Nam</span>
                    </label>
                    <label className="mh-radio-option female" htmlFor="vf-gender-nu">
                      <input
                        id="vf-gender-nu"
                        type="radio"
                        name="gender"
                        value="nữ"
                        checked={inputData.gender === 'nữ'}
                        onChange={() =>
                          setInputData((prevData) => ({
                            ...prevData,
                            gender: 'nữ',
                          }))
                        }
                      />
                      <span>Nữ</span>
                    </label>
                  </div>
                </div>

                <div className="mh-field nationality-container">
                  <label htmlFor="vf-nationality">
                    Quốc tịch <span className="mh-required">*</span>
                  </label>
                  <input
                    type="text"
                    name="nationality"
                    id="vf-nationality"
                    value={inputData.nationality}
                    onChange={(e) =>
                      setInputData({
                        ...inputData,
                        nationality: e.target.value,
                      })
                    }
                    className="mh-input"
                    placeholder="Ví dụ: Việt Nam"
                  />
                </div>

                <div className="mh-field nation-container">
                  <label htmlFor="vf-nation">
                    Dân tộc <span className="mh-required">*</span>
                  </label>
                  <input
                    type="text"
                    name="nation"
                    id="vf-nation"
                    value={inputData.nation}
                    onChange={(e) =>
                      setInputData({ ...inputData, nation: e.target.value })
                    }
                    className="mh-input"
                    placeholder="Ví dụ: Kinh"
                  />
                </div>
              </div>
            </fieldset>

            <fieldset className="mh-form-group-section">
              <legend className="mh-form-section-title">
                2. Thông tin liên hệ &amp; cư trú
              </legend>
              <div className="mh-form-grid">
                <div className="mh-field">
                  <label htmlFor="vf-phone">
                    Điện thoại di động <span className="mh-required">*</span>
                  </label>
                  <input
                    type="tel"
                    name="phone"
                    id="vf-phone"
                    value={inputData.phone}
                    onChange={(e) =>
                      setInputData({ ...inputData, phone: e.target.value })
                    }
                    className="phone-input mh-input"
                    placeholder="0xxxxxxxxx"
                  />
                </div>

                <div className="mh-field">
                  <label htmlFor="vf-email">
                    Email <span className="mh-required">*</span>
                  </label>
                  <input
                    type="email"
                    name="email"
                    id="vf-email"
                    value={inputData.email}
                    onChange={(e) =>
                      setInputData({ ...inputData, email: e.target.value })
                    }
                    className="email-input mh-input"
                    placeholder="example@email.com"
                  />
                </div>

                <div className="mh-field mh-field--full">
                  <label htmlFor="vf-residenceAddress">
                    Nơi đăng ký hộ khẩu thường trú{' '}
                    <span className="mh-required">*</span>
                  </label>
                  <input
                    type="text"
                    name="residenceAddress"
                    id="vf-residenceAddress"
                    value={inputData.residenceAddress}
                    onChange={(e) =>
                      setInputData({
                        ...inputData,
                        residenceAddress: e.target.value,
                      })
                    }
                    className="residence-input mh-input"
                    placeholder="Nhập địa chỉ hộ khẩu thường trú"
                  />
                </div>

                <div className="mh-field mh-field--full">
                  <label htmlFor="vf-tempoAddress">
                    Nơi cư trú <span className="mh-required">*</span>
                  </label>
                  <input
                    type="text"
                    name="tempoAddress"
                    id="vf-tempoAddress"
                    value={inputData.temporaryAddress}
                    onChange={(e) =>
                      setInputData({
                        ...inputData,
                        temporaryAddress: e.target.value,
                      })
                    }
                    className="tempo-input mh-input"
                    placeholder="Nhập địa chỉ cư trú hiện tại"
                  />
                </div>
              </div>
            </fieldset>

            <fieldset className="mh-form-group-section">
              <legend className="mh-form-section-title">
                3. Giấy tờ tùy thân (CMND/CCCD)
              </legend>
              <div className="mh-form-grid">
                <div className="mh-field mh-field--full">
                  <label htmlFor="vf-cccdNo">
                    Số CMND/CCCD <span className="mh-required">*</span>
                  </label>
                  <input
                    type="text"
                    name="cccdNo"
                    id="vf-cccdNo"
                    value={inputData.identityCardNumber}
                    onChange={(e) =>
                      setInputData({
                        ...inputData,
                        identityCardNumber: e.target.value,
                      })
                    }
                    className="cccd-input mh-input"
                    placeholder="Nhập 12 chữ số bắt đầu bằng 0"
                  />
                </div>

                <div className="mh-field providedCardDate">
                  <label htmlFor="vf-providedCardDate">
                    Cấp ngày <span className="mh-required">*</span>
                  </label>
                  <input
                    type="date"
                    name="providedCardDate"
                    id="vf-providedCardDate"
                    value={inputData.cardProvidedDate}
                    onChange={(e) =>
                      setInputData({
                        ...inputData,
                        cardProvidedDate: e.target.value,
                      })
                    }
                    className="date-input mh-input"
                  />
                </div>

                <div className="mh-field providedCardLocation">
                  <label htmlFor="vf-providedCardLocation">
                    Tại <span className="mh-required">*</span>
                  </label>
                  <input
                    type="text"
                    name="providedCardLocation"
                    id="vf-providedCardLocation"
                    value={inputData.cardProvidedLocation}
                    onChange={(e) =>
                      setInputData({
                        ...inputData,
                        cardProvidedLocation: e.target.value,
                      })
                    }
                    className="mh-input"
                    placeholder="Nơi cấp CMND/CCCD"
                  />
                </div>
              </div>
            </fieldset>

            <div className="mh-form-actions">
              <button
                type="submit"
                className="cont-button mh-submit-btn"
                disabled={isSubmitting || isCheckingMember || !courseID || hasExistingMember}
              >
                {isSubmitting ? 'Đang gửi hồ sơ...' : 'Xác nhận đăng ký'}
              </button>
            </div>
          </form>
        </div>
      </div>
    </section>
  );
}

export default VerificationForm;
