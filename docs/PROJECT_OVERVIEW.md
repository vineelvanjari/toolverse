# TOOLVERSE — Project Overview

## Mission

> **"Simple, useful, free tools for everyone."**

TOOLVERSE is an independent network of fast, accessible, privacy-first utility websites. Every website solves a focused everyday problem with zero mandatory sign-up, zero subscriptions, zero artificial limits, and zero paid APIs for core functions.

## Business Model

- All core tools remain free indefinitely.
- No account creation or personal data collection is required to use any tool.
- Future monetization is planned via non-intrusive, policy-compliant display advertising (e.g., Google AdSense), **disabled by default** until accounts and sites are approved.
- Primary growth channel is organic search traffic driven by genuine usefulness, fast performance, and semantic SEO content.

## Initial Website Lineup

1. **Percentage Calculator** (`sites/percentage-calculator`) — 15 calculators covering everyday percentages, discounts, GST, marks, profit, and loss.
2. **Age Calculator** (`sites/age-calculator`) — Exact leap-year-safe age calculation, date difference, birthday countdown, birth weekday, weeks/hours lived, and optional zodiac reference.
3. **Word Counter** (`sites/word-counter`) — Real-time text statistics, reading/speaking times, Unicode-aware counting, case conversions, cleanup tools, and TXT download.
4. **JSON Formatter** (`sites/json-formatter`) — Local JSON formatting, minifying, validation with error location details, collapsible tree view, statistics, and JSON download.
5. **QR Code Generator** (`sites/qr-generator`) — Local QR generation for text, URL, email, phone, Wi-Fi, and vCard with custom colors, contrast/scannability warnings, error correction, PNG and SVG export.

## Long-Term Expansion

The monorepo is structured so additional utility websites (unit converters, password generators, color pickers, PDF/image helpers, developer encoders, finance calculators, etc.) can be added under `sites/<slug>/` without changing or risking existing deployments.

## Non-Goals for v1

- No backend server or database.
- No user accounts or authentication.
- No AI APIs or paid third-party services for basic utilities.
- No fake ratings, fake reviews, misleading ads, or auto-generated thin SEO pages.
