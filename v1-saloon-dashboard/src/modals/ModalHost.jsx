import { useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { ModalCtx } from '../components/Dialog.jsx';
import { useUI, useUIApi } from '../store/UIProvider.jsx';
import WalkInModal from './WalkInModal.jsx';
import BookingModal from './BookingModal.jsx';
import { CheckoutModal, PaymentModal, ReceiptModal } from './BillingModals.jsx';
import { ServiceFormModal, StaffFormModal } from './ManageModals.jsx';
import { AddClientModal, ChooserModal, ClientModal, ConfirmModal, VisitModal } from './RecordModals.jsx';
import { HelpModal, QuickModal } from '../components/Guide.jsx';

const REGISTRY = {
  walkin: { C: WalkInModal, size: 'md' },
  booking: { C: BookingModal, size: 'xl' },
  checkout: { C: CheckoutModal, size: 'md' },
  payment: { C: PaymentModal, size: 'sm' },
  receipt: { C: ReceiptModal, size: 'sm', kind: 'receipt' },
  visit: { C: VisitModal, size: 'md' },
  client: { C: ClientModal, size: 'lg' },
  addClient: { C: AddClientModal, size: 'sm' },
  chooser: { C: ChooserModal, size: 'sm' },
  confirm: { C: ConfirmModal, size: 'xs' },
  staffForm: { C: StaffFormModal, size: 'md' },
  serviceForm: { C: ServiceFormModal, size: 'sm' },
  help: { C: HelpModal, size: 'md' },
  quick: { C: QuickModal, size: 'sm' },
};

const FOCUSABLE = 'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])';

/**
 * Shows the top pop-up of the stack: centred dialog on larger screens, a full-height sheet
 * above the bottom navigation on phones. Traps focus, closes on Escape or backdrop, and
 * returns focus to whatever opened it.
 */
export default function ModalHost() {
  const { modals } = useUI();
  const api = useUIApi();
  const top = modals[modals.length - 1] || null;
  const [shown, setShown] = useState(null);
  const [closing, setClosing] = useState(false);
  const opener = useRef(null);
  const dlgRef = useRef(null);

  useLayoutEffect(() => {
    if (top) {
      if (!shown) opener.current = document.activeElement;
      setShown(top);
      setClosing(false);
      return undefined;
    }
    if (!shown) return undefined;
    setClosing(true);
    const t = setTimeout(() => {
      setShown(null);
      setClosing(false);
      const o = opener.current;
      opener.current = null;
      if (o && document.contains(o) && !o.closest('[inert]')) o.focus({ preventScroll: true });
      else document.querySelector('#view h1')?.focus({ preventScroll: true });
    }, 180);
    return () => clearTimeout(t);
  }, [top]); // eslint-disable-line react-hooks/exhaustive-deps

  // Background is inert while a pop-up is open.
  const isOpen = !!shown && !closing;
  useEffect(() => {
    const app = document.querySelector('.app');
    if (app) app.inert = isOpen;
    document.body.classList.toggle('modal-open', isOpen);
  }, [isOpen]);

  // Focus the first field (when asked) or the title whenever a new pop-up appears.
  useEffect(() => {
    if (!shown || closing) return;
    const root = dlgRef.current;
    if (!root) return;
    const auto = root.querySelector('[data-autofocus]');
    (auto || root.querySelector('h2'))?.focus({ preventScroll: true });
    root.querySelector('.dlg-body')?.scrollTo?.(0, 0);
  }, [shown?.id]); // eslint-disable-line react-hooks/exhaustive-deps

  // Escape closes (pop-overs inside stop the key first).
  useEffect(() => {
    if (!isOpen) return undefined;
    const onKey = (e) => { if (e.key === 'Escape' && !e.defaultPrevented) { e.preventDefault(); api.closeModal(); } };
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [isOpen, api]);

  const trap = (e) => {
    if (e.key !== 'Tab') return;
    const els = [...dlgRef.current.querySelectorAll(FOCUSABLE)].filter((el) => el.offsetParent !== null || el === document.activeElement);
    if (!els.length) return;
    const first = els[0], last = els[els.length - 1];
    if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last.focus(); }
    else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
  };

  const ctx = useMemo(() => ({
    canBack: modals.length > 1,
    back: api.backModal,
    close: api.closeModal,
    titleId: 'dlg-title',
  }), [modals.length, api]);

  if (!shown) return null;
  const def = REGISTRY[shown.type];
  if (!def) return null;
  const { C } = def;

  return createPortal(
    <div className={`modal-layer ${closing ? 'is-closing' : ''}`}>
      <div className="modal-backdrop" onClick={api.closeModal} aria-hidden="true" />
      <section
        ref={dlgRef}
        className={`dialog dlg-${def.size}`}
        role="dialog"
        aria-modal="true"
        aria-labelledby="dlg-title"
        data-kind={def.kind || ''}
        id="sheet"
        onKeyDown={trap}
      >
        <ModalCtx.Provider value={ctx}>
          <div className="dlg-frame" key={shown.id}>
            <C {...shown.props} />
          </div>
        </ModalCtx.Provider>
      </section>
    </div>,
    document.body,
  );
}
