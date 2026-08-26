import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'
import { VitePWA } from 'vite-plugin-pwa'

export default defineConfig({
  plugins: [
    react(), tailwindcss(),
    VitePWA({ registerType: 'autoUpdate', manifest: { name: 'NurseFlow Duty Management', short_name: 'NurseFlow', start_url: '/', display: 'standalone', background_color: '#f4f8fc', theme_color: '#0b6bcb', icons: [{src:'/icon.svg',sizes:'any',type:'image/svg+xml',purpose:'any maskable'}] } })
  ]
})
