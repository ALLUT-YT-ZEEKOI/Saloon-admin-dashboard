import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

/**
 * Browsers refuse to load module scripts from a local file (file://), so the built app
 * is bundled as one classic script loaded with `defer`. That lets dist/index.html open
 * with a double-click, as well as from any web server or sub-path.
 */
const openFromDisk = () => ({
  name: 'v1-open-from-disk',
  apply: 'build',
  enforce: 'post',
  transformIndexHtml(html) {
    return html
      .replace(/<script type="module" crossorigin/g, '<script defer')
      .replace(/<link rel="stylesheet" crossorigin/g, '<link rel="stylesheet"');
  },
});

export default defineConfig({
  plugins: [react(), openFromDisk()],
  base: './',
  build: {
    modulePreload: false,
    cssCodeSplit: false,
    rollupOptions: { output: { format: 'iife', inlineDynamicImports: true } },
  },
  server: { port: 5173 },
  preview: { port: 4173 },
});
