import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import tailwindcss from '@tailwindcss/vite';
import { VitePWA } from 'vite-plugin-pwa';

export default defineConfig({
  plugins: [
    react(),
    tailwindcss(),
    VitePWA({
      registerType: 'autoUpdate',
      manifest: {
        name: 'NurseFlow Duty Management',
        short_name: 'NurseFlow',
        start_url: '/',
        display: 'standalone',
        background_color: '#0b1220',
        theme_color: '#8b5cf6',
        icons: []
      }
    })
  ],
  server: {
    host: '127.0.0.1',
    port: 3000,
    strictPort: false
  }
});
