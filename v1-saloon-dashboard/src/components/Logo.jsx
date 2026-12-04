import { useId } from 'react';

/* Vee One mark: a bold V between a bearded man (left) and a woman with
   flowing hair (right), drawn from the salon's wall sign. Uses currentColor. */
const V = 'M41 9 L60 9 L65 60 L86 15 L96 15 L70 93 L58 93 Z';

export default function Logo({ className = '', title }) {
  const gap = `vee-gap-${useId().replace(/:/g, '')}`;
  return (
    <svg className={`vee-logo ${className}`} viewBox="0 0 120 100" fill="currentColor"
      role={title ? 'img' : undefined} aria-label={title} aria-hidden={title ? undefined : true} focusable="false">
      <defs>
        <mask id={gap} maskUnits="userSpaceOnUse" x="0" y="0" width="120" height="100">
          <rect width="120" height="100" fill="#fff" />
          <path d={V} fill="#000" stroke="#000" strokeWidth="6" strokeLinejoin="round" />
          <g fill="none" stroke="#000" strokeLinecap="round">
            <path d="M22.5 42.2 C24 41 26 41 27.5 42.2" strokeWidth="1.6" />
            <path d="M23 23.5 C30 21 37 23 41 30" strokeWidth="1.5" />
            <path d="M21 30 C27 28 33 30 37 36" strokeWidth="1.3" />
            <path d="M24 49 C25 55 29 60 36 61" strokeWidth="1.3" />
            <path d="M95.5 42.4 C97 41.4 98.6 41.6 99.6 42.6" strokeWidth="1.5" />
            <path d="M103 23 C110 31 111 49 104.5 66" strokeWidth="1.4" />
          </g>
        </mask>
      </defs>
      <g mask={`url(#${gap})`}>
        <path d="M43 26 C39 19 31 16 23 18 C17 19 13 23 12 28 C16 25 21 24 25 25 C21 27 18 31 18 36 L17 40 C16 43 13 46 10 50 L13 51.5 L13 53 C14 54 15 54 16 54.5 L13 57 C12 58 13 59 15 59.5 L13 61 C11 67 10 74 12 80 C13 84 15 87 18 89 C18 86 19 84 21 83 C23 87 27 89 31 89 C30 86 31 84 33 83 C36 85 40 85 43 83 L52 79 L47 56 C46 47 46 36 43 26 Z" />
        <path d="M101 18 C96 18 93 22 94 28 C94 32 93 36 93 39 L89.5 46 L92.5 48 L91.8 51 L93.2 52.2 L92.2 54 C92 56 92.5 58 93.5 59.5 C95.5 61.5 97.5 62.5 98 65.5 C98 74 91 86 82 94 C95 90 108 78 112 60 C115 46 114 31 108 24 C106 21 104 18 101 18 Z" />
        <path d="M110 19 C118 27 120 43 116 57 C116 43 114 30 107 21 Z" />
      </g>
      <path d={V} />
    </svg>
  );
}
