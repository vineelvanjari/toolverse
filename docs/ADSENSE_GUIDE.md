# TOOLVERSE — Google AdSense & Future Monetization Guide

All TOOLVERSE websites ship with **advertisements disabled by default**. Clean, reserved, non-intrusive ad slot placeholders are included in the HTML layout so enabling ads later will not break layout stability (CLS) or interfere with tool inputs.

> Note: Google AdSense approval and earnings are never guaranteed. Follow current Google Publisher Policies strictly.

## Built-In Ad-Ready Design Rules

- Reserved ad areas (`data-ad-slot`) are separated visually from interactive tool inputs and buttons.
- No ads inside calculator fields, text editors, or next to copy/download buttons (prevents accidental clicks).
- No misleading "Download" buttons, pop-ups, interstitials, or forced interactions.
- Disabled by default (`display: none` unless explicitly enabled with the `ads-enabled` class after real setup).
- Tool remains 100% free and functional even with ad blockers.

## Step-by-Step Setup

### 1. Create an AdSense Account

1. Ensure each website has substantial original helpful content, clear navigation, Privacy Policy, Terms of Use, About, and Contact pages.
2. Sign up at [Google AdSense](https://www.google.com/adsense/).
3. Note your real publisher ID (`ca-pub-XXXXXXXXXXXXXXXX`). Do not use fake publisher IDs.

### 2. Submit Each Website

- Add each deployed website URL individually in **Sites → Add site**.
- If using free `*.pages.dev` subdomains, confirm AdSense's current policy on subdomains vs custom domains — typically a top-level custom domain you own is required or strongly preferred for AdSense review.

### 3. Add the Real Publisher Script

Replace the commented placeholder in `seo/site/index.html` (and any pages where you want ads):

```html
<!-- ADSENSE_SNIPPET: keep disabled until approved -->
<!--
<script async src="https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-XXXXXXXXXXXXXXXX"
     crossorigin="anonymous"></script>
-->
```

### 4. Publish `ads.txt`

Each site includes `seo/site/ads.txt.template`. Once approved:

1. Copy `ads.txt.template` to `ads.txt` inside `seo/site/`.
2. Replace `pub-0000000000000000` with your real publisher ID from AdSense.
3. Verify `https://<site>/ads.txt` returns HTTP 200 as `text/plain`.

### 5. Consent & Privacy Compliance

Before enabling advertising or analytics:

- Update each site's **Privacy Policy** (`seo/site/privacy/index.html`) to accurately describe third-party ad cookies, personalized/non-personalized ads, and opt-out links (such as Google Ad Settings).
- Configure a Google-certified **Consent Management Platform (CMP)** for users in the EEA, UK, and Switzerland (GDPR/ePrivacy compliance) and any applicable US state privacy laws (e.g., CCPA/CPRA).
- Never claim a site collects "zero data" if AdSense or Analytics scripts are active.

### 6. Ongoing Policy Compliance Checks

- Test mobile layouts (320px+) to confirm ads do not overflow or cover tool controls.
- Avoid excessive ad density above the fold.
- Never click your own ads or ask others to click them.
- Monitor **Policy Center** in AdSense after launch.
