import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { StoreProvider } from './store/StoreProvider.jsx';
import { UIProvider } from './store/UIProvider.jsx';
import App from './App.jsx';
import './styles/base.css';
import './styles/shell.css';
import './styles/components.css';
import './styles/views.css';
import './styles/modals.css';
import './styles/theme.css';

createRoot(document.getElementById('root')).render(
  <StrictMode>
    <StoreProvider>
      <UIProvider>
        <App />
      </UIProvider>
    </StoreProvider>
  </StrictMode>,
);
