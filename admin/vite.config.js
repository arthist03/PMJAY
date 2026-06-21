import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

// https://vite.dev/config/
export default defineConfig({
  plugins: [react()],
  resolve: {
    alias: {
      idb: "./node_modules/idb/build/index.js",
    },
  },
  base: "/PMJAY/",
  build: {
    sourcemap: false,
    cssCodeSplit: true,
    reportCompressedSize: false,
    chunkSizeWarningLimit: 900,
    rollupOptions: {
      output: {
        // Removed manualChunks because forcing Firebase/idb into manual chunks breaks Rollup's resolver
      },
    },
  },
});
