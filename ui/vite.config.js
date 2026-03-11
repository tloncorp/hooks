import { defineConfig } from 'vite'
import { viteSingleFile } from 'vite-plugin-singlefile'

export default defineConfig({
  base: '/apps/hooks/',
  plugins: [viteSingleFile()],
  server: {
    proxy: {
      '/apps/hooks/api': {
        target: 'http://localhost:8080',
        changeOrigin: true,
      }
    }
  }
})
