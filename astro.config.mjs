import { defineConfig } from 'astro/config';
import amplify from '@aws-amplifygen3/adapter-astro';
import react from '@astrojs/react';

// Server rendering everywhere. Visitor pages ship no framework JavaScript at all;
// React (with Motion and Recharts) loads only on staff pages that use islands.
export default defineConfig({
  output: 'server',
  adapter: amplify(),
  integrations: [react({ include: ['**/components/staff/**'] })],
  compressHTML: true,
  security: { checkOrigin: true },
  build: { inlineStylesheets: 'always' },
});
