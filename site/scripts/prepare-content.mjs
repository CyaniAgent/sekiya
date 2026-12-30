import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';
import { base, releasesUrl } from '../site.config.mjs';

const websiteDir = path.resolve(fileURLToPath(new URL('..', import.meta.url)));
const repoRoot = path.resolve(websiteDir, '..');
const docsSourceDir = path.join(repoRoot, 'docs');
const contentDir = path.join(websiteDir, 'src', 'content', 'docs');
const generatedDir = path.join(websiteDir, 'src', 'generated');
const publicDir = path.join(websiteDir, 'public');

const basePath = base.replace(/\/+$/, '');
const referencedFiles = new Set();

/** @param {string} value */
function escapeHtml(value) {
  return value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
}

/** @param {string} value */
function escapeAttr(value) {
  return escapeHtml(value).replaceAll("'", '&#39;');
}

/** @param {string} relative */
function siteUrl(relative) {
  return `${basePath}/${relative.replace(/^\/+/, '')}`;
}

/** @param {string} version */
function releaseStem(version) {
  return `release-${version.replaceAll('.', '-')}`;
}

/** @param {string} repoRelative */
function docRoute(repoRelative) {
  if (repoRelative === 'README.md') return `${basePath}/`;
  const releaseMatch = /^docs\/release-(\d+\.\d+\.\d+)\.md$/.exec(repoRelative);
  if (releaseMatch) return `${basePath}/docs/${releaseStem(releaseMatch[1])}/`;
  const insideDocs = repoRelative.replace(/^docs\//, '').replace(/\.md$/, '');
  return `${basePath}/docs/${insideDocs}/`;
}

/** @param {string} version */
function compareVersions(a, b) {
  const left = a.split('.').map(Number);
  const right = b.split('.').map(Number);
  const length = Math.max(left.length, right.length);
  for (let index = 0; index < length; index += 1) {
    const difference = (right[index] ?? 0) - (left[index] ?? 0);
    if (difference !== 0) return difference;
  }
  return 0;
}

/**
 * Resolve a relative link or asset target against its source file.
 * Returns null for external URLs, root-relative paths and pure anchors.
 *
 * @param {string} target
 * @param {string} sourceRepoRelative
 * @returns {string | null}
 */
function resolveSiteTarget(target, sourceRepoRelative) {
  if (!target) return null;
  if (/^(?:[a-z][a-z0-9+.-]*:|\/\/|\/|#)/i.test(target)) return null;

  const hashIndex = target.indexOf('#');
  const rawPath = hashIndex === -1 ? target : target.slice(0, hashIndex);
  const anchor = hashIndex === -1 ? '' : target.slice(hashIndex);
  if (!rawPath) return null;

  const sourceDir = path.posix.dirname(sourceRepoRelative);
  const decodedPath = decodeURIComponent(rawPath);
  const resolved = path.posix.normalize(path.posix.join(sourceDir, decodedPath));

  if (resolved.startsWith('../') || resolved === '..') {
    throw new Error(`Link escapes repository: ${sourceRepoRelative} -> ${target}`);
  }

  let url;
  if (resolved.endsWith('.md')) {
    if (resolved !== 'README.md' && !fs.existsSync(path.join(repoRoot, resolved))) {
      throw new Error(`Missing Markdown target: ${sourceRepoRelative} -> ${target}`);
    }
    url = docRoute(resolved);
  } else {
    const absolute = path.join(repoRoot, resolved);
    if (!fs.existsSync(absolute) || !fs.statSync(absolute).isFile()) {
      throw new Error(`Missing file target: ${sourceRepoRelative} -> ${target}`);
    }
    referencedFiles.add(resolved);
    url = siteUrl(resolved);
  }

  return `${url}${anchor}`;
}

/** @param {string} markdown @param {string} sourceRepoRelative */
function rewriteLinks(markdown, sourceRepoRelative) {
  return markdown.replace(
    /(!?)\[([^\]]*)\]\(([^)\s]+)(\s+"[^"]*")?\)/g,
    (match, bang, label, rawTarget, title = '') => {
      const target =
        rawTarget.startsWith('<') && rawTarget.endsWith('>') ? rawTarget.slice(1, -1) : rawTarget;
      const resolved = resolveSiteTarget(target, sourceRepoRelative);
      if (!resolved) return match;
      return `${bang}[${label}](${resolved}${title})`;
    },
  );
}

/** @param {string} html @param {string} sourceRepoRelative */
function rewriteHtmlAttributes(html, sourceRepoRelative) {
  let result = html.replace(
    /\b(src|href|poster)=(["'])(.*?)\2/g,
    (match, attr, quote, value) => {
      const resolved = resolveSiteTarget(value, sourceRepoRelative);
      if (!resolved) return match;
      return `${attr}=${quote}${escapeAttr(resolved)}${quote}`;
    },
  );

  result = result.replace(/\bsrcset=(["'])(.*?)\1/g, (_match, quote, value) => {
    const parts = value.split(',').map((part) => {
      const pieces = part.trim().split(/\s+/);
      if (!pieces[0]) return part;
      const resolved = resolveSiteTarget(pieces[0], sourceRepoRelative);
      if (resolved) pieces[0] = resolved;
      return pieces.join(' ');
    });
    return `srcset=${quote}${escapeAttr(parts.join(', '))}${quote}`;
  });

  return result;
}

/**
 * @param {string} title
 * @param {Record<string, unknown>} [extra]
 */
function frontmatter(title, extra = {}) {
  const entries = { title, ...extra };
  const lines = ['---'];
  for (const [key, value] of Object.entries(entries)) {
    lines.push(`${key}: ${JSON.stringify(value)}`);
  }
  lines.push('---', '');
  return lines.join('\n');
}

/** @param {string} from @param {string} to */
function copyDirectory(from, to, filter = () => true) {
  fs.mkdirSync(to, { recursive: true });
  for (const entry of fs.readdirSync(from, { withFileTypes: true })) {
    const source = path.join(from, entry.name);
    const destination = path.join(to, entry.name);
    if (entry.isDirectory()) {
      copyDirectory(source, destination, filter);
    } else if (filter(source, entry.name)) {
      fs.copyFileSync(source, destination);
    }
  }
}

/** @param {string} file */
function relativePosix(file) {
  return path.relative(repoRoot, file).split(path.sep).join('/');
}

/** @param {string} content */
function transformReadmeLogo(content) {
  const logoPattern = /^\s*<h1>\s*<picture>[\s\S]*?<\/picture>\s*<\/h1>\s*/i;
  if (!logoPattern.test(content)) return content;

  const logo = `<h1 class="readme-logo">
  <img class="readme-logo__light" src="${siteUrl('docs/brand/sekiya.svg')}" alt="Sekiya" width="262" height="80">
  <img class="readme-logo__dark" src="${siteUrl('docs/brand/sekiya-dark.svg')}" alt="Sekiya" width="262" height="80">
</h1>

`;
  return content.replace(logoPattern, logo);
}

function prepareReadmePage(generatedDocsDir) {
  const readme = fs.readFileSync(path.join(repoRoot, 'README.md'), 'utf8');
  let body = rewriteLinks(readme, 'README.md');
  body = transformReadmeLogo(body);
  body = rewriteHtmlAttributes(body, 'README.md');

  fs.writeFileSync(
    path.join(generatedDocsDir, 'readme.md'),
    `${frontmatter('项目说明')}\n${body.trimStart()}`,
    'utf8',
  );
}

function prepareDocs() {
  if (fs.existsSync(contentDir)) fs.rmSync(contentDir, { recursive: true, force: true });
  if (fs.existsSync(generatedDir)) fs.rmSync(generatedDir, { recursive: true, force: true });

  const generatedDocsDir = path.join(contentDir, 'docs');
  fs.mkdirSync(generatedDocsDir, { recursive: true });
  fs.mkdirSync(generatedDir, { recursive: true });

  /** @type {{ version: string, source: string }[]} */
  const releases = [];
  /** @type {string[]} */
  const unknownPages = [];

  const markdownFiles = fs
    .readdirSync(docsSourceDir)
    .filter((name) => name.endsWith('.md'))
    .sort();

  for (const name of markdownFiles) {
    const sourcePath = path.join(docsSourceDir, name);
    const sourceRepoRelative = relativePosix(sourcePath);
    const original = fs.readFileSync(sourcePath, 'utf8');

    const releaseMatch = /^release-(\d+\.\d+\.\d+)\.md$/.exec(name);
    const h1Match = original.match(/^# (.+)\r?\n+/);
    let title;
    let body;

    if (h1Match) {
      title = h1Match[1].trim();
      body = original.slice(h1Match[0].length);
    } else if (releaseMatch) {
      title = `Sekiya ${releaseMatch[1]}`;
      body = original;
    } else {
      title = name.replace(/\.md$/, '');
      body = original;
    }

    body = rewriteLinks(body, sourceRepoRelative).trimStart();
    const outputName = releaseMatch ? `${releaseStem(releaseMatch[1])}.md` : name;
    fs.writeFileSync(
      path.join(generatedDocsDir, outputName),
      `${frontmatter(title)}\n${body}`,
      'utf8',
    );

    if (releaseMatch) {
      releases.push({ version: releaseMatch[1], source: name });
    } else if (
      !['coverage.md', 'meme-chinese.md', 'third-party.md', 'verified-links.md'].includes(name)
    ) {
      unknownPages.push(name);
    }
  }

  prepareReadmePage(generatedDocsDir);

  releases.sort((a, b) => compareVersions(a.version, b.version));
  if (releases.length === 0) throw new Error('No release notes found in docs/');
  unknownPages.sort();

  return { releases, unknownPages, pageCount: markdownFiles.length + 1 };
}

function prepareHomepage(releases) {
  const latestRelease = releases[0].version;
  const source = fs.readFileSync(path.join(websiteDir, 'home.md'), 'utf8');
  const replacements = {
    '{{BASE}}': basePath,
    '{{RELEASES_URL}}': releasesUrl,
    '{{README_URL}}': docRoute('docs/readme.md'),
    '{{LATEST_RELEASE}}': latestRelease,
    '{{LATEST_RELEASE_URL}}': docRoute(`docs/release-${latestRelease}.md`),
  };

  let output = source;
  for (const [token, value] of Object.entries(replacements)) {
    output = output.replaceAll(token, value);
  }

  const unresolved = output.match(/\{\{[A-Z0-9_]+\}\}/);
  if (unresolved) throw new Error(`Unresolved homepage placeholder: ${unresolved[0]}`);

  fs.writeFileSync(path.join(contentDir, 'index.md'), `${output.trimEnd()}\n`, 'utf8');
}

function prepareAssets() {
  for (const stale of ['docs', 'home', 'LICENSE', 'pubspec.lock']) {
    const target = path.join(publicDir, stale);
    if (fs.existsSync(target)) fs.rmSync(target, { recursive: true, force: true });
  }
  fs.mkdirSync(publicDir, { recursive: true });

  copyDirectory(docsSourceDir, path.join(publicDir, 'docs'), (_source, name) => !name.endsWith('.md'));

  for (const filename of ['LICENSE', 'pubspec.lock']) {
    fs.copyFileSync(path.join(repoRoot, filename), path.join(publicDir, filename));
  }

  for (const relative of referencedFiles) {
    if (relative.startsWith('docs/') || relative === 'LICENSE' || relative === 'pubspec.lock') {
      continue;
    }
    const destination = path.join(publicDir, relative);
    fs.mkdirSync(path.dirname(destination), { recursive: true });
    fs.copyFileSync(path.join(repoRoot, relative), destination);
  }
}

async function preparePromo() {
  const promoSource = path.join(docsSourceDir, 'sekiya-promo.png');
  if (!fs.existsSync(promoSource)) throw new Error('Missing docs/sekiya-promo.png');
  const homeDir = path.join(publicDir, 'home');
  fs.mkdirSync(homeDir, { recursive: true });

  for (const [width, filename] of [
    [1600, 'sekiya-promo-1600.webp'],
    [900, 'sekiya-promo-900.webp'],
  ]) {
    await sharp(promoSource)
      .resize({ width, withoutEnlargement: true })
      .webp({ quality: 84, effort: 5 })
      .toFile(path.join(homeDir, filename));
  }
}

function buildSidebar(releases, unknownPages) {
  const releaseItems = releases.map((release) => ({
    label: release.version,
    slug: `docs/${releaseStem(release.version)}`,
  }));

  const moreItems = [
    { label: '第三方组件说明', slug: 'docs/third-party' },
    { label: '安装与默认打开链接', slug: 'docs/verified-links' },
    ...unknownPages.map((name) => ({
      label: name.replace(/\.md$/, ''),
      slug: `docs/${name.replace(/\.md$/, '')}`,
    })),
  ];

  return [
    { label: '项目说明', slug: 'docs/readme' },
    { label: '功能与数据说明', slug: 'docs/coverage' },
    { label: '更新日志', items: releaseItems },
    { label: '梗体中文对照表', slug: 'docs/meme-chinese' },
    { label: '更多', items: moreItems },
  ];
}

async function main() {
  const { releases, unknownPages, pageCount } = prepareDocs();
  prepareHomepage(releases);
  prepareAssets();
  await preparePromo();

  const sidebar = buildSidebar(releases, unknownPages);
  fs.writeFileSync(
    path.join(generatedDir, 'site-data.json'),
    `${JSON.stringify(
      {
        base: basePath,
        readmeUrl: docRoute('docs/readme.md'),
        latestRelease: releases[0].version,
        releaseVersions: releases.map((release) => release.version),
        sidebar,
      },
      null,
      2,
    )}\n`,
    'utf8',
  );

  if (unknownPages.length > 0) {
    console.log(
      `[docs] Added unlisted pages to the sidebar: ${unknownPages.map((name) => `docs/${name}`).join(', ')}`,
    );
  }
  console.log(
    `[docs] Prepared ${pageCount} documentation pages (including README) and the site-owned homepage.`,
  );
}

await main();
