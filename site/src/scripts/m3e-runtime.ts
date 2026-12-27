import '@m3e/web/theme';
import '@m3e/web/icon';
import '@m3e/web/icon-button';
import '@m3e/web/button';

import '@m3e/icons/rounded/arrow_back';
import '@m3e/icons/rounded/arrow_forward';
import '@m3e/icons/rounded/dark_mode';
import '@m3e/icons/rounded/download';
import '@m3e/icons/rounded/light_mode';
import '@m3e/icons/rounded/menu_book';
import '@m3e/icons/rounded/open_in_new';

type Theme = 'light' | 'dark';

const THEME_KEY = 'starlight-theme';

function currentTheme(): Theme {
  return document.documentElement.dataset.theme === 'light' ? 'light' : 'dark';
}

function syncTheme(): void {
  const theme = currentTheme();
  const provider = document.getElementById('m3e-theme');
  if (provider) {
    provider.setAttribute('scheme', theme);
    provider.setAttribute('data-scheme', theme);
  }
  document.documentElement.style.colorScheme = theme;

  const toggleIcon = document.getElementById('theme-toggle-icon');
  toggleIcon?.setAttribute('name', theme === 'dark' ? 'light_mode' : 'dark_mode');

  const toggle = document.getElementById('theme-toggle');
  if (toggle) {
    toggle.setAttribute(
      'aria-label',
      theme === 'dark' ? '切换到浅色主题' : '切换到深色主题',
    );
  }
}

function initTheme(): void {
  syncTheme();

  const toggle = document.getElementById('theme-toggle');
  toggle?.addEventListener('click', () => {
    const next: Theme = currentTheme() === 'dark' ? 'light' : 'dark';
    localStorage.setItem(THEME_KEY, next);
    document.documentElement.dataset.theme = next;
    syncTheme();
  });

  new MutationObserver(() => syncTheme()).observe(document.documentElement, {
    attributes: true,
    attributeFilter: ['data-theme'],
  });
}

function initHeroButtons(): void {
  const compact = window.matchMedia('(max-width: 40rem)');
  const apply = () => {
    document.querySelectorAll('.home-hero__actions m3e-button').forEach((button) => {
      button.setAttribute('size', compact.matches ? 'small' : 'large');
    });
  };

  apply();
  compact.addEventListener('change', apply);
}

function init(): void {
  initTheme();
  initHeroButtons();
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', init, { once: true });
} else {
  init();
}
