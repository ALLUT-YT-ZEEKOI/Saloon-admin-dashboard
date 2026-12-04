import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';

/**
 * Floating panel anchored to a control. Rendered in a portal with fixed positioning so it
 * is never clipped by a scrolling dialog; flips above the anchor when there is no room below.
 * Escape and Tab close it and return focus to the anchor; a press outside closes it.
 */
export default function Popover({
  anchorRef, open, onClose, children, className = '', matchWidth = true, minWidth = 0,
  align = 'start', maxHeight = 360, style, ...rest
}) {
  const ref = useRef(null);
  const [pos, setPos] = useState(null);

  const place = useCallback(() => {
    const a = anchorRef.current, p = ref.current;
    if (!a || !p) return;
    const r = a.getBoundingClientRect();
    const vw = document.documentElement.clientWidth, vh = window.innerHeight;
    const width = Math.min(vw - 16, matchWidth ? Math.max(r.width, minWidth) : Math.max(minWidth, p.offsetWidth));
    let left = align === 'end' ? r.right - width : r.left;
    left = Math.max(8, Math.min(left, vw - width - 8));
    const natural = Math.min(p.scrollHeight, maxHeight);
    const below = vh - r.bottom - 12, above = r.top - 12;
    const up = natural > below && above > below;
    const room = Math.max(120, up ? above : below);
    const h = Math.min(natural, room);
    setPos({ left, width: matchWidth ? width : undefined, minWidth: matchWidth ? undefined : minWidth || undefined, top: up ? r.top - 6 - h : r.bottom + 6, maxHeight: Math.min(maxHeight, room), up });
  }, [anchorRef, matchWidth, minWidth, align, maxHeight]);

  useLayoutEffect(() => {
    if (!open) { setPos(null); return; }
    place();
  }, [open, place]);

  useEffect(() => {
    if (!open) return;
    const onScroll = (e) => { if (ref.current && ref.current.contains(e.target)) return; place(); };
    const onDown = (e) => {
      if (ref.current?.contains(e.target) || anchorRef.current?.contains(e.target)) return;
      onClose(false);
    };
    const onKey = (e) => {
      if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); onClose(true); }
      else if (e.key === 'Tab' && ref.current?.contains(document.activeElement)) { e.preventDefault(); onClose(true); }
    };
    const ro = typeof ResizeObserver !== 'undefined' ? new ResizeObserver(() => place()) : null;
    if (ro && ref.current) ro.observe(ref.current.firstElementChild || ref.current);
    window.addEventListener('resize', place);
    window.addEventListener('scroll', onScroll, true);
    document.addEventListener('pointerdown', onDown, true);
    document.addEventListener('keydown', onKey, true);
    return () => {
      ro?.disconnect();
      window.removeEventListener('resize', place);
      window.removeEventListener('scroll', onScroll, true);
      document.removeEventListener('pointerdown', onDown, true);
      document.removeEventListener('keydown', onKey, true);
    };
  }, [open, place, onClose, anchorRef]);

  if (!open) return null;
  return createPortal(
    <div
      ref={ref}
      className={`popover ${pos?.up ? 'is-up' : ''} ${className}`}
      style={{
        left: pos?.left ?? -9999, top: pos?.top ?? 0, width: pos?.width, minWidth: pos?.minWidth,
        maxHeight: pos?.maxHeight ?? maxHeight, visibility: pos ? 'visible' : 'hidden', ...style,
      }}
      {...rest}
    >
      {children}
    </div>,
    document.body,
  );
}
