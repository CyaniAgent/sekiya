import fs from 'node:fs';
import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';
import { repoUrl, site, base } from './site.config.mjs';

const siteDataUrl = new URL('./src/generated/site-data.json', import.meta.url);
if (!fs.existsSync(siteDataUrl)) {
  throw new Error('Missing generated site data. Run "pnpm run prepare:content" first.');
}
const siteData = JSON.parse(fs.readFileSync(siteDataUrl, 'utf8'));

export default defineConfig({
  site,
  base,
  trailingSlash: 'always',
  integrations: [
    starlight({
      title: 'Sekiya 文档',
      description: 'Sekiya 第三方 Flutter 客户端文档：功能与数据说明、更新日志、梗体中文对照表。',
      locales: {
        root: { label: '简体中文', lang: 'zh-CN' },
      },
      credits: false,
      social: [{ icon: 'github', label: 'GitHub', href: repoUrl }],
      sidebar: siteData.sidebar,
      tableOfContents: { minHeadingLevel: 2, maxHeadingLevel: 3 },
      customCss: ['./src/styles/m3e.css'],
      components: {
        Header: './src/components/Header.astro',
        PageFrame: './src/components/PageFrame.astro',
        PageTitle: './src/components/PageTitle.astro',
        Footer: './src/components/Footer.astro',
      },
    }),
  ],
});
