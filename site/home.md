---
title: "Sekiya"
template: "splash"
---

<section class="home-hero">
  <div class="home-hero__backdrop" aria-hidden="true">
    <span class="home-blob home-blob--a"></span>
    <span class="home-blob home-blob--b"></span>
    <span class="home-blob home-blob--c"></span>
    <span class="home-spark home-spark--a"></span>
    <span class="home-spark home-spark--b"></span>
  </div>
  <div class="home-hero__copy">
    <span class="home-kicker"><span class="home-kicker__dot"></span>ANDROID / ANDROID TV</span>
    <div class="home-logo">
      <img class="home-logo__light" src="{{BASE}}/docs/brand/sekiya.svg" alt="Sekiya" width="262" height="80">
      <img class="home-logo__dark" src="{{BASE}}/docs/brand/sekiya-dark.svg" alt="Sekiya" width="262" height="80">
    </div>
    <h1 id="home-title" class="sr-only">Sekiya</h1>
    <p class="home-hero__lead">Sekiya 是面向 Android 手机、平板和 Android TV 的第三方 Flutter 客户端，用于浏览与播放 OTTOhub 内容，也支持单独登录 otoo.live。</p>
    <div class="home-hero__actions">
      <m3e-button href="{{RELEASES_URL}}" variant="filled" size="large">
        <m3e-icon variant="rounded" slot="icon" name="download"></m3e-icon>下载最新版本
      </m3e-button>
      <m3e-button href="{{README_URL}}" variant="tonal" size="large">
        <m3e-icon variant="rounded" slot="icon" name="menu_book"></m3e-icon>阅读文档
      </m3e-button>
      <a class="home-hero__release" href="{{LATEST_RELEASE_URL}}"><span class="home-release-dot"></span>{{LATEST_RELEASE}} 更新说明<m3e-icon variant="rounded" name="arrow_forward" aria-hidden="true"></m3e-icon></a>
    </div>
  </div>
  <div class="home-hero__visual">
    <div class="home-promo">
      <picture>
        <source media="(max-width: 720px)" srcset="{{BASE}}/home/sekiya-promo-900.webp" type="image/webp">
        <img src="{{BASE}}/home/sekiya-promo-1600.webp" alt="Sekiya 宣传图：小屏随身，大屏尽兴，展示手机与电视端界面" width="1600" height="900" loading="eager" fetchpriority="high">
      </picture>
    </div>
    <span class="home-promo__shape home-promo__shape--a" aria-hidden="true"></span>
    <span class="home-promo__shape home-promo__shape--b" aria-hidden="true"></span>
  </div>
</section>
