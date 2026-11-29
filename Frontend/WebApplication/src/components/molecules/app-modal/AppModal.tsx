import React from 'react';
import { Button, Modal } from 'react-bootstrap';

export type AppModalSize = 'sm' | 'md' | 'lg' | 'xl';

export interface AppModalProps {
  show: boolean;
  onHide: () => void;
  title: React.ReactNode;
  subtitle?: React.ReactNode;
  size?: AppModalSize;
  isBusy?: boolean;
  staticBackdrop?: boolean;
  errorMessage?: string | null;
  dialogClassName?: string;
  titleId?: string;
  cancelLabel?: string;
  confirmLabel?: string;
  confirmVariant?: 'primary' | 'danger' | 'success';
  confirmDisabled?: boolean;
  onConfirm?: () => void;
  footer?: React.ReactNode;
  children: React.ReactNode;
}

/**
 * Shared accessible modal wrapper used across Admin, Staff, Mentor, Member, and Guest flows.
 * - Prevents accidental dismissal while an async mutation is in flight (`isBusy`).
 * - Applies consistent sizing, scrollable body, header/footer layout, and inline error banner.
 */
export function AppModal({
  show,
  onHide,
  title,
  subtitle,
  size = 'md',
  isBusy = false,
  staticBackdrop = true,
  errorMessage,
  dialogClassName = '',
  titleId,
  cancelLabel = 'Đóng',
  confirmLabel,
  confirmVariant = 'primary',
  confirmDisabled = false,
  onConfirm,
  footer,
  children,
}: AppModalProps) {
  const handleSafeHide = () => {
    if (!isBusy) {
      onHide();
    }
  };

  const sizeClass = `app-modal--${size}`;
  const combinedDialogClass = ['app-modal', sizeClass, dialogClassName]
    .filter(Boolean)
    .join(' ');

  return (
    <Modal
      show={show}
      onHide={handleSafeHide}
      backdrop={staticBackdrop ? 'static' : true}
      keyboard={!isBusy}
      centered
      scrollable
      dialogClassName={combinedDialogClass}
      aria-labelledby={titleId}
    >
      <Modal.Header closeButton={!isBusy}>
        <div className="app-modal__heading">
          <Modal.Title id={titleId}>{title}</Modal.Title>
          {subtitle && <p className="app-modal__subtitle">{subtitle}</p>}
        </div>
      </Modal.Header>

      <Modal.Body>
        {errorMessage && (
          <div className="app-modal__alert" role="alert">
            {errorMessage}
          </div>
        )}
        {children}
      </Modal.Body>

      <Modal.Footer>
        {footer !== undefined ? (
          footer
        ) : (
          <>
            <Button
              type="button"
              variant="secondary"
              onClick={handleSafeHide}
              disabled={isBusy}
            >
              {cancelLabel}
            </Button>
            {onConfirm && confirmLabel && (
              <Button
                type="button"
                variant={confirmVariant}
                onClick={onConfirm}
                disabled={isBusy || confirmDisabled}
              >
                {isBusy ? 'Đang xử lý...' : confirmLabel}
              </Button>
            )}
          </>
        )}
      </Modal.Footer>
    </Modal>
  );
}

export default AppModal;
