import { createContext, useContext } from 'react';
import Icon from './Icon.jsx';

export const ModalCtx = createContext({ canBack: false, back() {}, close() {}, titleId: 'dlg-title' });
export const useModal = () => useContext(ModalCtx);

/** Layout for every pop-up: header (back, title, close), scrolling body, sticky footer. */
export default function Dialog({ title, subtitle, lead, children, foot, bodyClass = '' }) {
  const { canBack, back, close, titleId } = useModal();
  return (
    <>
      <header className="dlg-head">
        {canBack && (
          <button type="button" className="icon-btn" onClick={back} aria-label="Back" data-action="sheet-back">
            <Icon name="back" />
          </button>
        )}
        {lead}
        <div className="dlg-titles">
          <h2 id={titleId} tabIndex={-1}>{title}</h2>
          {subtitle && <p>{subtitle}</p>}
        </div>
        <button type="button" className="icon-btn" onClick={close} aria-label="Close" data-action="close-sheet">
          <Icon name="x" />
        </button>
      </header>
      <div className={`dlg-body ${bodyClass}`}>{children}</div>
      {foot && <footer className="dlg-foot">{foot}</footer>}
    </>
  );
}
