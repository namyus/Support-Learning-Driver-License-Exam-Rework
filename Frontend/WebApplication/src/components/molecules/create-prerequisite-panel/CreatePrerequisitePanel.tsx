import React from 'react';
import { Link } from 'react-router-dom';

export type PrereqStatus = 'ready' | 'missing' | 'info';

export interface PrereqItem {
  id: string;
  label: string;
  status: PrereqStatus;
  detail?: string;
}

export interface CreatePrerequisitePanelProps {
  title: string;
  items: PrereqItem[];
  nextStepLink?: {
    to: string;
    label: string;
  };
}

/**
 * Displays verified business prerequisites and current data readiness before
 * the user fills out or submits a Create form.
 */
export function CreatePrerequisitePanel({
  title,
  items,
  nextStepLink,
}: CreatePrerequisitePanelProps) {
  const hasMissing = items.some((item) => item.status === 'missing');
  const hasReady = items.some((item) => item.status === 'ready');

  const badgeClass = hasMissing
    ? 'create-prereq-panel__badge create-prereq-panel__badge--error'
    : hasReady
      ? 'create-prereq-panel__badge create-prereq-panel__badge--ok'
      : 'create-prereq-panel__badge create-prereq-panel__badge--warn';

  const badgeText = hasMissing
    ? 'Thiếu điều kiện bắt buộc'
    : hasReady
      ? 'Đủ điều kiện tạo mới'
      : 'Lưu ý điều kiện';

  return (
    <section
      className={`create-prereq-panel${hasMissing ? ' create-prereq-panel--blocking' : ''}`}
      aria-label={title}
    >
      <div className="create-prereq-panel__header">
        <h2 className="create-prereq-panel__title">{title}</h2>
        <span className={badgeClass}>{badgeText}</span>
      </div>

      <ul className="create-prereq-panel__list">
        {items.map((item) => {
          const symbol =
            item.status === 'ready'
              ? '✓'
              : item.status === 'missing'
                ? '!'
                : 'i';
          return (
            <li key={item.id} className="create-prereq-panel__item">
              <span
                className={`create-prereq-panel__dot create-prereq-panel__dot--${item.status}`}
                aria-hidden="true"
              >
                {symbol}
              </span>
              <div className="create-prereq-panel__item-body">
                <strong>{item.label}</strong>
                {item.detail && (
                  <span className="create-prereq-panel__hint">{item.detail}</span>
                )}
              </div>
            </li>
          );
        })}
      </ul>

      {hasMissing && nextStepLink && (
        <div className="create-prereq-panel__action">
          Bước tiếp theo: <Link to={nextStepLink.to}>{nextStepLink.label}</Link>
        </div>
      )}
    </section>
  );
}

export default CreatePrerequisitePanel;
