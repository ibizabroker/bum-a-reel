import { defineConfig, loadEnv } from 'vite';

const FALLBACK_DOWNLOAD = 'https://github.com/ibizabroker/bum-a-reel/releases/latest';

export default defineConfig(({ mode }) => {
  const download = loadEnv(mode, '.', 'VITE_').VITE_RELEASE_DMG_URL || FALLBACK_DOWNLOAD;
  return {
    base: '/bum-a-reel/',
    build: { target: 'es2022' },
    plugins: [{ name: 'download-url', transformIndexHtml: (html) => html.replaceAll('__DOWNLOAD_URL__', download) }],
  };
});
