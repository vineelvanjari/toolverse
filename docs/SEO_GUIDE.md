# TOOLVERSE — SEO Guide

SEO is built into every TOOLVERSE website from day one via the hybrid HTML5 + Flutter architecture.

## Checklist Implemented on Every Site

- [x] Unique `<title>` and `<meta name="description">` per page
- [x] Production `<link rel="canonical">` (no preview URLs)
- [x] `<meta name="robots" content="index, follow">` on public pages (`noindex` only on `404.html`)
- [x] Open Graph and Twitter Card tags
- [x] `lang="en"` and semantic HTML5 (`<header>`, `<nav>`, `<main>`, `<article>`, `<section>`, `<footer>`)
- [x] Single descriptive `<h1>` and logical `<h2>`/`<h3>` hierarchy
- [x] Original guides, step-by-step usage, formulas/rules, examples, common mistakes, and FAQs
- [x] Custom SVG favicon (`favicon.svg`)
- [x] Custom `404.html`
- [x] `sitemap.xml` and `robots.txt` per site
- [x] Valid JSON-LD structured data (`WebSite`, `WebPage`, `SoftwareApplication`, `BreadcrumbList`, `Organization`) with **zero** fake ratings or reviews
- [x] Dedicated About, Privacy Policy, Terms of Use, and Contact pages
- [x] Accessible skip link, focus rings, ARIA labels, and responsive 320px–4K layout
- [x] No keyword stuffing, thin pages, or fabricated claims

## Connecting External Search & Analytics Services

> Do **not** commit real private credentials or invent placeholder verification tokens that look active. Replace clearly marked placeholders only after generating real tokens in each dashboard.

### 1. Google Search Console

1. Open [Google Search Console](https://search.google.com/search-console) and add a **URL prefix** property for the deployed HTTPS URL (e.g., `https://percentage-calculator.pages.dev/`).
2. Choose **HTML tag** verification and add the tag inside `<head>` of `seo/site/index.html`:
   ```html
   <!-- GOOGLE_SITE_VERIFICATION: replace content with real token -->
   <!-- <meta name="google-site-verification" content="REPLACE_WITH_REAL_TOKEN"> -->
   ```
3. Redeploy and click **Verify**.
4. Submit `sitemap.xml` under **Sitemaps**.

### 2. Bing Webmaster Tools

1. Open [Bing Webmaster Tools](https://www.bing.com/webmasters).
2. You can import verified sites directly from Google Search Console, or add an HTML meta tag:
   ```html
   <!-- BING_SITE_VERIFICATION: replace content with real token -->
   <!-- <meta name="msvalidate.01" content="REPLACE_WITH_REAL_TOKEN"> -->
   ```
3. Submit `sitemap.xml`.

### 3. Google Analytics 4 (Optional)

1. Create a **separate GA4 data stream** per website so traffic metrics stay isolated.
2. Insert the GA4 tag into `seo/site/` pages only when you want analytics enabled — and **update the site's Privacy Policy** to accurately disclose analytics cookies/data collection and regional consent controls.
   ```html
   <!-- GA4_MEASUREMENT_ID: uncomment and replace G-XXXXXXXXXX once approved -->
   <!--
   <script async src="https://www.googletagmanager.com/gtag/js?id=G-XXXXXXXXXX"></script>
   <script>
     window.dataLayer = window.dataLayer || [];
     function gtag(){dataLayer.push(arguments);}
     gtag('js', new Date());
     gtag('config', 'G-XXXXXXXXXX', { anonymize_ip: true });
   </script>
   -->
   ```

## Post-Launch Maintenance

- Run Google Lighthouse and PageSpeed Insights on each deployed URL.
- Inspect Core Web Vitals (LCP, INP, CLS) in Search Console after real traffic arrives.
- Verify no broken links and valid structured data using Google's Rich Results Test / Schema.org Validator.
- Update `lastmod` dates in `sitemap.xml` whenever page content changes materially.
- If a site uses a custom domain instead of `*.pages.dev`, update canonical tags, Open Graph URLs, JSON-LD `url`, `sitemap.xml`, and `robots.txt` together.
